import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_statusbar_utils.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_fail.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_scaffold.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_common/msx_base/msx_base_state.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

class MSXInitRequest {
  String? title;
  String url;

  /// 是否向页面注入平台登录凭据（token Cookie 与 JS Bridge 的 token 方法）。
  /// 默认 true 保持原有行为；第三方页面必须传 false，避免平台 JWT 外泄。
  final bool injectPlatformCredential;
  final bool isDevToolPreview;

  MSXInitRequest(this.url, {
    this.title,
    this.injectPlatformCredential = true,
    this.isDevToolPreview = false,
  });
}

class MSXWebViewPage extends StatefulWidget {
  final MSXInitRequest initRequest;

  const MSXWebViewPage({
    Key? key,
    required this.initRequest,
  }) : super(key: key);

  @override
  MSX_DappPageState createState() => MSX_DappPageState();
}

class MSX_DappPageState
    extends MSXBaseState<MSXWebViewPage, MSXWebViewController>
    with LifecycleAware, LifecycleMixin {
  static const _loadingFadeDuration = Duration(milliseconds: 400);

  /// 页面当前是否对用户可见（被其他页面覆盖或 App 退到后台时为 false）。
  bool _isVisible = false;

  /// 当前是否已临时覆盖为浅色状态栏，用于成对恢复，避免重复发送原生事件。
  bool _isStatusBarOverridden = false;

  Worker? _hideNavWorker;

  @override
  MSXWebViewController? createController() => MSXWebViewController(
      title: widget.initRequest.title,
      sourceUrl: widget.initRequest.url,
      injectPlatformCredential: widget.initRequest.injectPlatformCredential,
      isDevToolPreview: widget.initRequest.isDevToolPreview);

  @override
  void onReady() {
    if (!mounted) return;
    final webViewBridge = MSXWebViewBridge(
        context: context,
        controller: controller,
        injectPlatformCredential:
            widget.initRequest.injectPlatformCredential);
    controller.webViewController.addJavaScriptObject(webViewBridge);
    controller.webViewController.addJavaScriptChannel("jc_h5",
        onMessageReceived: (message) {
      webViewBridge.handleOldVersionJs(message.message);
    });
    // H5 尚未支持 firstScreenReady，暂不注册该通道，由 onPageFinished 交接关闭入口。
    controller.webViewController
        .setBackgroundColor(_pageBackgroundColor(context));
    // 原生导航栏显隐变化会改变状态栏区域的背景来源，需同步状态栏内容颜色。
    _hideNavWorker = ever<bool>(controller.needHideNav, (_) {
      _syncStatusBarStyle();
    });
    controller.loadUrl(widget.initRequest.url);
    super.onReady();
  }

  @override
  void onClose() {
    _hideNavWorker?.dispose();
    _hideNavWorker = null;
    _isVisible = false;
    _syncStatusBarStyle();
    super.onClose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _isVisible = true;
      controller.isPageVisible = true;
      _syncStatusBarStyle();
      // 从登录页返回后让 H5 带上最新登录态。
      controller.reloadIfLoginPending();
    } else if (event == LifecycleEvent.invisible) {
      _isVisible = false;
      controller.isPageVisible = false;
      _syncStatusBarStyle();
    }
  }

  /// 仅暗黑主题 H5（如福利中心）在日间模式下隐藏原生导航栏时，强制状态栏为浅色内容。
  ///
  /// iOS 状态栏由原生 FlutterViewController 统一控制，AnnotatedRegion 不生效，
  /// 需通过原生事件临时覆盖；该覆盖对所有 Flutter 页面全局生效，因此页面不可见
  /// 或销毁时必须按 App 主题恢复，避免后续日间页面出现白底白字。
  void _syncStatusBarStyle() {
    final shouldOverride = _isVisible &&
        shouldForceLightStatusBar(
          darkOnlyPage: controller.isDarkOnlyPage,
          hideNav: controller.needHideNav.value,
          appDarkMode: MSXAppInfoManager().appInfo?.themeMode == 'dark',
        );
    if (shouldOverride == _isStatusBarOverridden) return;
    _isStatusBarOverridden = shouldOverride;
    if (shouldOverride) {
      MSXStatusBarUtils.setStatusBarStyleLight();
    } else {
      MSXStatusBarUtils.setStatusBarStyleDefault();
    }
  }

  /// 仅暗黑主题 H5 固定使用暗黑背景，保证状态栏区域、加载遮罩与网页底色一致。
  Color _pageBackgroundColor(BuildContext context) {
    return controller.isDarkOnlyPage
        ? MSXColors.dark().bgFirst
        : context.cvColors().bgFirst;
  }

  /// 加载进度指示器颜色：白天模式黑色，暗夜模式白色；仅暗黑主题 H5 固定为白色。
  Color _progressColor(BuildContext context) {
    return resolveWebViewProgressColor(
      context: context,
      isDarkOnlyPage: controller.isDarkOnlyPage,
    );
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXWebViewAppBar(
      onClose: _onClose,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (wantKeepAlive) {
      super.build(context);
    }
    MediaQuery.sizeOf(context);
    // 导航栏状态变化时同步更新 Scaffold，确保隐藏原生栏后系统顶部安全区仍有效。
    return Obx(() => MSXWebViewScaffold(
          hideNavigationBar: controller.needHideNav.value,
          fullScreen: controller.needFullScreen.value,
          horizontalSafeArea: controller.safeArea.value,
          backgroundColor: _pageBackgroundColor(context),
          // Android 由 AnnotatedRegion 驱动状态栏；是否传值按入口固定，避免 WebView 重新挂载。
          systemOverlayStyle: controller.isDarkOnlyPage
              ? MSXJCThemeData.overlayStyleDark
              : null,
          appBar: buildAppBar(context),
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          bottomNavigationBar: buildBottomNavigationBar(context),
          child: buildBody(context),
        ));
  }

  @override
  Widget buildBody(BuildContext context) {
    if (!MSXDevToolConfig.isEnabled) {
      return _buildWebViewBody(context, showWebViewArea: false);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: MSXDevToolConfig.showWebViewAreaListenable,
      builder: (context, enabled, child) =>
          _buildWebViewBody(context, showWebViewArea: enabled),
    );
  }

  Widget _buildWebViewBody(BuildContext context, {required bool showWebViewArea}) {
    final url = widget.initRequest.url;
    return Obx(() {
      final hideNavigation = controller.needHideNav.value;
      final showWebViewSize = showWebViewArea && hideNavigation;
      final hasError = controller.hasPageLoadError;
      final showLoading = !hasError && controller.showLoadingOverlay;
      final showNativeClose = controller.showNativeClose;
      return PopScope(
          canPop: controller.canPopAppRoute,
          onPopInvokedWithResult: (didPop, result) => _onSystemBack(didPop),
          child: Stack(
            children: [
              MSXWebView(initUri: url),
              if (showLoading)
                Positioned.fill(
                  child: AbsorbPointer(
                    child: ColoredBox(
                      color: showWebViewSize
                          ? const Color(0xFFE2F7F4)
                          : _pageBackgroundColor(context),
                      child: Center(
                        child: MSXWebViewLoadingIndicator(
                          isDarkOnlyPage: controller.isDarkOnlyPage,
                        ),
                      ),
                    ),
                  ),
                ),
              if (!hideNavigation && !hasError) _buildLoadProgressUI(),
              if (hasError) MSXWebViewFail(),
              if (hideNavigation)
                _buildLoadingControls(
                  showNativeClose: showNativeClose,
                  hasError: hasError || controller.hasUnattributedHttpError,
                  showWebViewArea: showWebViewSize,
                ),
              if (showWebViewSize) _buildWebViewSizeLabel(),
            ],
          ));
    });
  }

  /// 标记 WebView 容器的实际布局尺寸，不拦截网页交互。
  Widget _buildWebViewSizeLabel() {
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, constraints) => Align(
              alignment: Alignment.topRight,
              child: ColoredBox(
                color: const Color(0xFF008176),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text(
                    'WebView ${constraints.maxWidth.toStringAsFixed(1)} × '
                    '${constraints.maxHeight.toStringAsFixed(1)} dp',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingControls({
    required bool showNativeClose,
    required bool hasError,
    required bool showWebViewArea,
  }) {
    final cornerInsets = MSXNavigationSafeArea.cornerInsets;
    final closeTop = controller.needFullScreen.value ? cornerInsets.top : 0.0;
    final closeLeft = controller.safeArea.value
        ? 0.0
        : cornerInsets.left + MSXWebViewAppBar.extraHorizontalInset;
    return Positioned.fill(
      key: const Key('msx-webview-loading-controls'),
      child: SafeArea(
        bottom: false,
        left: false,
        right: false,
        child: Stack(
          children: [
            if (!hasError)
              Positioned(
                top: MSXUIConstants.px_44,
                left: 0,
                child: IgnorePointer(
                  child: _buildLoadProgressUI(
                    documentFinished: !showNativeClose,
                  ),
                ),
              ),
            if (showNativeClose)
              Positioned(
                top: closeTop,
                left: closeLeft,
                child: _buildNativeClose(
                  hasError: hasError,
                  showWebViewArea: showWebViewArea,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNativeClose({
    required bool hasError,
    required bool showWebViewArea,
  }) {
    const iconSize = MSXUIConstants.px_24;
    const iconLeft = MSXUIConstants.px_16;
    const iconTop = MSXUIConstants.px_10;
    final width = iconSize + 2 * MSXNavigationSafeArea.backIconHorizontalPadding;
    final button = Material(
      type: hasError || showWebViewArea
          ? MaterialType.canvas
          : MaterialType.transparency,
      color: showWebViewArea
          ? const Color(0xFFFFD79A)
          : hasError
              ? _pageBackgroundColor(context)
              : null,
      child: MSXWebViewCloseButton(
        key: const Key('msx-webview-native-close'),
        useBackIcon: true,
        // 点击区域与 AppBar 对齐，图标仍沿用 H5 的左侧位置。
        padding: EdgeInsets.fromLTRB(iconLeft, iconTop,
            width - iconSize - iconLeft, iconTop),
        color: showWebViewArea
            ? const Color(0xFF412300)
            : controller.isDarkOnlyPage
                ? MSXColors.dark().textFirst
                : null,
        onPressed: _onClose,
      ),
    );
    return SafeArea(
      top: false,
      bottom: false,
      right: false,
      child: showWebViewArea
          ? _buildNativeCloseDebugOverlay(button, width)
          : button,
    );
  }

  /// 尺寸标签贴在按钮右侧，既不撑开按钮，也不拦截网页点击。
  Widget _buildNativeCloseDebugOverlay(Widget button, double width) {
    final widthLabel = width.toStringAsFixed(0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          left: width + 4,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Center(
                child: ColoredBox(
                  color: const Color(0xFF8A4B08),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      'App 返回 · $widthLabel × 44 dp · 非导航栏',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 网页加载进度条
  Widget _buildLoadProgressUI({bool? documentFinished}) {
    return Obx(() {
      var progress = controller.loadProgress.value;
      if (documentFinished == true) {
        progress = 100;
      } else if (documentFinished == false && progress == 100) {
        progress = 99;
      }
      final bar = Container(
        key: const Key('msx-webview-progress-bar'),
        color: _progressColor(context),
        height: 2,
        width: MediaQuery.of(context).size.width * (progress / 100.0),
      );
      final shouldFade = documentFinished ?? progress == 100;
      return AnimatedOpacity(
        curve: Curves.easeOut,
        opacity: shouldFade ? 0 : 1.0,
        duration: shouldFade ? _loadingFadeDuration : Duration.zero,
        child: bar,
      );
    });
  }

  Future<void> _onSystemBack(bool didPop) async {
    if (didPop || !mounted) return;
    await controller.handleNativeBack(
      fromSystem: true,
      isCurrent: () => mounted && ModalRoute.of(context)?.isCurrent == true,
      close: _onClose,
    );
  }

  void _onClose() {
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      context.popHybrid();
    }
  }
}

/// WebView 复用 show loading 的无底框 Logo 动画；仅暗黑 H5 的配色跟随网页背景。
class MSXWebViewLoadingIndicator extends StatelessWidget {
  const MSXWebViewLoadingIndicator({super.key, required this.isDarkOnlyPage});

  final bool isDarkOnlyPage;

  @override
  Widget build(BuildContext context) {
    // 局部覆盖仅影响加载动画，保持网页、原生导航栏与全局 loading 的主题独立。
    return Theme(
      data: Theme.of(context).copyWith(
        brightness: isDarkOnlyPage ? Brightness.dark : Theme.of(context).brightness,
      ),
      child: const MSXLogoLoadingIndicator(),
    );
  }
}

/// 计算 WebView 加载进度指示器颜色：白天模式为黑色，暗夜模式为白色。
/// 仅暗黑主题 H5 固定使用白色。
Color resolveWebViewProgressColor({
  required BuildContext context,
  required bool isDarkOnlyPage,
}) {
  return isDarkOnlyPage
      ? MSXColors.dark().blackWhite
      : context.cvColors().blackWhite;
}
