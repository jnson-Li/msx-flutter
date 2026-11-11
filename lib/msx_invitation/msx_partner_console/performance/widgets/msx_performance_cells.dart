import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';

/// 表格「操作」列里的一个文字按钮。
class MSXConsoleAction {
  const MSXConsoleAction({
    required this.label,
    required this.onTap,
    this.key,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final Key? key;

  /// 不可用时置灰且不响应点击，例如非直客不能升级为合伙人
  final bool enabled;
}

/// 「操作」列：多个品牌色文字按钮横向排列，与 Web 操作图标一一对应。
class MSXConsoleActionLinks extends StatelessWidget {
  const MSXConsoleActionLinks({super.key, required this.actions});

  final List<MSXConsoleAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 列宽按常见语言文案预留；个别语言文案过长时整体等比缩小，避免溢出
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: MSXUIConstants.spacing12),
            GestureDetector(
              key: actions[i].key,
              behavior: HitTestBehavior.opaque,
              onTap: actions[i].enabled ? actions[i].onTap : null,
              child: Text(
                actions[i].label,
                style:
                    (actions[i].enabled ? colors.textBrand : colors.textThird)
                        .s14W500
                        .copyWith(height: 1.3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 可编辑的备注单元格：展示备注（空为 --）和编辑图标，点击弹出输入浮层后保存。
class MSXConsoleRemarkCell extends StatelessWidget {
  const MSXConsoleRemarkCell({
    super.key,
    required this.remark,
    required this.onSave,
  });

  final String remark;

  /// 保存新备注，返回是否成功
  final Future<bool> Function(String remark) onSave;

  static const editIcon = 'assets/images/icon/edit_simple_line.svg';

  /// 备注最长 20 个字符，与 Web 一致
  static const maxLength = 20;

  Future<void> _edit(BuildContext context) async {
    final l10n = context.l10n();
    final next = await showMSXConsoleTextSheet(
      context,
      title: l10n.partner_console_remark,
      label: l10n.partner_console_remark,
      hint: l10n.partner_console_remark_hint,
      initial: remark,
      maxLength: maxLength,
    );
    if (next == null || next.trim() == remark) {
      return;
    }
    final ok = await onSave(next.trim());
    if (!context.mounted) {
      return;
    }
    ok
        ? XCMToast.success(l10n.partner_console_remark_saved)
        : XCMToast.error(l10n.partner_console_operation_failed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _edit(context),
      child: Row(
        children: [
          Flexible(
            child: Text(
              remark.isEmpty ? MSXConsoleFormat.placeholder : remark,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: colors.textFirst.s14W400.copyWith(height: 1.3),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing4),
          SvgPicture.asset(
            editIcon,
            width: MSXUIConstants.px_12,
            height: MSXUIConstants.px_12,
            theme: SvgTheme(currentColor: colors.textThird),
          ),
        ],
      ),
    );
  }
}

/// 我的表现各表格共用的列与格式。
class MSXPerformanceColumns {
  MSXPerformanceColumns._();

  static final DateFormat timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  static String time(DateTime? value) =>
      value == null ? MSXConsoleFormat.placeholder : timeFormat.format(value);

  /// Web bigFormat：截断到最多 [scale] 位小数，带 USDT
  static String truncatedUsdt(String raw, int scale) =>
      MSXConsoleFormat.withUnit(MSXConsoleFormat.truncated(raw, scale), 'USDT');

  /// Web thousandSeparator(value, fixed)：四舍五入补齐 [scale] 位，带 USDT
  static String separatedUsdt(String raw, int scale) =>
      MSXConsoleFormat.withUnit(
          MSXConsoleFormat.separated(raw, fixed: scale), 'USDT');

  /// 现货 / 合约交易量（4 位）和现货 / 合约佣金（8 位）四列
  static List<MSXConsoleTableColumn<T>> breakdown<T>(
    Lt l10n,
    MSXMarketBreakdown Function(T row) of,
    String Function(String raw, int scale) usdt,
  ) {
    return [
      MSXConsoleTableColumn<T>(
        title: l10n.partner_console_spot_volume,
        width: 140,
        text: (row) => usdt(of(row).spotVolume, 4),
      ),
      MSXConsoleTableColumn<T>(
        title: l10n.partner_console_futures_volume,
        width: 140,
        text: (row) => usdt(of(row).futuresVolume, 4),
      ),
      MSXConsoleTableColumn<T>(
        title: l10n.partner_console_spot_commission,
        width: 140,
        text: (row) => usdt(of(row).spotCommission, 8),
      ),
      MSXConsoleTableColumn<T>(
        title: l10n.partner_console_futures_commission,
        width: 140,
        text: (row) => usdt(of(row).futuresCommission, 8),
      ),
    ];
  }

  /// 返佣比例单元格：合约 / 现货各一行「代理 x% / 直客 y%」，自己的直客比例为 --
  static Widget rateCell(
    BuildContext context,
    MSXDirectClientRow row, {
    required bool isSelf,
  }) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    String line(String market, String agent, String client) =>
        '$market: ${l10n.partner_console_agent} '
        '${MSXConsoleFormat.percentRounded(agent)} / '
        '${l10n.partner_console_role_direct_client} '
        '${isSelf ? MSXConsoleFormat.placeholder : MSXConsoleFormat.percentRounded(client)}';
    final style = colors.textFirst.s12W400.copyWith(height: 1.3);
    // 两行各自单行展示，过长时等比缩小，保证在固定行高内放下
    Widget text(String value) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, style: style),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        text(line(l10n.partner_console_tab_contract, row.futuresRate,
            row.invitedFuturesRate)),
        text(line(
            l10n.partner_console_tab_spot, row.spotRate, row.invitedSpotRate)),
      ],
    );
  }

  /// 直客类型文案，与 Web typeEnum 一致：DIRECTOR 复用看板「直属直客」文案
  static String role(Lt l10n, MSXDirectClientRole role) {
    switch (role) {
      case MSXDirectClientRole.director:
        return l10n.partner_console_metric_direct_clients;
      case MSXDirectClientRole.channel:
        return l10n.partner_console_role_channel;
      case MSXDirectClientRole.selfCommission:
        return l10n.partner_console_role_self_commission;
      case MSXDirectClientRole.other:
        return MSXConsoleFormat.placeholder;
    }
  }

  /// KYC 等级文案：0 未认证、1 初级、2 高级、3 企业
  static String kyc(Lt l10n, int? level) {
    switch (level) {
      case 0:
        return l10n.partner_console_kyc_none;
      case 1:
        return l10n.partner_console_kyc_primary;
      case 2:
        return l10n.partner_console_kyc_senior;
      case 3:
        return l10n.partner_console_kyc_enterprise;
      default:
        return MSXConsoleFormat.placeholder;
    }
  }
}
