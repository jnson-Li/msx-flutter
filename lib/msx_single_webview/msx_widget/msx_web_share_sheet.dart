import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';
import 'package:msx/msx_single_webview/msx_service/msx_web_share_platform.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

export 'package:msx/msx_single_webview/msx_service/msx_web_share_platform.dart'
    show MSXWebSharePlatformAdapter, MSXWebShareDefaultPlatformAdapter;

/// 跨 WebView 的 shareV2 会话协调器，维护全局互斥与弹窗生命周期。
class MSXWebShareCoordinator {
  static final MSXWebShareCoordinator _instance =
      MSXWebShareCoordinator._internal();
  factory MSXWebShareCoordinator() => _instance;
  MSXWebShareCoordinator._internal();

  int _sessionCounter = 0;
  int? _activeSessionId;
  BuildContext? _hostContext;
  ModalBottomSheetRoute<void>? _sheetRoute;
  bool _hostDisposed = false;
  VoidCallback? _unbindHost;
  bool _isSheetDismissed = false;
  bool _isActionRunning = false;

  /// 全局测试适配器注入
  static MSXWebSharePlatformAdapter? mockAdapter;
  static MSXWebSharePlatformAdapter get adapter =>
      mockAdapter ?? const MSXWebShareDefaultPlatformAdapter();

  /// 当前是否有活动会话占用
  bool get isBusy => _activeSessionId != null;

  /// 当前活动会话的所属宿主 context
  BuildContext? get hostContext => _hostContext;

  /// 尝试原子占用会话；若当前页面有效且空闲则返回分配的 sessionId，否则返回 null
  int? tryAcquireSession(BuildContext context) {
    if (_activeSessionId != null) {
      return null;
    }
    if (!isHostActiveAndVisible(context)) {
      return null;
    }
    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _hostContext = context;
    _hostDisposed = false;
    _sheetRoute = null;
    _isSheetDismissed = false;
    _isActionRunning = false;
    return sessionId;
  }

  /// 检查所属宿主页面是否仍处于前台可见有效状态
  bool isHostActiveAndVisible(BuildContext context) =>
      isMSXWebShareHostActiveAndVisible(context);

  /// 检查本次会话是否仍然合法有效
  bool isSessionValid(int sessionId) =>
      _activeSessionId == sessionId && !_hostDisposed;

  void bindHostDisposal(int sessionId, VoidCallback unbind) {
    if (_activeSessionId == sessionId) _unbindHost = unbind;
  }

  /// 页面和 Controller 共用此失效入口，平台动作仍在执行时只清理 UI。
  void disposeHost(BuildContext context) {
    if (!identical(context, _hostContext) || _activeSessionId == null) return;
    final sessionId = _activeSessionId!;
    _hostDisposed = true;
    if (_sheetRoute != null) {
      closeSheet(sessionId, immediate: true);
    } else if (!_isActionRunning) {
      releaseSession(sessionId);
    }
  }

  bool canUpdateSheet(int sessionId) =>
      isSessionValid(sessionId) &&
      _hostContext?.mounted == true &&
      _sheetRoute?.isCurrent == true &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  Future<void> waitForSheetDismissed(int sessionId) async {
    if (_activeSessionId == sessionId) await _sheetRoute?.completed;
  }

  /// 关联本次弹窗路由
  void attachSheetRoute(int sessionId, ModalBottomSheetRoute<void> route) {
    if (_activeSessionId == sessionId) {
      _sheetRoute = route;
    }
  }

  /// 标记动作开始执行，防止动作并发
  bool markActionStart(int sessionId) {
    if (canUpdateSheet(sessionId) && !_isActionRunning) {
      _isActionRunning = true;
      return true;
    }
    return false;
  }

  /// 标记动作执行结束；若弹窗已先行关闭，则在此处收尾并释放会话
  void markActionEnd(int sessionId) {
    if (_activeSessionId == sessionId) {
      _isActionRunning = false;
      if (_isSheetDismissed) {
        releaseSession(sessionId);
      }
    }
  }

