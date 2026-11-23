import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import 'msx_open_platform_repository.dart';
import 'msx_web_game_bridge.dart';
import 'msx_web_game_controller.dart';
import 'msx_web_game_device_info.dart';
import 'msx_web_game_link_policy.dart';
import 'msx_web_game_oauth_overlay.dart';
import 'msx_web_game_save_image.dart';
import 'msx_web_game_texts.dart';
import 'msx_web_game_theme.dart';
import 'msx_web_game_transfer_sheet.dart';

/// WebGame 容器页：用 WebView 打开开放平台应用的 H5（如 AI 量化），
/// 并提供 OAuth 授权、资金划转、保存图片等 JSBridge 能力，对应 RN `WebGameIndex` + `GameWebView`。
class MSXWebGamePage extends StatefulWidget {
  const MSXWebGamePage({
    super.key,
    required this.appId,
    this.uri,
    this.title,
    this.theme,
    this.repository,
  });

  /// 开放平台应用 ID。
  final String appId;

  /// 指定 H5 地址；为空时使用应用配置里的地址。
  final String? uri;

  /// 指定标题；为空时使用应用名称。
  final String? title;

  /// 路由指定的主题（dark / light）。
  final String? theme;

  @visibleForTesting
  final MSXOpenPlatformRepository? repository;

  @override
  State<MSXWebGamePage> createState() => _MSXWebGamePageState();
}

class _MSXWebGamePageState extends State<MSXWebGamePage> {
  late final String _tag = 'web_game_${identityHashCode(this)}';
  MSXWebGameController? _controller;
  MSXWebGameTransferSheetPresenter? _presenter;
  InAppWebViewController? _webViewController;

  /// 本页面会话的桥令牌，只注入主框架脚本，用于过滤第三方 iframe 的 JSBridge 调用。
  final String _bridgeToken = generateWebGameBridgeToken();

  /// 主框架加载失败时的 WebView 重建序号，用于「重新加载」。
  int _reloadSeq = 0;
  bool _mainFrameFailed = false;

