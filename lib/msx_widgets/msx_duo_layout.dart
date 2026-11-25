import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 以应用窗口的逻辑尺寸决定布局，系统分屏也使用相同规则。
class MSXDuoLayout {
  static const mediumWidth = 600.0;
  static const expandedWidth = 840.0;

  static bool twoPane(BuildContext context, BoxConstraints constraints) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    // 键盘只缩小可滚动区域，不应让已展开的双栏在输入过程中反复折叠。
    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight + MediaQuery.viewInsetsOf(context).bottom
        : MediaQuery.sizeOf(context).height;
    return constraints.maxWidth >= expandedWidth * scale && height >= 480;
  }
}

/// 为旧组件提供所在面板的实际宽度，避免内部按整个内屏宽度计算表格或图表。
class MSXDuoPane extends StatelessWidget {
  const MSXDuoPane({super.key, required this.child, this.overrideWidth = true});

  final Widget child;
  final bool overrideWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => MediaQuery(
          data: overrideWidth
              ? MediaQuery.of(context).copyWith(
                  size: Size(
                      // 横向滚动等无界父布局不能把无限宽传播给旧组件。
                      constraints.hasBoundedWidth
                          ? constraints.maxWidth
                          : MediaQuery.sizeOf(context).width,
                      MediaQuery.sizeOf(context).height),
                )
              : MediaQuery.of(context),
          child: child,
        ),
      );
}

typedef MSXDuoCompactBuilder = Widget Function(
    BuildContext context, Widget primary, Widget secondary);

/// 宽屏左右展示，窄屏由业务原有滚动结构承载；两个区域各自只有一个 State。
/// GlobalKey 仅用于同一帧的重排，折叠、旋转及键盘变化不会重新创建表单或记录页。
class MSXDuoSplitView extends StatefulWidget {
  const MSXDuoSplitView({
    super.key,
    required this.primary,
    required this.secondary,
    required this.compactBuilder,
    this.primaryWidth = 340,
    this.active = true,
  });

  final Widget primary;
  final Widget secondary;
  final MSXDuoCompactBuilder compactBuilder;
  final double primaryWidth;
  final bool active;

  @override
  State<MSXDuoSplitView> createState() => _MSXDuoSplitViewState();
}

class _MSXDuoSplitViewState extends State<MSXDuoSplitView> {
  final _primaryKey = GlobalKey();
  final _secondaryKey = GlobalKey();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final primary = KeyedSubtree(
            key: _primaryKey,
            child: MSXDuoPane(child: widget.primary),
          );
          final secondary = KeyedSubtree(
            key: _secondaryKey,
            child: MSXDuoPane(child: widget.secondary),
          );
          if (!widget.active || !MSXDuoLayout.twoPane(context, constraints)) {
            return widget.compactBuilder(context, primary, secondary);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width:
                    math.min(widget.primaryWidth, constraints.maxWidth * .42),
                child: primary,
              ),
              const VerticalDivider(width: 1),
              Expanded(child: secondary),
            ],
          );
        },
      );
}

/// 记录页始终由同一个 NestedScrollView 承载，避免展开/折叠时将普通
/// ScrollPosition 接到 NestedScrollView 的内部控制器上。
class MSXDuoNestedScrollView extends StatefulWidget {
  const MSXDuoNestedScrollView(
      {super.key, required this.summary, required this.body});
  final Widget summary;
  final Widget body;
  @override
  State<MSXDuoNestedScrollView> createState() => _MSXDuoNestedScrollViewState();
}

class _MSXDuoNestedScrollViewState extends State<MSXDuoNestedScrollView> {
  final _summaryKey = GlobalKey();
  final _scrollKey = GlobalKey();
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final wide = MSXDuoLayout.twoPane(context, constraints);
        final summary = KeyedSubtree(
            key: _summaryKey, child: MSXDuoPane(child: widget.summary));
        final scroll = NestedScrollView(
          key: _scrollKey,
          headerSliverBuilder: (context, innerBoxIsScrolled) =>
              wide ? [] : [SliverToBoxAdapter(child: summary)],
          body: MSXDuoPane(child: widget.body),
        );
        if (!wide) return scroll;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 340, child: summary),
          const VerticalDivider(width: 1),
          Expanded(child: scroll),
        ]);
      });
}
