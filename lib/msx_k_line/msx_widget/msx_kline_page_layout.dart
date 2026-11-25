import 'package:flutter/material.dart';

/// 交易对标题按当前窗口减去左右安全区，再预留返回和右侧操作空间。
/// 在创建正文 SafeArea 前计算；无侧边 inset 的普通手机保留原宽度。
double msxKlineTitleWidth(BuildContext context, {double reservedWidth = 140}) {
  final mediaQuery = MediaQuery.of(context);
  return (mediaQuery.size.width - mediaQuery.padding.horizontal - reservedWidth)
      .clamp(0.0, double.infinity);
}

/// K 线详情正文、统计指标和底部操作共用侧边安全边界，图表使用收窄后的实际约束。
/// 顶部与底部间距保留各页面原有处理；背景、抽屉和全局浮层不在此处收窄。
class MSXKlinePageLayout extends StatelessWidget {
  const MSXKlinePageLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(top: false, bottom: false, child: child);
  }
}
