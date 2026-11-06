import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/widgets.dart';

/// 热门榜单外层滚动是否把下拉让给列表刷新。
class MSXQuotaHotRankRefreshGate {
  bool preferListRefresh = false;

  /// 手指还按在列表上。松手后的惯性滚动不算。
  bool userDragging = false;

  /// 手指按下的全局位置。
  /// 在总览、吸顶 Tab、子板块胶囊、列表表头上拖动时，NestedScrollView 也会把手势转给内部列表
  /// 并发出滚动通知，不能靠通知判断手势来源，只能看手指一开始按在哪。
  Offset? pointerPosition;

  /// 手指是否按在真正的列表（滚动区域）内。只有这时下拉才让给刷新。
  bool pointerInBody = false;

  /// 本次拖动经过了「总览未收起」阶段。此后内层列表不再跟随同一次拖动继续上滚，
  /// 手指需要松开后再拖才会滚动列表，避免刚吸顶就把列表头和前几项滚出屏幕。
  bool holdInnerAtPin = false;

  /// 本次手势开始于「总览未收起」且向上滑，松手后的惯性也只滚到吸顶为止。
  /// 只在下一次手指按下时清除（松手时 [reset] 不清，因为惯性发生在松手之后）。
  bool stopFlingAtPin = false;

  /// 惯性阶段内层列表的锁定位置（惯性中第一次内层滚动前的位置）。
  double? flingLockPixels;

  /// 吸顶瞬间内层列表的位置，拖动中超出它的部分会被拉回。
  double? innerLockPixels;

  /// 手势开始时记下手指是否按在列表上。
  /// 不看列表此刻是否正好在顶部：列表常常停在偏移几像素处（刚滑动完、惯性刚停），
  /// 此时往下拉会先把列表滚回顶部，剩余的下拉量才会越界，仍应交给刷新而不是展开总览。
  /// 外层是否已吸顶由 physics 判断，不在这里处理。
  void onScrollStart(ScrollMetrics metrics) {
    preferListRefresh = pointerInBody;
  }

  /// 手指抬起或手势取消后清掉状态，避免漏掉 ScrollEnd 时残留，误拦后续下拉。
  void reset() {
    preferListRefresh = false;
    userDragging = false;
    pointerInBody = false;
    pointerPosition = null;
    holdInnerAtPin = false;
    innerLockPixels = null;
  }

  /// 按下位置是否落在发出通知的滚动区域（列表）内。
  bool _pointerInside(BuildContext? context) {
    final position = pointerPosition;
    final box = context?.findRenderObject();
    if (position == null ||
        box is! RenderBox ||
        !box.attached ||
        !box.hasSize) {
      return false;
    }
    return (box.localToGlobal(Offset.zero) & box.size).contains(position);
  }

  void onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return;
    }
    if (notification is ScrollStartNotification) {
      userDragging = notification.dragDetails != null;
      pointerInBody = _pointerInside(notification.context);
      onScrollStart(notification.metrics);
      return;
    }
    if (notification is ScrollUpdateNotification) {
      userDragging = notification.dragDetails != null;
      return;
    }
    if (notification is ScrollEndNotification) {
      userDragging = false;
    }
  }
}

/// 手指还按着、并且列表停在顶部时，才把下拉让给列表刷新。
bool msxQuotaHotRankBlocksOuterPull({
  required bool preferListRefresh,
  required bool userDragging,
}) {
  return preferListRefresh && userDragging;
}

/// 内层列表在拖动中出现的极小负位移（浮点残差，不是真实下拉）需要归零。
/// 真实下拉位移远大于 [tolerance]，不受影响。
bool msxQuotaHotRankShouldSnapInnerPixels({
  required double pixels,
  required bool userDragging,
  double tolerance = 1,
}) {
  return userDragging && pixels < 0 && pixels > -tolerance;
}

/// 内层列表在「吸顶锁定」期间被拖动超过锁定位置时，需要拉回的目标位置；无需处理返回 null。
/// 向下拖（回到锁定位置以内）不受影响。
double? msxQuotaHotRankInnerHoldTarget({
  required bool hold,
  required double pixels,
  required double lockPixels,
  double tolerance = 0.01,
}) {
  if (!hold || pixels <= lockPixels + tolerance) {
    return null;
  }
  return lockPixels;
}

/// 总览还露在列表上面时，普通嵌套滚动会把下拉用来展开总览，SmartRefresher 收不到越界。
/// 只拦手指下拉。松手后的惯性滚动要能落到合法位置，否则外层弹道会断言失败。
class MSXQuotaHotRankScrollPhysics extends ScrollPhysics {
  const MSXQuotaHotRankScrollPhysics({required this.gate, super.parent});

  final MSXQuotaHotRankRefreshGate gate;

  @override
  MSXQuotaHotRankScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return MSXQuotaHotRankScrollPhysics(
      gate: gate,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    // 手指按着、外层上滑且还没吸顶：标记这次拖动，之后内层不再跟着滚（见 holdInnerAtPin）。
    // 外层的滚动通知不经过 body 的监听，userDragging 此时还是 false，只能看手指是否按着。
    if (gate.pointerPosition != null &&
        value > position.pixels &&
        position.pixels < position.maxScrollExtent - 0.5) {
      gate.holdInnerAtPin = true;
      gate.stopFlingAtPin = true;
    }
    if (msxQuotaHotRankBlocksOuterPull(
          preferListRefresh: gate.preferListRefresh,
          userDragging: gate.userDragging,
        ) &&
        // 只有总览已收起、二级 Tab 吸顶后，下拉才让给列表刷新；
        // 吸顶前（总览仍露出）一律正常滚动，显示上面的内容。
        position.pixels >= position.maxScrollExtent - 0.5 &&
        value < position.pixels) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}

/// 美股热门榜单。总览可以跟着列表收起；列表在顶部时下拉走刷新，不再先把总览拉回来。
class MSXQuotaHotRankScroll extends StatefulWidget {
  const MSXQuotaHotRankScroll({
    super.key,
    required this.headerSliverBuilder,
    required this.body,
    this.pinnedHeaderHeight = 0,
  });

