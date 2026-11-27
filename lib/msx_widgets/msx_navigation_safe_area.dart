import 'package:flutter/material.dart';

/// 公共导航与全屏图表共用的操作区。系统上报的刘海/侧边区域由 SafeArea
/// 消费；仅展开窗口增加圆角间距，普通单屏保留原布局，不按机型猜测刘海尺寸。
class MSXNavigationSafeArea extends StatelessWidget {
  const MSXNavigationSafeArea({
    super.key,
    required this.child,
    this.includeTop = true,
    this.compactPadding = EdgeInsets.zero,
  });

  static const double toolbarHeight = 44;
  static double get backIconHorizontalPadding => isExpandedWindow ? 10 : 16;
  // 导航高度的 PreferredSize 没有 BuildContext，按真实应用窗口判断；
  // 键盘不会改变物理窗口尺寸，避免输入时导航间距反复跳变。
  static bool get isExpandedWindow {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return false;
    final size = MediaQueryData.fromView(views.first).size;
    return size.width >= 840 && size.height >= 480;
  }

  static EdgeInsets get cornerInsets => isExpandedWindow
      ? const EdgeInsets.only(top: 16, left: 24, right: 24)
      : EdgeInsets.zero;
  static double get toolbarExtent => toolbarHeight + cornerInsets.top;
  final Widget child;
  final bool includeTop;
  final EdgeInsets compactPadding;

  @override
  Widget build(BuildContext context) {
    // 订阅窗口变化以同步展开/折叠；普通单屏恢复原有间距，系统 inset 始终避让。
    MediaQuery.sizeOf(context);
    return SafeArea(
      top: includeTop,
      bottom: false,
      child: Padding(
        padding: isExpandedWindow ? cornerInsets : compactPadding,
        child: child,
      ),
    );
  }
}