  /// 弹窗已从屏幕移除（关闭动画结束）
  void onSheetDismissed(int sessionId) {
    if (_activeSessionId == sessionId) {
      _isSheetDismissed = true;
      if (!_isActionRunning) {
        releaseSession(sessionId);
      }
    }
  }

  /// 关闭本次弹窗路由（安全关闭，不误关其他页面）
  void closeSheet(int sessionId, {bool immediate = false}) {
    if (_activeSessionId != sessionId) return;
    final route = _sheetRoute;
    final navigator = route?.navigator;
    if (route == null || navigator == null || !route.isActive) return;
    if (!immediate && route.isCurrent) {
      navigator.pop();
    } else {
      // 页面销毁可能发生在构建阶段，推迟路由修改以避开 Navigator 锁。
      void removeOwnedRoute() {
        if (navigator.mounted && route.isActive) navigator.removeRoute(route);
      }

      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) => removeOwnedRoute());
      } else {
        removeOwnedRoute();
      }
    }
  }

  /// 释放本次会话
  void releaseSession(int sessionId) {
    if (_activeSessionId == sessionId) {
      _unbindHost?.call();
      _unbindHost = null;
      _activeSessionId = null;
      _hostDisposed = false;
      _hostContext = null;
      _sheetRoute = null;
      _isSheetDismissed = false;
      _isActionRunning = false;
    }
  }

  /// 重置协调器状态（主要供测试使用）
  void reset() {
    _unbindHost?.call();
    _unbindHost = null;
    _activeSessionId = null;
    _hostDisposed = false;
    _hostContext = null;
    _sheetRoute = null;
    _isSheetDismissed = false;
    _isActionRunning = false;
  }
}

