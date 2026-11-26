import 'package:flutter/material.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_item_widget.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

// ──────────────────────────────────────────────
// 【RN 卡券中心】卡券列表组件（对应 RN 项目 src/views/card-center 的 CardCouponList）
// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
// ──────────────────────────────────────────────

/// 卡券列表：支持下拉刷新、上拉加载更多、空态和骨架屏。
///
/// 使用 [SmartRefresher] 处理刷新/加载更多手势，
/// 骨架屏在 [loading] 为 true 时展示，空态在数据为空时展示。
class MSXCouponListWidget extends StatelessWidget {
  /// 数据列表
  final List<MSXCouponModel> data;

  /// 是否初始加载中（展示骨架屏）
  final bool loading;

  /// SmartRefresher 控制器
  final RefreshController refreshController;

  /// 刷新回调
  final VoidCallback? onRefresh;

  /// 加载更多回调
  final VoidCallback? onLoading;

  /// 操作按钮回调（激活 / 去使用）
  final ValueChanged<MSXCouponModel>? onPressAction;

  /// 信息按钮回调（打开详情 Sheet）
  final ValueChanged<MSXCouponModel>? onPressInfo;

  const MSXCouponListWidget({
    super.key,
    required this.data,
    required this.refreshController,
    this.loading = false,
    this.onRefresh,
    this.onLoading,
    this.onPressAction,
    this.onPressInfo,
  });

  @override
  Widget build(BuildContext context) {
    // 骨架屏：初始加载时展示 5 个占位
    if (loading) {
      return ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: 5,
        itemBuilder: (_, __) => const MSXCouponItemSkeleton(),
      );
    }

    // 空态
    if (data.isEmpty) {
      return MSXEmptyDataWidget(prompt: context.l10n().no_data);
    }

    // 正常列表
    return SmartRefresher(
      controller: refreshController,
      enablePullDown: true,
      enablePullUp: onLoading != null,
      onRefresh: onRefresh,
      onLoading: onLoading,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: data.length,
        itemBuilder: (_, index) {
          final item = data[index];
          return MSXCouponItemWidget(
            item: item,
            onPressAction: onPressAction,
            onPressInfo: onPressInfo,
          );
        },
      ),
    );
  }
}
