import 'package:flutter/widgets.dart';

/// 竖向列表滚动到距底部 [threshold] 以内时回调 [onLoadMore]，用于触底自动加载下一页。
///
/// 只响应直接包裹的竖向列表（depth 为 0）的用户滚动，忽略表格横滑和外层 Tab 翻页。
/// 数据变化后内容仍不足以滚动到阈值以外时，由列表内容调用 [checkAfterLayout] 继续加载。
/// 重复触发由 [onLoadMore] 自行忽略，例如正在加载、没有更多或上次加载失败。
class MSXConsoleLoadMoreListener extends StatelessWidget {
  const MSXConsoleLoadMoreListener({
    super.key,
    required this.onLoadMore,
    required this.child,
    this.threshold = defaultThreshold,
  });

  /// 距离底部多少像素时开始加载，提前请求让用户滑到底时数据基本已就绪。
  static const defaultThreshold = 200.0;

  final VoidCallback onLoadMore;
  final double threshold;
  final Widget child;

  /// 在本帧布局完成后，用列表当前的真实滚动位置检查一次是否已接近底部。
  ///
  /// 首页数据不足一屏时列表无法滚动、也不会产生滚动事件，需要在数据更新后主动检查；
  /// [context] 位于列表内容中，没有外层 [MSXConsoleLoadMoreListener] 时不做任何事。
  static void checkAfterLayout(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) {
        return;
      }
      final listener =
          context.findAncestorWidgetOfExactType<MSXConsoleLoadMoreListener>();
      final position = Scrollable.maybeOf(context)?.position;
      if (listener == null ||
          position == null ||
          !position.hasContentDimensions) {
        return;
      }
      if (position.axis == Axis.vertical &&
          position.extentAfter <= listener.threshold) {
        listener.onLoadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (notification.depth == 0 &&
            metrics.axis == Axis.vertical &&
            metrics.extentAfter <= threshold) {
          onLoadMore();
        }
        return false;
      },
      child: child,
    );
  }
}