  /// 开放平台设备请求头，异步读取完成后才创建 WebView。
  Map<String, String>? _headers;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    _setUp();
  }

  /// 创建页面控制器并开始加载：控制器与页面同生命周期，页面销毁时在 [dispose] 释放。
  void _setUp() {
    final controller = MSXWebGameController(
      appId: widget.appId,
      paramUri: widget.uri,
      paramTitle: widget.title,
      paramTheme: widget.theme,
      texts: MSXWebGameL10nTexts(context),
      repository: widget.repository ?? MSXOpenPlatformRepository(),
      languageId: resolveWebGameLanguageId,
      appUserTheme: () => MSXAppInfoManager().appInfo?.themeMode,
      getSession: currentWebGameSession,
      // 用户取消 OAuth 授权后关闭页面。
      onClosePage: _closePage,
    );
    Get.put<MSXWebGameController>(controller, tag: _tag);
    controller.scriptRunner = _runScript;
    controller.saveImageHandler = (params) =>
        handleWebGameSaveImage(params, () => mounted ? context : null);
    _controller = controller;

    _presenter = MSXWebGameTransferSheetPresenter(
      controller: controller.transfer,
      contextGetter: () => mounted ? context : null,
    )..attach();

    _loadHeaders();
    controller.load();
  }

  Future<void> _loadHeaders() async {
    final headers = await buildWebGameDeviceHeaders();
    if (!mounted) return;
    setState(() => _headers = headers);
  }

  /// 重新加载：清掉失败标记，重新选镜像并重建 WebView。
  void _reloadWebView() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    setState(() {
      _mainFrameFailed = false;
      _reloadSeq++;
    });
    // 重新拉取详情并重新选择镜像，而不是只重建 WebView 去加载同一个失效地址。
    controller.reloadAfterFailure();
  }

  Future<void> _runScript(String script) async {
    final webView = _webViewController;
    if (webView == null) return;
    await webView.evaluateJavascript(source: script);
  }

  void _closePage() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _presenter?.dispose();
    _presenter = null;
    _webViewController = null;
    if (_controller != null) {
      Get.delete<MSXWebGameController>(tag: _tag);
      _controller = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    return Obx(() {
      final theme = controller.displayTheme;
      final colors = MSXWebGamePageColors.of(theme);
      final loadFailed = _mainFrameFailed || controller.loadError.value != null;
      // 页面禁用返回手势与返回键，只能通过右上角关闭按钮离开；OAuth 弹窗显示时返回键等同取消。
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (!loadFailed && controller.oauth.modal.value.visible) {
            controller.oauth.onCancel();
          }
        },
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: colors.background,
              appBar: _buildAppBar(controller, colors),
              body: _buildBody(controller, colors),
            ),
            if (!loadFailed)
              MSXWebGameOAuthOverlay(
                controller: controller.oauth,
                theme: () => controller.displayTheme,
              ),
          ],
        ),
      );
    });
  }

  /// 标题栏：左侧标题，右侧胶囊关闭按钮。
  PreferredSizeWidget _buildAppBar(
    MSXWebGameController controller,
    MSXWebGamePageColors colors,
  ) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: colors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 16,
      title: Text(
        controller.title.value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colors.text,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closePage,
              child: Container(
                width: 56,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.closeBackground,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: colors.closeBorder),
                ),
                child: Icon(Icons.close, size: 18, color: colors.icon),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 页面主体：应用信息加载中 / 加载失败 / 域名被拦截 / WebView（首次加载期间叠加加载遮罩）。
  Widget _buildBody(
      MSXWebGameController controller, MSXWebGamePageColors colors) {
    final l10n = context.l10n();
    final loadError = controller.loadError.value;
    if (loadError != null) {
      final String message;
      switch (loadError) {
        case MSXWebGameLoadError.missingAppId:
          message = l10n.web_game_missing_app_id;
          break;
        case MSXWebGameLoadError.missingH5Url:
          message = l10n.web_game_missing_h5_url;
          break;
        case MSXWebGameLoadError.loadAppFailed:
          message = l10n.web_game_load_app_failed;
          break;
      }
      return _MessageView(
        title: l10n.web_game_cannot_open_game,
        message: message,
        colors: colors,
      );
    }

    final uri = controller.h5Uri.value;
    if (controller.loading.value || uri == null) {
      return _LoadingView(colors: colors);
    }

    if (controller.loadState.value == MSXWebGameLoadState.blocked) {
      final blocked = controller.blockError.value;
      final message = blocked?.error == MSXWebAuthDomainError.domainUnauthorized
          ? l10n.web_game_domain_unauthorized(blocked?.hostname ?? '')
          : l10n.web_game_invalid_url;
      return _MessageView(
        title: l10n.web_game_cannot_open_page,
        message: message,
        hint: l10n.web_game_auth_domain_hint,
        actionLabel: l10n.back,
        onAction: _closePage,
        colors: colors,
      );
    }

    final headers = _headers;
    if (headers == null) {
      return _LoadingView(colors: colors);
    }

    return Stack(
      children: [
        Positioned.fill(child: _buildWebView(controller, uri, headers)),
        // 主框架加载失败：盖住白屏，提供重新加载入口。
        if (_mainFrameFailed)
          Positioned.fill(
            child: ColoredBox(
              color: colors.background,
              child: _MessageView(
                title: l10n.web_game_cannot_open_page,
                message: l10n.network_error_and_retry,
                actionLabel: l10n.reload_again,
                onAction: _reloadWebView,
                colors: colors,
              ),
            ),
          ),
        if (!_mainFrameFailed && controller.showLoading)
          Positioned.fill(
            child: ColoredBox(
              color: colors.background,
              child: _LoadingView(colors: colors),
            ),
          ),
      ],
    );
  }

  Widget _buildWebView(
    MSXWebGameController controller,
    String uri,
    Map<String, String> headers,
  ) {
    final userAgent = MSXAppInfoManager().appInfo?.userAgent;
    final reloadSeq = _reloadSeq;
    // 插件交给 onWebViewCreated 与其他回调的是两个不同的包装对象，只是共用同一个底层
    // 平台控制器，所以不能用 identical 比较包装对象，否则所有加载回调都会被丢弃。
    bool isCurrentView(InAppWebViewController webView) =>
        mounted &&
        reloadSeq == _reloadSeq &&
        identical(_webViewController?.platform, webView.platform);

    void handleLoadFailure(WebResourceRequest request) {
      final mainFrame = request.isForMainFrame == true;
      controller.pageLoadTracker.failed(
        url: request.url.toString(),
        mainFrame: mainFrame,
      );
      if (!mainFrame || _mainFrameFailed) return;
      controller.onWebLoadEnd();
      setState(() => _mainFrameFailed = true);
    }

    return InAppWebView(
      key: ValueKey('$uri#$reloadSeq'),
      initialUrlRequest: URLRequest(url: WebUri(uri), headers: headers),
      // 在文档开始加载时注入 JSBridge，仅主框架生效，避免第三方 iframe 获得桥接能力。
      initialUserScripts: UnmodifiableListView([
        UserScript(
          source: buildWebGameUserScript(_bridgeToken),
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          forMainFrameOnly: true,
        ),
      ]),
      initialSettings: InAppWebViewSettings(
        isInspectable: kDebugMode,
        javaScriptEnabled: true,
        domStorageEnabled: true,
        useHybridComposition: true,
        supportZoom: false,
        transparentBackground: true,
        supportMultipleWindows: true,
        javaScriptCanOpenWindowsAutomatically: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        userAgent: userAgent != null && userAgent.isNotEmpty ? userAgent : null,
      ),
      onWebViewCreated: (webView) {
        if (!mounted || reloadSeq != _reloadSeq) return;
        _webViewController = webView;
        webView.addJavaScriptHandler(
          handlerName: kWebGameBridgeHandlerName,
          callback: (args) {
            // 只接受带主框架令牌的消息，丢弃第三方 iframe 伪造的桥调用。
            final message = extractTrustedBridgeMessage(args, _bridgeToken);
            if (message != null) {
              controller.onBridgeMessage(message,
                  checkCurrentDocument: (script) async {
                if (!isCurrentView(webView)) return false;
                final result = await webView.evaluateJavascript(source: script);
                return isCurrentView(webView) &&
                    (result == true || result == 'true');
              });
            }
            return null;
          },
        );
      },
      shouldOverrideUrlLoading: (webView, action) =>
          _onShouldOverrideUrlLoading(controller, action),
      onCreateWindow: (webView, action) =>
          _onCreateWindow(controller, webView, action),
      onLoadStart: (webView, url) {
        if (!isCurrentView(webView)) return;
        controller.onWebLoadStart(url: url?.toString());
      },
      onLoadStop: (webView, url) {
        if (!isCurrentView(webView)) return;
        controller.onWebLoadEnd(url: url?.toString());
      },
      // 仅调试构建输出 H5 请求失败的主机、路径与状态码（不含查询参数和请求体），用于定位 H5 后端报错。
      onReceivedHttpError: (webView, request, response) {
        if (!isCurrentView(webView)) return;
        handleLoadFailure(request);
        if (!kDebugMode) return;
        final url = request.url;
        debugPrint(
            '[WebGame] H5 请求失败 ${response.statusCode} ${url.host}${url.path}');
      },
      onConsoleMessage: (webView, message) {
        if (!kDebugMode || message.messageLevel != ConsoleMessageLevel.ERROR) {
          return;
        }
        debugPrint('[WebGame] H5 控制台错误: ${message.message.length} 字符');
      },
      onReceivedError: (webView, request, error) {
        if (!isCurrentView(webView) ||
            error.type == WebResourceErrorType.CANCELLED) {
          return;
        }
        handleLoadFailure(request);
      },
    );
  }

  /// 主框架导航分流：授权域名内放行，域名外与非 http(s) 协议交给系统，非法地址拦截。
  Future<NavigationActionPolicy> _onShouldOverrideUrlLoading(
    MSXWebGameController controller,
    NavigationAction action,
  ) async {
    if (action.isForMainFrame == false) return NavigationActionPolicy.ALLOW;
    final url = action.request.url?.toString();
    if (url == null || isInlineNavigationUrl(url)) {
      return NavigationActionPolicy.ALLOW;
    }

    final decision =
        resolveLinkNavigationAction(url, controller.navigationAuthDomain);
    switch (decision.action) {
      case MSXLinkNavigationAction.allow:
        return NavigationActionPolicy.ALLOW;
      case MSXLinkNavigationAction.external:
        await _openExternal(url);
        return NavigationActionPolicy.CANCEL;
      case MSXLinkNavigationAction.block:
        return NavigationActionPolicy.CANCEL;
    }
  }

  /// H5 通过 window.open / target=_blank 打开新窗口：不创建新 WebView，
  /// 授权域名内在当前页面跳转，其余按外部链接处理。
  Future<bool> _onCreateWindow(
    MSXWebGameController controller,
    InAppWebViewController webView,
    CreateWindowAction action,
  ) async {
    final url = action.request.url?.toString();
    if (url == null || isInlineNavigationUrl(url)) return true;

    final decision =
        resolveLinkNavigationAction(url, controller.navigationAuthDomain);
    switch (decision.action) {
      case MSXLinkNavigationAction.allow:
        await webView.evaluateJavascript(
          source: 'window.location.href = ${jsonEncode(url)};',
        );
        break;
      case MSXLinkNavigationAction.external:
        await _openExternal(url);
        break;
      case MSXLinkNavigationAction.block:
        break;
    }
    return true;
  }

  Future<void> _openExternal(String url) async {
    final opened = await openExternalUrl(url);
    if (!opened && mounted) {
      XCMToast.error(context.l10n().web_game_error_toast);
    }
  }
}

