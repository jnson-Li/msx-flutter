import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

/// 逐仓保证金调整金额按结算币精度校验，余额上限和滑杆金额都向下取位。
class MSXFuturesMarginAdjustment {
  const MSXFuturesMarginAdjustment({
    required this.maximum,
    required this.precision,
  });

  static final _onePercent = Decimal.parse('0.01');

  final Decimal? maximum;
  final int precision;

  Decimal get limit => (maximum ?? Decimal.zero).floor(scale: precision);

  Decimal amountAtPercent(int percent) {
    final fraction = Decimal.fromInt(percent.clamp(0, 100)) * _onePercent;
    return ((maximum ?? Decimal.zero) * fraction).floor(scale: precision);
  }

  Decimal? validAmount(String input) {
    final amount = msxMoneyDecimal(input);
    if (amount == null ||
        amount <= Decimal.zero ||
        amount.scale > precision ||
        amount > limit) {
      return null;
    }
    return amount;
  }

  Decimal? marginAfterAdjustment({
    required String input,
    required String currentMargin,
    required bool isAdding,
  }) {
    final current = msxMoneyDecimal(currentMargin);
    if (current == null) return null;
    if (input.isEmpty) return current;
    final amount = validAmount(input);
    if (amount == null) return null;
    return isAdding ? current + amount : current - amount;
  }
}
