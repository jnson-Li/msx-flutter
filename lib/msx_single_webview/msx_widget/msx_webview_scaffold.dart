import 'package:flutter/material.dart';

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
  });

  final Widget child;
  final bool hideNavigationBar;
  final bool fullScreen;
  final bool horizontalSafeArea;
  final bool resizeToAvoidBottomInset;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;

    // 原生导航栏隐藏时必须移除 appBar，Scaffold 才会把顶部安全区传给正文。
    // iOS 刘海/灵动岛与 Android 状态栏/挖孔均使用系统 inset，非全屏网页自动避让；
    // 有原生导航栏时由 AppBar 留白，全屏网页仍可延伸到顶部。
    // Android 沿用底部系统导航区避让规则，键盘弹出时不再额外保留导航区间距。
    return Scaffold(
      appBar: hideNavigationBar ? null : appBar,
      backgroundColor: backgroundColor,
      body: SafeArea(
        top: hideNavigationBar && !fullScreen,
        bottom: isAndroid &&
            mediaQuery.viewInsets.bottom == 0 &&
            mediaQuery.padding.bottom > 0,
        left: horizontalSafeArea,
        right: horizontalSafeArea,
        child: child,
      ),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