/// 居中的全局 Logo 描边 loading（与 App 其他页面的加载态一致），不带文案。
///
/// 指示器的明暗配色取自 `Theme.brightness`（跟随 App 主题），而本页面背景按 H5 的主题
/// （[MSXWebGamePageColors]）取色，两者可能不同；因此用 [MSXWebGameLoadingView] 把亮度
/// 对齐到页面实际背景，避免出现深色背景上的深色描边。
class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.colors});

  final MSXWebGamePageColors colors;

  @override
  Widget build(BuildContext context) =>
      MSXWebGameLoadingView(background: colors.background);
}

/// 页面级 Logo loading：[background] 是页面背景色，按其明暗选择描边配色。
@visibleForTesting
class MSXWebGameLoadingView extends StatelessWidget {
  const MSXWebGameLoadingView({super.key, required this.background});

  final Color background;

  @override
  Widget build(BuildContext context) {
    final brightness = background.computeLuminance() < 0.5
        ? Brightness.dark
        : Brightness.light;
    return Center(
      child: Theme(
        data: Theme.of(context).copyWith(brightness: brightness),
        child: const MSXLogoLoadingIndicator(),
      ),
    );
  }
}

/// 错误或拦截提示：标题、原因、可选提示和可选操作按钮。
class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.title,
    required this.message,
    required this.colors,
    this.hint,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? hint;
  final String? actionLabel;
  final VoidCallback? onAction;
  final MSXWebGamePageColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: colors.text),
            ),
            if (hint != null) ...[
              const SizedBox(height: 8),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12, color: colors.text.withValues(alpha: 0.6)),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 24),
              TextButton(
                onPressed: onAction,
                child:
                    Text(actionLabel!, style: TextStyle(color: colors.loader)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
