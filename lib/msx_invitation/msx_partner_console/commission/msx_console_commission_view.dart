import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_file_share.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_more_listener.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';

/// 佣金明细 · 合约 / 现货：总佣金概览、筛选条、佣金详情表格和导出。
class MSXConsoleCommissionView extends StatelessWidget {
  const MSXConsoleCommissionView({
    super.key,
    required this.market,
    this.create,
  });

  final MSXCommissionMarket market;
  final MSXConsoleCommissionController Function()? create;

  static const overviewKey = Key('partner_console_commission_overview');
  static final DateFormat timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXConsoleCommissionController>(
      create: create ?? () => MSXConsoleCommissionController(market: market),
      builder: (context, controller) => MSXConsoleLoadMoreListener(
        onLoadMore: controller.loadMoreOnScroll,
        child: MSXConsoleRefresh(
        onRefresh: controller.refreshAll,
        child: ListView(
            padding:
                const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing16),
            children: [
              _OverviewCard(controller: controller),
              const SizedBox(height: MSXUIConstants.spacing16),
              MSXConsoleKeywordFilterBar(
                controller: controller,
                searchHint: context.l10n().partner_console_uid_hint,
                filterTitle:
                    context.l10n().partner_console_commission_filter_title,
              ),
              const SizedBox(height: MSXUIConstants.spacing16),
              _DetailSection(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}

/// 总佣金概览：三类来源的团队总佣金、总佣金和交易量，概览不受下方筛选影响。
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.controller});

  final MSXConsoleCommissionController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    // 与 Web 一致：佣金最多 8 位、交易量最多 4 位小数，截断不补零
    String usdt(String raw, int scale) => MSXConsoleFormat.withUnit(
        MSXConsoleFormat.truncated(raw, scale), 'USDT');
    return MSXConsoleSectionCard(
      key: MSXConsoleCommissionView.overviewKey,
      title: l10n.partner_console_commission_overview,
      subtitle: l10n.partner_console_refresh_every_10min,
      child: Obx(
        () => MSXConsoleScrollTable<MSXCommissionOverviewRow>(
          rows: controller.overview.toList(),
          status: controller.overviewStatus.value,
          onRetry: controller.loadOverview,
          columns: [
            MSXConsoleTableColumn(
              title: l10n.partner_console_source_type,
              width: 132,
              text: (row) => row.source.label(l10n),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_team_total_commission,
              width: 112,
              text: (row) => usdt(row.teamTotal, 8),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_total_commission,
              width: 112,
              text: (row) => usdt(row.total, 8),
              tip: l10n.partner_console_tip_total_commission,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_volume,
              width: 132,
              text: (row) => usdt(row.volume, 4),
              tip: l10n.partner_console_tip_trade_volume,
            ),
          ],
        ),
      ),
    );
  }
}

/// 佣金详情：标题 + 导出，说明文案，固定 UID 列的横滑表格。
class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.controller});

  final MSXConsoleCommissionController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    String usdt(String raw, int scale) => MSXConsoleFormat.withUnit(
        MSXConsoleFormat.truncated(raw, scale), 'USDT');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_commission_detail,
                  style: colors.textFirst.s16W500.copyWith(height: 1.3),
                ),
              ),
              // 导出：下载当前筛选条件的佣金明细 xlsx，文件名区分合约 / 现货
              MSXConsoleExportButton(
                exporter: controller.exporter,
                task: () => MSXConsoleFileShare.downloadAndShare(
                  context,
                  download: controller.exportRecords,
                  title: '${l10n.partner_console_module_commission}-'
                      '${controller.market == MSXCommissionMarket.spot ? l10n.partner_console_tab_spot : l10n.partner_console_tab_contract}',
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing16),
          Text(
            l10n.partner_console_commission_detail_desc,
            style: colors.textThird.s12W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing16),
          MSXConsoleListTable<MSXCommissionRecord>(
            controller: controller,
            fixedColumnCount: 1,
            columns: [
              MSXConsoleTableColumn(
                title: l10n.partner_console_trade_uid,
                width: 132,
                text: (row) => row.uid,
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_date,
                width: 184,
                text: (row) =>
                    MSXConsoleCommissionView.timeFormat.format(row.time),
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_type,
                width: 112,
                text: (row) => row.type.label(l10n),
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_my_commission,
                width: 112,
                text: (row) => usdt(row.myCommission, 8),
                tip: l10n.partner_console_tip_my_commission_detail,
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_volume,
                width: 132,
                text: (row) => usdt(row.volume, 4),
                tip: l10n.partner_console_tip_trade_volume,
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_fee,
                width: 112,
                text: (row) => usdt(row.fee, 8),
                tip: l10n.partner_console_tip_trade_fee,
              ),
              MSXConsoleTableColumn(
                title: l10n.partner_console_status,
                width: 96,
                text: (row) => row.status == MSXCommissionStatus.paid
                    ? l10n.partner_console_status_paid
                    : l10n.partner_console_status_pending,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
