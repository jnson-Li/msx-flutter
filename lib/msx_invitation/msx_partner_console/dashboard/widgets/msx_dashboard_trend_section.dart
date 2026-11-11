import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_trend_chart.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';

/// 数据统计区：分组标题 + 四张趋势卡片，每张卡片独立切换统计周期、独立刷新。
class MSXDashboardTrendSection extends StatelessWidget {
  const MSXDashboardTrendSection({super.key, required this.controller});

  final MSXConsoleDashboardController controller;

  static Key cardKey(MSXDashboardTrendKind kind) =>
      Key('partner_console_dashboard_trend_${kind.name}');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
          ),
          child: Text(
            l10n.partner_console_stats_title,
            style: context.cvColors().textFirst.s16W500.copyWith(height: 1.3),
          ),
        ),
        for (final kind in MSXDashboardTrendKind.values) ...[
          const SizedBox(height: MSXUIConstants.spacing12),
          Obx(() {
            final trend = controller.trends[kind];
            final days = controller.trendDays[kind]!;
            if (trend == null) {
              return const SizedBox.shrink();
            }
            return MSXConsoleTrendCard(
              key: cardKey(kind),
              title: _title(l10n, kind),
              tip: _tip(l10n, kind),
              periodLabel: l10n.partner_console_recent_days(days),
              onPeriodTap: () => _pickDays(context, kind, days),
              data: toTrendData(l10n, kind, trend),
            );
          }),
        ],
      ],
    );
  }

  Future<void> _pickDays(
    BuildContext context,
    MSXDashboardTrendKind kind,
    int current,
  ) async {
    final l10n = context.l10n();
    final id = await showMSXConsoleSelectSheet(
      context,
      title: l10n.partner_console_stat_period,
      selectedId: '$current',
      defaultId: '30',
      options: [
        for (final days in MSXConsoleDashboardController.trendPeriods)
          MSXConsoleOption(
            id: '$days',
            label: l10n.partner_console_recent_days(days),
          ),
      ],
    );
    final days = int.tryParse(id ?? '');
    if (days != null && days != current) {
      controller.changeTrendDays(kind, days);
    }
  }

  static String _title(Lt l10n, MSXDashboardTrendKind kind) {
    switch (kind) {
      case MSXDashboardTrendKind.newUsers:
        return l10n.partner_console_trend_new_users;
      case MSXDashboardTrendKind.volume:
        return l10n.partner_console_trend_volume;
      case MSXDashboardTrendKind.fee:
        return l10n.partner_console_trend_fee;
      case MSXDashboardTrendKind.commission:
        return l10n.partner_console_trend_commission;
    }
  }

  /// 各趋势图标题说明，文案与 Web 一致
  static String _tip(Lt l10n, MSXDashboardTrendKind kind) {
    switch (kind) {
      case MSXDashboardTrendKind.newUsers:
        return l10n.partner_console_tip_new_users_trend;
      case MSXDashboardTrendKind.volume:
        return l10n.partner_console_tip_volume_trend;
      case MSXDashboardTrendKind.fee:
        return l10n.partner_console_tip_fee_trend;
      case MSXDashboardTrendKind.commission:
        return l10n.partner_console_tip_commission_trend;
    }
  }

  static List<String> _seriesNames(Lt l10n, MSXDashboardTrendKind kind) {
    switch (kind) {
      case MSXDashboardTrendKind.newUsers:
        return [
          l10n.partner_console_series_new_users,
          l10n.partner_console_series_new_traders,
        ];
      case MSXDashboardTrendKind.volume:
        return [
          l10n.partner_console_series_total_volume,
          l10n.partner_console_series_partner_volume,
          l10n.partner_console_series_client_volume,
        ];
      case MSXDashboardTrendKind.fee:
        return [
          l10n.partner_console_series_total_fee,
          l10n.partner_console_series_partner_fee,
          l10n.partner_console_series_client_fee,
        ];
      case MSXDashboardTrendKind.commission:
        return [
          l10n.partner_console_series_total_commission,
          l10n.partner_console_series_partner_commission,
          l10n.partner_console_series_client_commission,
        ];
    }
  }

  /// 原始趋势数据转为图表数据：补上本地化曲线名，人数类合计取整，其余按金额两位小数展示。
  static MSXConsoleTrendData toTrendData(
    Lt l10n,
    MSXDashboardTrendKind kind,
    MSXDashboardTrend trend,
  ) {
    final names = _seriesNames(l10n, kind);
    final isCount = kind == MSXDashboardTrendKind.newUsers;
    final lineCount = [names.length, trend.totals.length, trend.values.length]
        .reduce((a, b) => a < b ? a : b);
    return MSXConsoleTrendData(
      dates: trend.dates,
      series: [
        for (var i = 0; i < lineCount; i++)
          MSXConsoleTrendSeries(
            name: names[i],
            // 与 Web 图例一致：人数原值展示，金额按 thousandSeparator 规则四舍五入
            total: isCount
                ? MSXConsoleFormat.plain(trend.totals[i])
                : MSXConsoleFormat.separated(trend.totals[i]),
            values: trend.values[i],
          ),
      ],
    );
  }
}
