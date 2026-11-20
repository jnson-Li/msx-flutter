import 'package:flutter/material.dart';

/// 首页榜单当前可见的二级 Tab 控制器登记处。
///
/// 五个榜单（自选、热门、新币、涨幅、跌幅）各自在内部创建二级 [TabController]，
/// 外层的一级 Tab 拿不到。榜单创建时登记、销毁时注销，外层左右滑动时据此
/// 「先切二级 Tab，二级到头再切一级 Tab」。
class MSXRankingSubTabRegistry {
  TabController? _current;

  /// 当前可见榜单的二级控制器；没有榜单挂载时为空。
  TabController? get current => _current;

  /// 榜单创建后登记自己的二级控制器。
  void attach(TabController controller) {
    _current = controller;
  }

  /// 榜单销毁时注销。切换一级 Tab 时新榜单先登记、旧榜单后销毁，
  /// 只有登记的还是自己时才清空，避免把新榜单的登记抹掉。
  void detach(TabController controller) {
    if (identical(_current, controller)) {
      _current = null;
    }
  }
}

/// 把 [MSXRankingSubTabRegistry] 提供给榜单内容。
class MSXRankingSubTabScope extends InheritedWidget {
  const MSXRankingSubTabScope({
    super.key,
    required this.registry,
    required super.child,
  });

  final MSXRankingSubTabRegistry registry;

  /// 没有外层提供登记处时返回空，榜单单独使用（如测试）不受影响。
  /// 只读取不订阅：登记处不触发重建，可以在 initState 里调用。
  static MSXRankingSubTabRegistry? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<MSXRankingSubTabScope>()
        ?.registry;
  }

  @override
  bool updateShouldNotify(MSXRankingSubTabScope oldWidget) =>
      registry != oldWidget.registry;
}

/// 给「内容按索引直接切换、没有 TabBarView」的区域补上左右滑动切 Tab。
///
/// 首页榜单一级 Tab 的内容高度要跟着列表走，不能放进需要固定高度的 TabBarView，
/// 因此用横向拖动手势驱动 [TabController]：向左滑到下一个 Tab，向右滑回上一个，
/// 到头不再处理。只响应横向拖动，竖向滚动仍交给外层页面。
///
/// 传入 [innerController] 时按两级处理，与行情页加密货币一致：
/// 先切二级 Tab，二级已经到头（向左滑时是最后一个、向右滑时是第一个）才切一级 Tab。
class MSXHorizontalTabSwipe extends StatefulWidget {
  const MSXHorizontalTabSwipe({
    super.key,
    required this.controller,
    required this.child,
    this.innerController,
    this.minDistance = 48,
    this.minVelocity = 300,
  });

  /// 外层（一级）Tab 控制器。
  final TabController controller;
  final Widget child;

  /// 取当前可见的二级 Tab 控制器。每次滑动时调用，因为一级切换后二级控制器会换。
  final TabController? Function()? innerController;

  /// 松手时累计横向位移达到该值就切换。
  final double minDistance;

  /// 松手时横向速度达到该值就切换，用来识别短距离快速轻扫。
  final double minVelocity;

  @override
  State<MSXHorizontalTabSwipe> createState() => _MSXHorizontalTabSwipeState();
}

class _MSXHorizontalTabSwipeState extends State<MSXHorizontalTabSwipe> {
  /// 本次拖动的累计横向位移，向左为负。
  double _dragDx = 0;

  void _onDragEnd(DragEndDetails details) {
    final dx = _dragDx;
    final velocity = details.primaryVelocity ?? 0;
    _dragDx = 0;

    // 位移够长，或者速度够快才算一次翻页；两者方向冲突时以速度为准。
    final byVelocity = velocity.abs() >= widget.minVelocity;
    final byDistance = dx.abs() >= widget.minDistance;
    if (!byVelocity && !byDistance) {
      return;
    }
    final movedLeft = byVelocity ? velocity < 0 : dx < 0;
    // 从右向左滑看下一个；右到左书写方向下相反。
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final step = (movedLeft != rtl) ? 1 : -1;

    // 先让二级 Tab 消费这次滑动：还没到头就只切二级。
    final inner = widget.innerController?.call();
    if (inner != null && _move(inner, step)) {
      return;
    }
    _move(widget.controller, step);
  }

  /// 把 [controller] 往 [step] 方向移动一格，返回这次滑动是否已被它消费。
  /// 到头返回 false，交给上一级处理；上一次切换动画还没结束时返回 true，
  /// 把这次滑动吞掉，避免连滑时一次跨过两格，也避免二级动画中途误切一级。
  bool _move(TabController controller, int step) {
    final target = controller.index + step;
    if (target < 0 || target >= controller.length) {
      return false;
    }
    if (controller.indexIsChanging) {
      // 上一次切换还没结束，吞掉这次滑动，避免连滑时一次跨过两格。
      return true;
    }
    controller.animateTo(target);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // 空白处（行间距、内边距）也要能滑动；子项的点击仍由子项自己先响应。
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _dragDx = 0,
      onHorizontalDragUpdate: (details) => _dragDx += details.delta.dx,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () => _dragDx = 0,
      child: widget.child,
    );
  }
}
