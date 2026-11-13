import 'package:flutter/material.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 麦点统一下拉刷新
///
/// 与 App 首页保持一致，使用 pull_to_refresh 的 [SmartRefresher]；
/// header 样式由 App 根部的 `MSXAppRefreshWidget` 统一配置，页面不再自定义转圈与配色。
/// 上拉分页仍由页面自身的滚动监听处理，这里只负责下拉刷新。
class MSXNewsPointRefresh extends StatefulWidget {
  /// 下拉刷新回调，Future 结束后收起刷新头
  final Future<void> Function() onRefresh;

  /// 需要包住的可滚动内容。
  ///
  /// 必须是 [ScrollView] 的子类（ListView、CustomScrollView 等），且使用
  /// [AlwaysScrollableScrollPhysics] 才能下拉。
  ///
  /// [SmartRefresher] 只有在 child 本身是 ScrollView 时才会取出它的 sliver 并注入刷新头；
  /// 其它类型的 child 会被包进 `SliverRefreshBody`，列表会变成「视口正好一屏、自己再滚一次」
  /// 的嵌套滚动视图：手势被内层吃掉，下拉刷新永远不触发，触底通知也不再从外层冒泡。
  /// 需要监听滚动（触底加载更多）时用 [onScrollNotification]，不要再往 child 外面套
  /// `NotificationListener`。
  final Widget child;

  /// 页面管理的滚动控制器（如首页需要切换分类后回到顶部）
  final ScrollController? scrollController;

  /// 滚动通知回调，用于触底加载更多。
  ///
  /// 监听器挂在 [SmartRefresher] 外层，通知从它内部的滚动视图冒泡上来；
  /// 若挂在 child 外层，child 就不再是 ScrollView，会退化成嵌套滚动。
  final bool Function(ScrollNotification notification)? onScrollNotification;

  const MSXNewsPointRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.scrollController,
    this.onScrollNotification,
  }) : assert(
            child is ScrollView,
            'MSXNewsPointRefresh 的 child 必须是 ScrollView（ListView / CustomScrollView 等），'
            '否则 SmartRefresher 会把它包进 SliverToBoxAdapter，下拉刷新与滚动通知都会失效');

  @override
  State<MSXNewsPointRefresh> createState() => _MSXNewsPointRefreshState();
}

class _MSXNewsPointRefreshState extends State<MSXNewsPointRefresh> {
  final RefreshController _controller =
      RefreshController(initialRefresh: false);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 刷新失败由页面内部降级（保留旧数据并展示错误态），这里兜底记录并统一标记完成，
  /// 避免异常路径下刷新头一直停在转圈状态、页面再也拉不动（与 App 首页处理一致）
  Future<void> _handleRefresh() async {
    try {
      await widget.onRefresh();
    } catch (error) {
      debugPrint('MSXNewsPointRefresh onRefresh failed: ${error.runtimeType}');
    } finally {
      if (mounted) _controller.refreshCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget refresher = SmartRefresher(
      controller: _controller,
      scrollController: widget.scrollController,
      enablePullDown: true,
      enablePullUp: false,
      onRefresh: _handleRefresh,
      child: widget.child,
    );

    final onScrollNotification = widget.onScrollNotification;
    if (onScrollNotification == null) return refresher;

    // 监听器必须在 SmartRefresher 外层：它内部的滚动视图产生的通知会沿元素树向上冒泡到这里
    return NotificationListener<ScrollNotification>(
      onNotification: onScrollNotification,
      child: refresher,
    );
  }
}
