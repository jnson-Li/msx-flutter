import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 总览头部还占着屏幕时，行情页可用高度可能放不下板块 Tab（36）、子板块胶囊（36）
/// 和列表表头（约 36）。这里把 [child] 按不小于 [minHeight] 布局并裁掉超出部分，
/// 避免 Column 出现 RenderFlex overflow 黄条和控制台报错。
///
/// 无论高度够不够，始终保持同一层级（SizedBox → ClipRect → OverflowBox → child）。
/// 若在两种结构间切换，child 会被重建，新旧两份 SmartRefresher 同时绑定同一个
/// RefreshController，触发断言并卡住滚动。
class MSXQuotaShortBodyClip extends StatelessWidget {
  const MSXQuotaShortBodyClip({
    super.key,
    required this.child,
    this.minHeight = 160,
  });

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) {
          return child;
        }
        final height = math.max(minHeight, constraints.maxHeight);
        return SizedBox(
          height: constraints.maxHeight,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: height,
              maxHeight: height,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
