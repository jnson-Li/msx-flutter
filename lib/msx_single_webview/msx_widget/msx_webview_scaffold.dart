import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

/// 容器和真实导航组件使用同一规则，避免容器预留导航高度而组件仍自行隐藏。
bool shouldShowExpandedPreIpoNavigation(String? url, {required bool fullScreen}) {
  final isPreIpoPage = Uri.tryParse(url ?? '')?.pathSegments.any(
        (segment) => const ['preipo', 'pre-ipo'].contains(segment.toLowerCase()),
      ) ?? false;
  return isPreIpoPage && MSXNavigationSafeArea.isExpandedWindow && !fullScreen;
}

/// WebView 的系统边界布局，独立于原生 WebView 插件以便验证双端布局。
class MSXWebViewScaffold extends StatelessWidget {
  const MSXWebViewScaffold({
    super.key,
    required this.child,
    required this.hideNavigationBar,
    required this.fullScreen,
    required this.horizontalSafeArea,
    required this.resizeToAvoidBottomInset,
    this.appBar,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.systemOverlayStyle,
    this.pageUrl,
  });

  final Widget child;
  final bool hideNavigationBar;
  final bool fullScreen;
  final bool horizontalSafeArea;
  final bool resizeToAvoidBottomInset;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  /// 当前网页地址，仅用于 Pre-IPO 宽屏页面缺少自绘导航时提供原生返回入口。
  final String? pageUrl;

  /// 页面级状态栏样式（Android 生效）。调用方需在页面生命周期内固定是否传值，
  /// 避免外层结构变化导致 WebView 重新挂载；原生导航栏显示时其 AppBar 样式优先。
  final SystemUiOverlayStyle? systemOverlayStyle;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    // Pre-IPO 的宽屏 H5 不展示手机头部。仅展开且非显式全屏时补原生导航，
    // 不修改控制器的 hidNav 状态；折叠后继续按网页原声明展示，其他 H5 不受影响。
    final hideNavigationBar = this.hideNavigationBar &&
        !shouldShowExpandedPreIpoNavigation(pageUrl, fullScreen: fullScreen);
    final protectPageHeader = hideNavigationBar && !fullScreen;
    final extra = MSXNavigationSafeArea.cornerInsets;

    // 原生导航栏隐藏时必须移除 appBar，Scaffold 才会把顶部安全区传给正文。
    // iOS 刘海/灵动岛与 Android 状态栏/挖孔均使用系统 inset，非全屏网页自动避让；
    // 有原生导航栏时由 AppBar 留白，全屏网页仍可延伸到顶部。
    // Android 沿用底部系统导航区避让规则，键盘弹出时不再额外保留导航区间距。
    final scaffold = Scaffold(
      appBar: hideNavigationBar ? null : appBar,
      backgroundColor: backgroundColor,
      body: SafeArea(
        top: hideNavigationBar && !fullScreen,
        bottom: isAndroid &&
            mediaQuery.viewInsets.bottom == 0 &&
            mediaQuery.padding.bottom > 0,
        left: horizontalSafeArea,
        right: horizontalSafeArea,
        // hidNav=true 的名人持仓等页面由 H5 自绘返回按钮。系统 inset 不包含
        // Duo 圆角，展开窗口非全屏时再留出与公共导航一致的 16/24；网页关闭横向
        // 安全区时保留其横向铺满规则。Padding 始终存在，切换导航不重挂 WebView。
        child: Padding(
          padding: EdgeInsets.only(
            top: protectPageHeader ? extra.top : 0,
            left: protectPageHeader && horizontalSafeArea ? extra.left : 0,
            right: protectPageHeader && horizontalSafeArea ? extra.right : 0,
          ),
          child: child,
        ),
      ),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
    );
    final overlayStyle = systemOverlayStyle;
    if (overlayStyle == null) return scaffold;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: scaffold,
    );
  }
}
