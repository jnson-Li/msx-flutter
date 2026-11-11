import 'package:flutter/material.dart';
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

/// 我的表现 · 邀请码 / 短链接：每个邀请码或短链接的佣金和拉新情况。
class MSXConsolePromotionPerformanceView extends StatelessWidget {
  const MSXConsolePromotionPerformanceView({
    super.key,
    required this.kind,
    this.create,
  });

  final MSXPromotionPerformanceKind kind;
  final MSXConsolePromotionPerformanceController Function()? create;

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXConsolePromotionPerformanceController>(
      create:
          create ?? () => MSXConsolePromotionPerformanceController(kind: kind),
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        table: MSXConsoleListTable<MSXPromotionPerformanceRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: _columns(context),
        ),
      ),
    );
  }

  List<MSXConsoleTableColumn<MSXPromotionPerformanceRow>> _columns(
    BuildContext context,
  ) {
    final l10n = context.l10n();
    final isShortLink = kind == MSXPromotionPerformanceKind.shortLink;
    // 与 Web 一致：佣金最多 8 位小数，截断不补零
    String usdt(String raw) =>
        MSXConsoleFormat.withUnit(MSXConsoleFormat.truncated(raw, 8), 'USDT');
    return [
      MSXConsoleTableColumn(
        title: isShortLink
            ? l10n.partner_console_name
            : l10n.partner_console_tab_invite_code,
        width: 132,
        text: (row) => row.title,
      ),
      if (isShortLink)
        MSXConsoleTableColumn(
          title: l10n.partner_console_tab_short_link,
          width: 260,
          text: (row) => row.subtitle,
        ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_estimated_commission,
        width: 112,
        text: (row) => usdt(row.estimatedCommission),
        tip: l10n.partner_console_tip_estimated_commission,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_my_commission,
        width: 112,
        text: (row) => usdt(row.myCommission),
        tip: l10n.partner_console_tip_commission_usdt,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_invitee_commission,
        width: 120,
        text: (row) => usdt(row.inviteeCommission),
      ),
      if (isShortLink)
        MSXConsoleTableColumn(
          title: l10n.partner_console_remark,
          width: 140,
          text: (row) =>
              row.remark.isEmpty ? MSXConsoleFormat.placeholder : row.remark,
        ),
      // 邀请码为创建时间，短链接为更新时间，与 Web 一致
      MSXConsoleTableColumn(
        title: isShortLink
            ? l10n.partner_console_update_time
            : l10n.partner_console_created_time,
        width: 172,
        text: (row) => MSXPerformanceColumns.time(row.time),
        tip: l10n.partner_console_tip_utc_time(msxConsoleUtcHourLabel()),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_click_count,
        width: 96,
        text: (row) => MSXConsoleFormat.count(row.clickCount),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_register_count,
        width: 96,
        text: (row) => MSXConsoleFormat.count(row.registerCount),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_depositors,
        width: 96,
        text: (row) => MSXConsoleFormat.count(row.traderCount),
      ),
    ];
  }
}
