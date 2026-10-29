import 'package:flutter/widgets.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';
import 'package:msx/msx_widgets/msx_quote_list_state.dart';

/// 断网空态不提供「查看更多」。加载中和确实没数据时仍保留。
bool msxHomeRankHidesViewMore({
  required MSXQuotaProductTab? tab,
  required List<MSXHomeListWidgetModel>? spot,
  required List<MSXHomeListWidgetModel>? futures,
  required List<MSXHomeListWidgetModel>? rwaSpot,
  required List<MSXHomeListWidgetModel>? rwaFutures,
  required bool spotFailed,
  required bool futuresFailed,
  required bool rwaSpotFailed,
  required bool rwaFuturesFailed,
}) {
  if (tab == null) {
    return false;
  }
  final List<MSXHomeListWidgetModel>? items;
  final bool failed;
  switch (tab) {
    case MSXQuotaProductTab.spot:
      items = spot;
      failed = spotFailed;
      break;
    case MSXQuotaProductTab.futures:
      items = futures;
      failed = futuresFailed;
      break;
    case MSXQuotaProductTab.rwaSpot:
      items = rwaSpot;
      failed = rwaSpotFailed;
      break;
    case MSXQuotaProductTab.rwaFutures:
      items = rwaFutures;
      failed = rwaFuturesFailed;
      break;
  }
  return msxQuoteListBody(
        loading: items == null,
        failed: failed,
        hasItems: items != null && items.isNotEmpty,
      ) ==
      MSXQuoteListBody.network;
}

/// 首页榜单还不能画行时的区域。加载中保持骨架，失败或空列表改成表头加空态。
class MSXHomeRankStatus extends StatelessWidget {
  const MSXHomeRankStatus({
    super.key,
    required this.body,
    required this.onRetry,
    this.showTitle = false,
  });

  final MSXQuoteListBody body;
  final VoidCallback onRetry;

  /// 自选的表头在列表内部。热门、涨跌和新币的表头在外面，这里不再重复。
  final bool showTitle;

  /// 有行时返回 null，调用方继续画列表。
  static Widget? ifBlocked({
    required List<MSXHomeListWidgetModel>? items,
    required bool failed,
    required VoidCallback onRetry,
    bool showTitle = false,
  }) {
    final body = msxQuoteListBody(
      loading: items == null,
      failed: failed,
      hasItems: items != null && items.isNotEmpty,
    );
    if (body == MSXQuoteListBody.content) {
      return null;
    }
    return MSXHomeRankStatus(
      body: body,
      onRetry: onRetry,
      showTitle: showTitle,
    );
  }

  /// 自选名单不是可空列表。还没收到结果时 [settled] 为 false，继续骨架。
  static Widget? favoriteBlocked({
    required bool settled,
    required bool failed,
    required bool hasItems,
    required VoidCallback onRetry,
    bool showTitle = true,
  }) {
    final body = msxQuoteListBody(
      loading: !settled,
      failed: failed,
      hasItems: hasItems,
    );
    if (body == MSXQuoteListBody.content) {
      return null;
    }
    return MSXHomeRankStatus(
      body: body,
      onRetry: onRetry,
      showTitle: showTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (body == MSXQuoteListBody.loading || body == MSXQuoteListBody.content) {
      return MSXRankingListShimmer();
    }
    // 空态按 6 行留高，表头贴在上面，避免「查看更多」贴到筛选栏。
    return SizedBox(
      height: msxRankingRowHeight * msxRankingMinVisibleRows,
      child: Column(
        children: [
          if (showTitle) MSXRankingListTitleView(),
          MSXQuoteListPlaceholder(
            failed: body == MSXQuoteListBody.network,
            top: 40,
            onRetry: onRetry,
          ),
        ],
      ),
    );
  }
}
