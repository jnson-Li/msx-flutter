import 'dart:async';
import 'dart:convert';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';

/// 单次人机验证会话抽象：测试中可替换为纯内存替身，生产环境默认挂载透明 WebView 浮层。
abstract class MSXAliyunCaptchaSession {
  Future<String?> verify();

  void close();
}

/// 基于全局 OverlayEntry 与 InAppWebView 的阿里云人机验证 2.0 弹出式会话实现。
/// 采用两阶段关闭同步（先移除原生 WebView 浮层并等待帧提交，再完成 Future），避免透明层抢占后续输入框焦点。
class MSXAliyunCaptchaOverlaySession implements MSXAliyunCaptchaSession {
  MSXAliyunCaptchaOverlaySession({
    required this.config,
    required this.language,
    this.loadTimeout = const Duration(seconds: 30),
    this.verifyTimeout = const Duration(minutes: 2),
    OverlayState? overlayState,
  }) : _overlayOverride = overlayState;

  final MSXAliyunCaptchaConfig config;
  final String language;
  final Duration loadTimeout;
  final Duration verifyTimeout;
  final OverlayState? _overlayOverride;

  static MSXAliyunCaptchaOverlaySession? _activeSession;

  final ValueNotifier<bool> _loading = ValueNotifier<bool>(true);
  Completer<String?>? _completer;
  OverlayEntry? _entry;
  Timer? _loadTimer;
  Timer? _verifyTimer;
  bool _closing = false;
  bool _interceptorAdded = false;
  bool _loadingDisposed = false;

  @override
  Future<String?> verify() {
    if (!config.isValid) {
      logger.w('[AliyunCaptcha] configuration incomplete');
      return Future<String?>.value(null);
    }
    if (_completer != null) {
      return _completer!.future;
    }
    // 同一时刻仅允许展示一个验证码浮层；若有活跃会话则复用，避免叠加两个原生 WebView。
    if (_activeSession != null && !_activeSession!._closing) {
      return _activeSession!._completer?.future ?? Future<String?>.value(null);
    }

    final overlay =
        _overlayOverride ?? Global.navigatorKey.currentState?.overlay;
    if (overlay == null) {
      logger.w('[AliyunCaptcha] navigator overlay unavailable');
      return Future<String?>.value(null);
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final completer = Completer<String?>();
    _completer = completer;
    _activeSession = this;
    _closing = false;
    _loading.value = true;

    final html = buildAliyunCaptchaHtml(config: config, language: language);
    final entry = OverlayEntry(
      builder: (_) => _MSXAliyunCaptchaOverlayWidget(
        html: html,
        loadingListenable: _loading,
        onBridgeMessage: _handleBridgeMessage,
        onLoadError: () => _beginClose(null),
      ),
    );
    _entry = entry;
    overlay.insert(entry);

    BackButtonInterceptor.add(_onBackButton);
    _interceptorAdded = true;

    if (loadTimeout > Duration.zero) {
      _loadTimer = Timer(loadTimeout, () {
        logger.w('[AliyunCaptcha] script load timed out');
        _beginClose(null);
      });
    }
    if (verifyTimeout > Duration.zero) {
      _verifyTimer = Timer(verifyTimeout, () {
        logger.w('[AliyunCaptcha] verification timed out');
        _beginClose(null);
      });
    }

    return completer.future;
  }

  @override
  void close() {
    _beginClose(null);
  }

  bool _onBackButton(bool stopDefaultButtonEvent, RouteInfo info) {
    if (_closing) return false;
    _beginClose(null);
    return true;
  }

  // 解析 WebView JS 桥接事件：仅记录事件类型与非敏感状态，禁止在日志中输出 captchaVerifyParam 原文。
  void _handleBridgeMessage(String rawMessage) {
    if (_closing) return;
    Map<String, dynamic> message;
    try {
      final decoded = jsonDecode(rawMessage);
      if (decoded is! Map) return;
      message = Map<String, dynamic>.from(decoded);
    } catch (_) {
      logger.w('[AliyunCaptcha] received malformed bridge payload');
      return;
    }

    final type = message['type']?.toString() ?? '';
    final payload = message['payload'];
    final payloadMap = payload is Map
        ? Map<String, dynamic>.from(payload)
        : const <String, dynamic>{};

    switch (type) {
      case 'ready':
        _loadTimer?.cancel();
        _loadTimer = null;
        _loading.value = false;
        logger.i('[AliyunCaptcha] SDK ready');
        return;
      case 'success':
        final param = payloadMap['captchaVerifyParam']?.toString() ?? '';
        if (param.isEmpty) {
          logger.w('[AliyunCaptcha] success callback missing verify param');
          _beginClose(null);
          return;
        }
        logger.i(
            '[AliyunCaptcha] challenge passed (paramLength=${param.length})');
        _beginClose(param);
        return;
      case 'fail':
        // 单次拼图滑块未对齐时 SDK 会自动刷新重试，保持弹窗开启等待用户继续滑动或主动关闭。
        logger.i('[AliyunCaptcha] slider attempt failed, awaiting retry');
        return;
      case 'close':
        logger.i('[AliyunCaptcha] closed by user');
        _beginClose(null);
        return;
      case 'error':
        logger.w('[AliyunCaptcha] SDK load or runtime error');
        _beginClose(null);
        return;
      default:
        return;
    }
  }

  // 两阶段安全关闭：先摘除 OverlayEntry 与拦截器并等待当前帧渲染完成，再向业务层返回结果。
  void _beginClose(String? verifyParam) {
    if (_closing) return;
    _closing = true;

    _loadTimer?.cancel();
    _loadTimer = null;
    _verifyTimer?.cancel();
    _verifyTimer = null;

    if (_interceptorAdded) {
      BackButtonInterceptor.remove(_onBackButton);
      _interceptorAdded = false;
    }

    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }

    if (identical(_activeSession, this)) {
      _activeSession = null;
    }

    void disposeLoading() {
      if (!_loadingDisposed) {
        _loadingDisposed = true;
        _loading.dispose();
      }
    }

    final pending = _completer;
    _completer = null;
    if (pending == null || pending.isCompleted) {
      disposeLoading();
      return;
    }

    final binding = SchedulerBinding.instance;
    binding.ensureVisualUpdate();
    binding.endOfFrame
        .timeout(const Duration(milliseconds: 300), onTimeout: () {})
        .whenComplete(() {
      disposeLoading();
      if (!pending.isCompleted) {
        pending.complete(verifyParam);
      }
    });
  }
}