  /// header 里吸顶（pinned）部分的总高度。ExtendedNestedScrollView 靠它计算内部列表的可滚动范围。
  final double pinnedHeaderHeight;

  final NestedScrollViewHeaderSliversBuilder headerSliverBuilder;
  final Widget body;

  @override
  State<MSXQuotaHotRankScroll> createState() => _MSXQuotaHotRankScrollState();
}

class _MSXQuotaHotRankScrollState extends State<MSXQuotaHotRankScroll> {
  final MSXQuotaHotRankRefreshGate _gate = MSXQuotaHotRankRefreshGate();

  /// 手指按下时记录位置，用来区分「列表下拉刷新」和「拖动总览/吸顶 Tab/表头」。
  void _onPointerDown(PointerDownEvent event) {
    _gate.reset();
    _gate.stopFlingAtPin = false;
    _gate.flingLockPixels = null;
    _gate.pointerPosition = event.position;
  }

  @override
  Widget build(BuildContext context) {
    // 监听整块区域的指针抬起，兜底重置下拉让渡状态。
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: (_) => _gate.reset(),
      onPointerCancel: (_) => _gate.reset(),
      child: _buildScroll(),
    );
  }

  /// 手指拖动时内层列表可能留下 -0.0001 级别的浮点残差，
  /// 松手时嵌套滚动会把它当成「内层已被下拉越界」，惯性起点算错，
  /// 内层瞬间被推到负值并弹出下拉刷新头、带动外层抖动。这里在拖动中把残差归零。
  void _snapTinyInnerOverscroll(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification ||
        notification.depth == 0 ||
        notification.context == null ||
        !msxQuotaHotRankShouldSnapInnerPixels(
          pixels: notification.metrics.pixels,
          userDragging: notification.dragDetails != null,
        )) {
      return;
    }
    Scrollable.of(notification.context!).position.correctPixels(0);
  }

  /// 外层刚吸顶时，同一次拖动不再把剩余位移交给内层列表：把内层拉回吸顶瞬间的位置。
  /// 不能用 depth 判断：它取决于 body 里嵌套了几层滚动组件（如横向的 TabBarView），这里只认竖向滚动。
  void _holdInnerAtPin(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification ||
        notification.metrics.axis != Axis.vertical ||
        notification.context == null) {
      return;
    }
    final dragging = notification.dragDetails != null;
    // 拖动阶段看 holdInnerAtPin；松手后的惯性阶段看 stopFlingAtPin（手势开始时总览未收起）。
    if (dragging ? !_gate.holdInnerAtPin : !_gate.stopFlingAtPin) {
      return;
    }
    final before =
        notification.metrics.pixels - (notification.scrollDelta ?? 0);
    final double lock;
    if (dragging) {
      lock = _gate.innerLockPixels ??= before;
    } else {
      lock = _gate.flingLockPixels ??= before;
    }
    final target = msxQuotaHotRankInnerHoldTarget(
      hold: true,
      pixels: notification.metrics.pixels,
      lockPixels: lock,
    );
    if (target == null) {
      return;
    }
    final position = Scrollable.of(notification.context!).position;
    position.correctPixels(target);
    if (!dragging && position is ScrollActivityDelegate) {
      // 惯性要在吸顶位置直接停住，否则每帧都会再把列表往上推一次。
      (position as ScrollActivityDelegate).goIdle();
    }
  }

  Widget _buildScroll() {
    // 总览没滚完时，嵌套滚动会让下方列表区域的高度随外层滚动逐帧变化，
    // 板块多时所有常驻列表每帧都要重新布局并重建可见行而掉帧。
    // 这里按「整体高度 - 吸顶高度」给 body 固定高度（即吸顶后的可视高度），
    // 超出当前可视区域的部分由外层视口裁掉，外层滚动期间 body 不再重新布局。
    return LayoutBuilder(
      builder: (context, constraints) {
        final bodyHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight - widget.pinnedHeaderHeight
            : 0.0;
        return _buildNested(bodyHeight > 0 ? bodyHeight : null);
      },
    );
  }

  Widget _buildNested(double? bodyHeight) {
    Widget body = widget.body;
    if (bodyHeight != null) {
      body = ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: bodyHeight,
          maxHeight: bodyHeight,
          child: body,
        ),
      );
    }
    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () => widget.pinnedHeaderHeight,
      physics: MSXQuotaHotRankScrollPhysics(gate: _gate),
      headerSliverBuilder: widget.headerSliverBuilder,
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _gate.onScroll(notification);
          _snapTinyInnerOverscroll(notification);
          _holdInnerAtPin(notification);
          return false;
        },
        child: body,
      ),
    );
  }
}

/// 热门榜单二级 Tab 吸顶用的固定高度 delegate。
/// 总览滚出屏幕后，这一行固定在顶部；背景不透明，避免列表内容从下面透出。
class MSXQuotaPinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const MSXQuotaPinnedHeaderDelegate({
    required this.height,
    required this.color,
    required this.child,
  });

  final double height;
  final Color color;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(color: color, child: child);
  }

  // Tab 文案、主题色随语言和主题变化，这里总是重建，TabBar 自己监听 controller。
  @override
  bool shouldRebuild(covariant MSXQuotaPinnedHeaderDelegate oldDelegate) =>
      true;
}
