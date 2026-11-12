import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点分页列表尾部：加载中显示菊花，加载失败可点击重试，没有更多时不展示文案（与全局上拉加载一致）
class MSXNewsPointListFooter extends StatelessWidget {
  final bool isLoadingMore;
  final bool loadMoreFailed;
  final VoidCallback onRetry;

  const MSXNewsPointListFooter({
    super.key,
    required this.isLoadingMore,
    required this.loadMoreFailed,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final Widget child;
    if (isLoadingMore) {
      child = SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: colors.main),
      );
    } else if (loadMoreFailed) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRetry,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Text(
            context.l10n().news_point_load_failed,
            style: TextStyle(color: colors.textThird, fontSize: 13),
          ),
        ),
      );
    } else {
      child = const SizedBox.shrink();
    }
    return SizedBox(
      height: 56 + MediaQuery.paddingOf(context).bottom,
      child: Align(alignment: Alignment.topCenter, child: child),
    );
  }
}

/// 滚动到距底部 [threshold] 以内时触发加载更多
bool msxNewsPointShouldLoadMore(ScrollNotification notification,
    {double threshold = 300}) {
  final metrics = notification.metrics;
  return metrics.axis == Axis.vertical &&
      metrics.maxScrollExtent > 0 &&
      metrics.pixels >= metrics.maxScrollExtent - threshold;
}