class _MSXAliyunCaptchaOverlayWidget extends StatelessWidget {
  const _MSXAliyunCaptchaOverlayWidget({
    required this.html,
    required this.loadingListenable,
    required this.onBridgeMessage,
    required this.onLoadError,
  });

  final String html;
  final ValueListenable<bool> loadingListenable;
  final ValueChanged<String> onBridgeMessage;
  final VoidCallback onLoadError;

  @override
  Widget build(BuildContext context) {
    // 验证码遮罩与透明 WebView 容器：底层半透明遮罩承载弹出式滑块，加载完成前居中展示等待指示器。
    return Material(
      type: MaterialType.transparency,
      child: ColoredBox(
        color: const Color(0x59000000),
        child: Stack(
          fit: StackFit.expand,
          children: [
            InAppWebView(
              initialData: InAppWebViewInitialData(
                data: html,
                baseUrl: WebUri(MSXAliyunCaptchaConfig.baseUrl),
              ),
              initialSettings: InAppWebViewSettings(
                isInspectable: kDebugMode,
                transparentBackground: true,
                javaScriptEnabled: true,
                domStorageEnabled: true,
                useHybridComposition: true,
                overScrollMode: OverScrollMode.NEVER,
                mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                supportZoom: false,
              ),
              onWebViewCreated: (controller) {
                controller.addJavaScriptHandler(
                  handlerName: 'msxAliyunCaptcha',
                  callback: (args) {
                    if (args.isNotEmpty && args.first != null) {
                      onBridgeMessage(args.first.toString());
                    }
                    return null;
                  },
                );
              },
              onReceivedError: (controller, request, error) {
                final url = request.url.toString();
                if (request.isForMainFrame == true ||
                    url.contains('AliyunCaptcha.js')) {
                  onLoadError();
                }
              },
              onReceivedHttpError: (controller, request, errorResponse) {
                final url = request.url.toString();
                if (request.isForMainFrame == true ||
                    url.contains('AliyunCaptcha.js')) {
                  onLoadError();
                }
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: loadingListenable,
              builder: (context, isLoading, _) {
                if (!isLoading) return const SizedBox.shrink();
                return Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xB8000000),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const CupertinoActivityIndicator(
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