/// 弹出 shareV2 分享底部弹窗
Future<void> showMSXWebShareSheet({
  required BuildContext context,
  required MSXWebSharePayload payload,
  required int sessionId,
  required VoidCallback onFirstFrame,
  required VoidCallback onDismissed,
  MSXWebSharePlatformAdapter? adapter,
}) async {
  final platformAdapter = adapter ?? MSXWebShareCoordinator.adapter;

  final route = ModalBottomSheetRoute<void>(
    isScrollControlled: true,
    isDismissible: true,
    modalBarrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    capturedThemes: InheritedTheme.capture(
        from: context, to: Navigator.of(context).context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    builder: (_) => _MSXWebShareSheetContainer(
      hostContext: context,
      payload: payload,
      sessionId: sessionId,
      onFirstFrame: onFirstFrame,
      adapter: platformAdapter,
    ),
  );
  MSXWebShareCoordinator().attachSheetRoute(sessionId, route);
  await Navigator.of(context).push(route);
  await route.completed;

  MSXWebShareCoordinator().onSheetDismissed(sessionId);
  onDismissed();
}

class _MSXWebShareSheetContainer extends StatefulWidget {
  final BuildContext hostContext;
  final MSXWebSharePayload payload;
  final int sessionId;
  final VoidCallback onFirstFrame;
  final MSXWebSharePlatformAdapter adapter;

  const _MSXWebShareSheetContainer({
    required this.hostContext,
    required this.payload,
    required this.sessionId,
    required this.onFirstFrame,
    required this.adapter,
  });

  @override
  State<_MSXWebShareSheetContainer> createState() =>
      _MSXWebShareSheetContainerState();
}

class _MSXWebShareSheetContainerState
    extends State<_MSXWebShareSheetContainer> {
  bool _isActionExecuting = false;
  ImageProvider? _previewProvider;

  Future<void> _evictPreview(ImageProvider? provider) async {
    if (provider == null) return;
    try {
      await provider.evict();
    } catch (error) {
      logger.w('web share preview cleanup failed: ${error.runtimeType}');
    }
  }

  @override
  void dispose() {
    unawaited(_evictPreview(_previewProvider));
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onFirstFrame();
      }
    });
  }

  bool get _canUpdateSheet =>
      mounted && MSXWebShareCoordinator().canUpdateSheet(widget.sessionId);

  String _resolveContent(BuildContext context) {
    final defaultSlogan = context.l10n().web_share_default_slogan;
    return widget.payload.resolveContent(defaultSlogan);
  }

  String _resolveFullText(BuildContext context) {
    final content = _resolveContent(context);
    return '$content\n${widget.payload.url}';
  }

  Future<void> _handleAction(Future<void> Function() action) async {
    if (_isActionExecuting) return;
    final coordinator = MSXWebShareCoordinator();
    if (!coordinator.markActionStart(widget.sessionId)) return;

    setState(() => _isActionExecuting = true);
    try {
      await action();
    } catch (error) {
      logger.w('web share action failed: ${error.runtimeType}');
      if (mounted && _canUpdateSheet) {
        XCMToast.error(context.l10n().share_failed);
      }
    } finally {
      coordinator.markActionEnd(widget.sessionId);
      if (mounted) {
        setState(() => _isActionExecuting = false);
      }
    }
  }

  void _onTelegram() {
    _handleAction(() async {
      final text = _resolveContent(context);
      final ok = await widget.adapter.shareToTelegram(
        text,
        widget.payload.url,
      );
      if (!ok && mounted && _canUpdateSheet) {
        XCMToast.error(context.l10n().share_open_failed);
      }
    });
  }

  void _onX() {
    _handleAction(() async {
      final fullText = _resolveFullText(context);
      final ok = await widget.adapter.shareToX(fullText);
      if (!ok && mounted && _canUpdateSheet) {
        XCMToast.error(context.l10n().share_open_failed);
      }
    });
  }

  void _onCopy() {
    _handleAction(() async {
      final fullText = _resolveFullText(context);
      final ok = await widget.adapter.copyText(fullText);
      if (mounted && _canUpdateSheet) {
        if (ok) {
          XCMToast.message(context.l10n().copy_success);
        } else {
          XCMToast.error(context.l10n().copy_failed);
        }
      }
    });
  }

  void _onSave() {
    if (widget.payload.type != MSXWebShareType.image) return;
    _handleAction(() async {
      final ok = await widget.adapter.saveImageFile(
        widget.payload.imageBytes!,
        widget.payload.imageFormat!,
      );
      if (mounted && _canUpdateSheet) {
        if (ok) {
          XCMToast.message(context.l10n().share_save_success);
          MSXWebShareCoordinator().closeSheet(widget.sessionId);
        } else {
          XCMToast.error(context.l10n().share_save_fail);
        }
      }
    });
  }

  void _onMore() {
    // 关闭动画结束后 State 已释放，提前取出所需数据和宿主。
    final host = widget.hostContext;
    final payload = widget.payload;
    final adapter = widget.adapter;
    final sessionId = widget.sessionId;
    final fullText = _resolveFullText(context);
    _handleAction(() async {
      final coordinator = MSXWebShareCoordinator();
      final dismissed = coordinator.waitForSheetDismissed(sessionId);
      coordinator.closeSheet(sessionId);
      await dismissed;
      if (!host.mounted ||
          !coordinator.isSessionValid(sessionId) ||
          !coordinator.isHostActiveAndVisible(host)) {
        return;
      }
      try {
        if (payload.type == MSXWebShareType.text) {
          await adapter.shareText(fullText, context: host);
        } else {
          await adapter.shareImageFile(
              payload.imageBytes!, payload.imageFormat!,
              text: fullText, context: host);
        }
      } catch (error) {
        logger.w('web system share failed: ${error.runtimeType}');
        if (host.mounted &&
            coordinator.isSessionValid(sessionId) &&
            coordinator.isHostActiveAndVisible(host)) {
          XCMToast.error(host.l10n().share_failed);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.payload.type == MSXWebShareType.text) {
      return _buildTextSheet(context);
    } else {
      return _buildImageSheet(context);
    }
  }

  Widget _buildTextSheet(BuildContext context) {
    final colors = context.cvColors();

    return Container(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 顶部标题栏：左侧「分享」，右侧关闭按钮「✕」
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().share,
                    style: colors.textFirst.s18W700,
                  ),
                  IconButton(
                    key: const Key('msx_web_share_close_btn'),
                    splashRadius: 20,
                    icon: Icon(
                      Icons.close,
                      color: colors.textSecond,
                      size: 20,
                    ),
                    onPressed: () =>
                        MSXWebShareCoordinator().closeSheet(widget.sessionId),
                  ),
                ],
              ),
            ),
            // 四个分享动作项：Telegram / X / 复制 / 更多
            IgnorePointer(
              ignoring: _isActionExecuting,
              child: Opacity(
                opacity: _isActionExecuting ? 0.6 : 1.0,
                child: MSXShareBottomActionWidget(
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  actions: [
                    MSXShareActionItem.telegram(onTap: _onTelegram),
                    MSXShareActionItem.x(onTap: _onX),
                    MSXShareActionItem.copy(onTap: _onCopy),
                    MSXShareActionItem.more(onTap: _onMore),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSheet(BuildContext context) {
    final colors = context.cvColors();
    final mediaQuery = MediaQuery.of(context);
    // ModalBottomSheetRoute 会移除顶部 padding，安全区从宿主 View 获取。
    final safeInsets = MediaQueryData.fromView(View.of(context)).viewPadding;
    final availableHeight =
        mediaQuery.size.height - safeInsets.top - safeInsets.bottom;
    final maxSheetHeight = availableHeight * 0.8;

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        color: colors.layerModel,
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final previewWidth =
              (constraints.maxWidth - 32).clamp(1.0, double.infinity);
          final previewHeight =
              (constraints.maxHeight - 160).clamp(40.0, double.infinity);
          final width = widget.payload.imageWidth ?? 1;
          final height = widget.payload.imageHeight ?? 1;
          final scale = (previewWidth / width)
              .clamp(0.0, previewHeight / height)
              .clamp(0.0, 1.0);
          final decodeWidth = (width * scale * dpr).ceil().clamp(1, width);
          final decodeHeight = (height * scale * dpr).ceil().clamp(1, height);
          final preview = Image.memory(widget.payload.imageBytes!,
              fit: BoxFit.contain,
              cacheWidth: decodeWidth,
              cacheHeight: decodeHeight);
          if (_previewProvider != preview.image) {
            unawaited(_evictPreview(_previewProvider));
            _previewProvider = preview.image;
          }
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: Center(
                      child: Container(
                          width: 33,
                          height: 4,
                          decoration: BoxDecoration(
                              color: colors.borderDefault,
                              borderRadius: BorderRadius.circular(2)))),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(context.l10n().share,
                      style: colors.textFirst.s18W700),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                      child: Container(
                    constraints: BoxConstraints(maxHeight: previewHeight),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.borderDefault)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: preview,
                    ),
                  )),
                ),
                const SizedBox(height: 12),
                IgnorePointer(
                  ignoring: _isActionExecuting,
                  child: Opacity(
                    opacity: _isActionExecuting ? 0.6 : 1.0,
                    child: MSXShareBottomActionWidget(
                      padding: const EdgeInsets.only(bottom: 16),
                      actions: [
                        MSXShareActionItem.telegram(onTap: _onTelegram),
                        MSXShareActionItem.x(onTap: _onX),
                        MSXShareActionItem.copy(onTap: _onCopy),
                        MSXShareActionItem.save(onTap: _onSave),
                        MSXShareActionItem.more(onTap: _onMore),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
