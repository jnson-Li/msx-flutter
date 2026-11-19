import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_statusbar_utils.dart';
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

class MSXInitRequest {
  String? title;
  String url;

  /// 是否向页面注入平台登录凭据（token Cookie 与 JS Bridge 的 token 方法）。
  /// 默认 true 保持原有行为；第三方页面必须传 false，避免平台 JWT 外泄。
  final bool injectPlatformCredential;

  MSXInitRequest(this.url, {this.title, this.injectPlatformCredential = true});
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
      injectPlatformCredential: widget.initRequest.injectPlatformCredential);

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
    final url = widget.initRequest.url;
    return Obx(() {
      final hideNavigation = controller.needHideNav.value;
      final hasError = controller.hasPageLoadError;
      final showLoading = !hasError && controller.showLoadingOverlay;
      final showNativeClose = controller.showNativeClose;
      return PopScope(
          canPop: showNativeClose || controller.canBack.value,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop || !mounted) return;
            if (controller.showNativeClose) {
              _onClose();
              return;
            }
            controller.webViewController.goBack();
            controller.needFullScreen.value = false;
            // goBack() 时将 hidNav 状态重置回入口 URL 的初始值，与 AppBar.onWillPop 保持一致。
            controller.resetHidNavOnGoBack();
            controller.safeArea.value = false;
          },
          child: Stack(
            children: [
              MSXWebView(initUri: url),
              if (showLoading)
                Positioned.fill(
                  child: AbsorbPointer(
                    child: ColoredBox(
                      color: _pageBackgroundColor(context),
                      child: Center(
                        child: MSXWebViewLoadingIndicator(
                          isDarkOnlyPage: controller.isDarkOnlyPage,
                        ),
                      ),
                    ),
                  ),
                ),
              if (!hideNavigation && !hasError) _buildLoadProgressUI(),
              if (hasError) MSXWebViewFail(showBackButton: !hideNavigation),
              if (hideNavigation)
                _buildLoadingControls(
                  showNativeClose: showNativeClose,
                  hasError: hasError || controller.hasUnattributedHttpError,
                ),
            ],
          ));
    });
  }

  Widget _buildLoadingControls({
    required bool showNativeClose,
    required bool hasError,
  }) {
    return Positioned.fill(
      key: const Key('msx-webview-loading-controls'),
      // 交给 H5 时立即移除原生箭头，保留导航栏高度以便进度条在原位淡出。
      child: SafeArea(
        bottom: false,
        left: false,
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: MSXUIConstants.px_44,
              child: showNativeClose
                  ? _buildNativeClose(hasError: hasError)
                  : null,
            ),
            if (!hasError)
              IgnorePointer(
                child: _buildLoadProgressUI(documentFinished: !showNativeClose),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNativeClose({required bool hasError}) {
    return SafeArea(
      top: false,
      bottom: false,
      right: false,
      // 44dp 点击区域的中心距内容左边 25dp，与 H5 返回箭头对齐。
      minimum: const EdgeInsets.only(left: 3),
      child: Material(
        type: hasError ? MaterialType.canvas : MaterialType.transparency,
        color: hasError ? _pageBackgroundColor(context) : null,
        child: MSXWebViewCloseButton(
          key: const Key('msx-webview-native-close'),
          useBackIcon: true,
          color: controller.isDarkOnlyPage ? MSXColors.dark().textFirst : null,
          onPressed: _onClose,
        ),
      ),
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
