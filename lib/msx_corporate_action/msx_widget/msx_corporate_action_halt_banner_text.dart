import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';

/// `next` 中缺失的数据项在文案里的占位符
const msxCorporateActionMissingPlaceholder = '-';

/// 根据 C-4 状态生成交易页顶部横幅文案，不需要展示时返回 null。
///
/// 规则（文案均来自本地化资源，随当前语言切换）：
/// 1. `halted` 为 true：展示「公司行动停牌中」，不看 `next`；
/// 2. `halted` 为 false 且 `next` 有数据：按 `next.type` 选择文案，
///    `SPLIT` 拆股、`REVERSE_SPLIT` 合股使用 `ratioText`，`DIVIDEND` 现金派息使用
///    `dividendPerShare`（单位固定 USD），日期均为 `exDate`，公司名和 RWA 代码由使用场景传入。
///    `next` 里缺失（为空）或金额非法、非正数的数据项用 `-` 占位，仍然展示横幅；
/// 3. 其他情况（没有 `next`、类型缺失或未知，无法确定使用哪条文案）不展示横幅。
///
/// [companyName] 为空或 `--` 时用 [symbolCode] 代替，避免出现空括号前缀；
/// [symbolCode] 为空时不展示预告，因为文案无法标明是哪只标的。
///
/// [includeDividend] 为 false 时去掉第 2 条里的现金派息预告（RWA 合约不展示派息），
/// 派息类型的 `next` 按「无法确定文案」处理不展示；停牌文案不受影响。默认 true，RWA 现货保持原行为。
String? msxCorporateActionHaltBannerText(
  BuildContext context,
  MSXCorporateActionHaltStatus status, {
  required String? companyName,
  required String? symbolCode,
  bool includeDividend = true,
}) {
  final l10n = context.l10n();
  if (status.halted) return l10n.corporate_action_halting_banner;

  final next = status.next;
  if (next == null) return null;
  final code = symbolCode?.trim() ?? '';
  if (code.isEmpty) return null;
  final rawName = companyName?.trim() ?? '';
  final name = rawName.isEmpty || rawName == '--' ? code : rawName;

  // 缺失的日期、比例用占位符代替
  String orPlaceholder(String value) =>
      value.isEmpty ? msxCorporateActionMissingPlaceholder : value;
  final exDate = orPlaceholder(next.exDate);

  switch (next.type) {
    case 'SPLIT':
      return l10n.corporate_action_split_notice(
          name, code, exDate, orPlaceholder(next.ratioText));
    case 'REVERSE_SPLIT':
      return l10n.corporate_action_reverse_split_notice(
          name, code, exDate, orPlaceholder(next.ratioText));
    case 'DIVIDEND':
      if (!includeDividend) return null;
      // 金额用 Decimal 校验并原样展示，不经过 double；缺失、非法或非正数用占位符
      final amount = Decimal.tryParse(next.dividendPerShare);
      final amountText = amount == null || amount <= Decimal.zero
          ? msxCorporateActionMissingPlaceholder
          : amount.toString();
      return l10n.corporate_action_dividend_notice(
          name, code, exDate, amountText);
    default:
      return null;
  }
}
