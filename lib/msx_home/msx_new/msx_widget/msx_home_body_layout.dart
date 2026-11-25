import 'package:flutter/material.dart';

/// 首页滚动正文统一避让左右系统区域，子组件不再重复添加侧边安全区。
/// 外层负责铺满背景；顶部导航、底部 TabBar 和资源位不受正文约束影响。
class MSXHomeBodyLayout extends StatelessWidget {
  const MSXHomeBodyLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(top: false, bottom: false, child: child);
  }
}
