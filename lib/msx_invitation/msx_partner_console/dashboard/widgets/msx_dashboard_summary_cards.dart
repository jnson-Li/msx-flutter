import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_widgets/msx_selector.dart';

/// 全局统计周期：五个描边胶囊横向排列，下方展示当前统计区间。
class MSXDashboardPeriodBar extends StatelessWidget {
  const MSXDashboardPeriodBar({
    super.key,
    required this.period,
    required this.range,
    required this.onSelected,
  });

  final MSXDashboardPeriod period;
  final MSXConsoleDateRange range;
  final ValueChanged<MSXDashboardPeriod> onSelected;

  static Key itemKey(MSXDashboardPeriod period) =>
      Key('partner_console_dashboard_period_${period.name}');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in MSXDashboardPeriod.values) ...[
                  if (item.index > 0)
                    const SizedBox(width: MSXUIConstants.spacing8),
                  _PeriodChip(
                    key: itemKey(item),
                    label: item.label(l10n),
                    selected: item == period,
                    onTap: () => onSelected(item),
                  ),
                ],
              ],
            ),
          ),
          if (range.start != null && range.end != null) ...[
            const SizedBox(height: MSXUIConstants.spacing12),
            Text(
              '${MSXConsoleDateRange.formatDate(range.start!)} — '
              '${MSXConsoleDateRange.formatDate(range.end!)}',
              style: colors.textThird.s12W400.copyWith(height: 1.3),
            ),
          ],
        ],
      ),
    );
  }
}

/// 周期胶囊：32 高、按文案自适应宽度，颜色沿用设计系统 Selector 的描边样式。
class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = MSXSelectorVisual.resolve(
      colors: context.cvColors(),
      style: MSXSelectorStyle.border,
      selected: selected,
      hovered: false,
      enabled: true,
      showCheck: false,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: MSXSelectorSize.s32.height,
        constraints: const BoxConstraints(minWidth: 56),
        padding:
            const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
          border: visual.border == null
              ? null
              : Border.all(color: visual.border!, width: MSXUIConstants.px_1),
        ),
        child: Text(label, style: visual.foreground.s14W400),
      ),
    );
  }
}

/// 当前返佣比例：与 Web 一致两行两列，第一行合约、第二行现货，每行左侧我的返佣、右侧好友返佣，
/// 中间竖线分隔；我的与好友分别取概览接口各自的字段。
///
/// 接口下发小数比例（0.115 表示 11.5%），转换为 11.50%；已带 `%` 的值按 Web 规则原样展示。
class MSXDashboardRebateCard extends StatelessWidget {
  const MSXDashboardRebateCard({
    super.key,
    required this.rebate,
    required this.onRefresh,
  });

  final MSXDashboardRebate rebate;
  final VoidCallback onRefresh;

  static const refreshKey = Key('partner_console_dashboard_rebate_refresh');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return MSXConsoleSectionCard(
      title: l10n.partner_console_rebate_title,
      trailing: MSXConsoleSmallButton(
        key: refreshKey,
        label: l10n.partner_console_refresh,
        onTap: onRefresh,
      ),
      child: Container(
        padding: const EdgeInsets.all(MSXUIConstants.spacing12),
        decoration: BoxDecoration(
          color: colors.layerModel,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              context,
              display(rebate.contractSelf),
              l10n.partner_console_rebate_mine_contract,
              display(rebate.contractFriend),
              l10n.partner_console_rebate_friend_contract,
            ),
            const SizedBox(height: MSXUIConstants.spacing16),
            _row(
              context,
              display(rebate.spotSelf),
              l10n.partner_console_rebate_mine_spot,
              display(rebate.spotFriend),
              l10n.partner_console_rebate_friend_spot,
            ),
          ],
        ),
      ),
    );
  }

  /// 接口小数比例转百分比（Decimal 精确运算，截断两位）；空值或非法值显示占位符，
  /// 已带 `%` 的值与 Web 一致原样展示。
  @visibleForTesting
  static String display(String raw) {
    final text = raw.trim();
    if (text.contains('%')) {
      return text;
    }
    return MSXConsoleFormat.percent(text);
  }

  Widget _row(
    BuildContext context,
    String leftValue,
    String leftLabel,
    String rightValue,
    String rightLabel,
  ) {
    final colors = context.cvColors();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(right: MSXUIConstants.spacing24),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: colors.borderStrong,
                    width: MSXUIConstants.px_1,
                  ),
                ),
              ),
              child: _RateBlock(value: leftValue, label: leftLabel),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing24),
          Expanded(child: _RateBlock(value: rightValue, label: rightLabel)),
        ],
      ),
    );
  }
}

class _RateBlock extends StatelessWidget {
  const _RateBlock({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 数值区域固定高度：左格有右内边距更窄，长数值（如 11.50%）会被 FittedBox 缩小，
        // 不固定高度会让同一行左右两格的标签上下错位
        SizedBox(
          height: 28 * 1.3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: colors.textFirst.s28W600.copyWith(height: 1.3),
            ),
          ),
        ),
        const SizedBox(height: MSXUIConstants.spacing6),
        Text(label, style: colors.textSecond.s14W400.copyWith(height: 1.3)),
      ],
    );
  }
}

/// 数据总览：8 个指标卡双列排列。与 Web 一致，金额最多保留两位小数（截断、不补零），
/// 人数按接口原值展示。
class MSXDashboardOverviewCard extends StatelessWidget {
  const MSXDashboardOverviewCard({super.key, required this.overview});

  final MSXDashboardOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      title: l10n.partner_console_overview_title,
      child: MSXConsoleTwoColumnGrid(
        children: [
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_commission,
            value: MSXConsoleFormat.truncated(overview.commission, 2),
            tip: l10n.partner_console_tip_commission,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_self_commission,
            value: MSXConsoleFormat.truncated(overview.selfCommission, 2),
            tip: l10n.partner_console_tip_self_commission,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_fee,
            value: MSXConsoleFormat.truncated(overview.fee, 2),
            tip: l10n.partner_console_tip_fee,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_direct_users,
            value: MSXConsoleFormat.plain(overview.directUsers),
            tip: l10n.partner_console_tip_direct_users,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_direct_volume,
            value: MSXConsoleFormat.truncated(overview.directVolume, 2),
            tip: l10n.partner_console_tip_direct_volume,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_indirect_volume,
            value: MSXConsoleFormat.truncated(overview.indirectVolume, 2),
            tip: l10n.partner_console_tip_indirect_volume,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_direct_clients,
            value: MSXConsoleFormat.plain(overview.directClients),
            tip: l10n.partner_console_tip_direct_clients,
          ),
          MSXConsoleMetricCard(
            label: l10n.partner_console_metric_sub_partners,
            value: MSXConsoleFormat.plain(overview.subPartners),
            tip: l10n.partner_console_tip_sub_partners,
          ),
        ],
      ),
    );
  }
}
