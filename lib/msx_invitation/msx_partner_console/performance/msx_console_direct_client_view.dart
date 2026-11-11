import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_cells.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_export_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_sheets.dart';

/// 我的表现 · 直属直客：UID 搜索、时间、筛选面板、导出；表格末列为升级为合伙人、查看余额、查看订单。
class MSXConsoleDirectClientView extends StatelessWidget {
  const MSXConsoleDirectClientView({
    super.key,
    required this.onViewOrders,
    this.create,
  });

  /// 「查看订单」：跳转到数据查询 · 合约订单并预填直客 UID
  final ValueChanged<String> onViewOrders;
  final MSXConsoleDirectClientController Function()? create;

  static final DateFormat dateFormat = DateFormat('yyyy-MM-dd HH:mm');

  static Key viewOrdersKey(String uid) =>
      Key('partner_console_direct_client_orders_$uid');

  static Key upgradeKey(String uid) =>
      Key('partner_console_direct_client_upgrade_$uid');

  static Key viewAssetKey(String uid) =>
      Key('partner_console_direct_client_asset_$uid');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleControllerScope<MSXConsoleDirectClientController>(
      create: create ?? MSXConsoleDirectClientController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        filterBar: MSXConsoleKeywordFilterBar(
          controller: controller,
          searchHint: l10n.partner_console_uid_hint,
          filterTitle: l10n.partner_console_direct_client_filter_title,
          rangeTip: l10n.partner_console_tip_date_range,
        ),
        exportButton: MSXPerformanceExportButton(tasks: controller.exportTasks),
        table: MSXConsoleListTable<MSXDirectClientRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: _columns(context, controller),
        ),
      ),
    );
  }

  /// 表格列与 Web 直属直客一致：金额按 bigFormat 截断（充提 2 位、交易量 4 位、佣金和手续费 8 位）。
  List<MSXConsoleTableColumn<MSXDirectClientRow>> _columns(
    BuildContext context,
    MSXConsoleDirectClientController controller,
  ) {
    final l10n = context.l10n();
    const usdt = MSXPerformanceColumns.truncatedUsdt;
    final utcTip = l10n.partner_console_tip_utc_time(msxConsoleUtcHourLabel());
    return [
      MSXConsoleTableColumn(
        title: l10n.partner_console_direct_client_uid,
        width: 148,
        text: (row) => row.uid,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_my_commission,
        width: 140,
        text: (row) => usdt(row.myCommission, 8),
        tip: l10n.partner_console_tip_commission_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_invitee_self_rebate,
        width: 140,
        text: (row) => usdt(row.inviteeSelfRebate, 8),
        tip: l10n.partner_console_tip_commission_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_type,
        width: 96,
        text: (row) => MSXPerformanceColumns.role(l10n, row.role),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_source,
        width: 112,
        text: (row) => row.inviteCode.isEmpty
            ? MSXConsoleFormat.placeholder
            : row.inviteCode,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_join_ju,
        width: 172,
        text: (row) => MSXPerformanceColumns.time(row.registeredAt),
        tip: utcTip,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_recharge_amount,
        width: 132,
        text: (row) => usdt(row.depositAmount, 2),
        tip: l10n.partner_console_tip_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_withdraw_amount,
        width: 132,
        text: (row) => usdt(row.withdrawAmount, 2),
        tip: l10n.partner_console_tip_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_volume,
        width: 140,
        text: (row) => usdt(row.volume, 4),
        tip: l10n.partner_console_tip_volume_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_fee,
        width: 140,
        text: (row) => usdt(row.fee, 8),
        tip: l10n.partner_console_tip_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_first_futures_trade_time,
        width: 172,
        text: (row) => MSXPerformanceColumns.time(row.firstFuturesTradeAt),
        tip: utcTip,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_first_spot_trade_time,
        width: 172,
        text: (row) => MSXPerformanceColumns.time(row.firstSpotTradeAt),
        tip: utcTip,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_rebate_ratio,
        width: 220,
        builder: (context, row) => MSXPerformanceColumns.rateCell(
          context,
          row,
          isSelf: controller.ops.isSelf(row.uid),
        ),
      ),
      ...MSXPerformanceColumns.breakdown<MSXDirectClientRow>(
        l10n,
        (row) => row.breakdown,
        usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_remark,
        width: 160,
        builder: (context, row) => MSXConsoleRemarkCell(
          remark: row.remark,
          onSave: (remark) => controller.saveRemark(row.uid, remark),
        ),
      ),
      // 操作：升级为合伙人（仅直客且不是自己）、查看余额（不是自己）、查看订单
      MSXConsoleTableColumn(
        title: l10n.partner_console_action,
        width: 400,
        builder: (context, row) => MSXConsoleActionLinks(
          actions: [
            MSXConsoleAction(
              key: upgradeKey(row.uid),
              label: l10n.partner_console_upgrade_partner,
              enabled: controller.canUpgrade(row),
              onTap: () => _upgrade(context, controller, row),
            ),
            if (!controller.ops.isSelf(row.uid))
              MSXConsoleAction(
                key: viewAssetKey(row.uid),
                label: l10n.partner_console_view_asset,
                onTap: () => showMSXUserBalanceSheet(
                  context,
                  ops: controller.ops,
                  uid: row.uid,
                ),
              ),
            MSXConsoleAction(
              key: viewOrdersKey(row.uid),
              label: l10n.partner_console_view_orders,
              onTap: () => onViewOrders(row.uid),
            ),
          ],
        ),
      ),
    ];
  }

  Future<void> _upgrade(
    BuildContext context,
    MSXConsoleDirectClientController controller,
    MSXDirectClientRow row,
  ) {
    return showMSXPartnerRateSheet(
      context,
      title: context.l10n().partner_console_upgrade_partner,
      uid: row.uid,
      loadLimit: controller.ops.commissionLimit,
      onSubmit: controller.upgrade,
    );
  }
}
