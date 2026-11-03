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

  Widget _buildScroll() {
    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () => widget.pinnedHeaderHeight,
      physics: MSXQuotaHotRankScrollPhysics(gate: _gate),
      headerSliverBuilder: widget.headerSliverBuilder,
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _gate.onScroll(notification);
          return false;
        },
        child: widget.body,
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
