import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 资金记录「公司行动」Tab 的记录行（Figma「记录摘要」+ 底部分割线，整行高 72）。
///
/// 布局：内边距 16，左右两列间距 12。
/// - 左列：16px 标题「代码 - 记录类型」，下方 12px 次要色时间，行距 2；
/// - 右列右对齐：14px 绿色金额（`+金额 币种`），下方 12px 次要色状态，行距 2；
/// - 底部 1px 分割线。
class MSXCorporateActionRecordTile extends StatelessWidget {
  const MSXCorporateActionRecordTile({super.key, required this.record});

  final MSXCorporateActionRecord record;

  /// 记录类型文案，走本地化资源
  String _kindText(BuildContext context) {
    final l10n = context.l10n();
    switch (record.kind) {
      case MSXCorporateActionRecordKind.cashDividend:
        return l10n.corporate_action_record_cash_dividend;
      case MSXCorporateActionRecordKind.fractionalCompensation:
        return l10n.corporate_action_record_fractional_compensation;
    }
  }

  /// 记录状态文案，走本地化资源
  String _statusText(BuildContext context) {
    switch (record.status) {
      case MSXCorporateActionRecordStatus.completed:
        return context.l10n().had_complete;
    }
  }

  /// 金额展示：公司行动记录均为入账，非法或空金额显示占位 `--`，零值不加符号。
  /// 使用 [Decimal] 校验，保留后端原始小数位，不经过浮点运算。
  String _amountText() {
    final raw = record.amount.trim();
    final parsed = Decimal.tryParse(raw);
    if (parsed == null) {
      return '--';
    }
    final prefix = parsed > Decimal.zero ? '+' : '';
    final currency = record.currency.trim().toUpperCase();
    return currency.isEmpty ? '$prefix$raw' : '$prefix$raw $currency';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final time = DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(record.timestamp));
    // 记录行：左侧标题与时间占满剩余宽度，右侧金额与状态按内容宽度右对齐
    return Column(
      key: ValueKey('corporate_action_record_${record.id}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${record.symbol} - ${_kindText(context)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: colors.textFirst.s16W400,
                    ),
                    const SizedBox(height: 2),
                    Text(time, style: colors.textSecond.s12W400),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_amountText(), style: colors.textSuccess.s14W400),
                  const SizedBox(height: 2),
                  Text(_statusText(context), style: colors.textSecond.s12W400),
                ],
              ),
            ],
          ),
        ),
        MSXCommonDividerLine(lineHeight: 1, color: colors.borderSubtle),
      ],
    );
  }
}
