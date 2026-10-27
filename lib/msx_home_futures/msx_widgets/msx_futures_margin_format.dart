import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 保证金只省略无意义的末尾零，仍按结算币精度向上取整，避免小额被低估。
String formatFuturesMargin(Decimal value, {required int precision}) {
  return value.toString().toDecimalString(
            minDigits: 0,
            scale: precision,
            mode: MSXRoundingMode.ceil,
          ) ??
      '0';
}

/// 下单面板可用余额固定显示交易对结算币精度，保证小数位对齐。
String formatFuturesAvailableBalance(String value, {required int precision}) {
  final amount = Decimal.tryParse(value);
  if (amount == null) return value;
  return amount.formatString(
    digits: precision,
    mode: MSXRoundingMode.truncate,
  );
}

/// 未就绪的风险数据保留占位符，不能转成 0% 让用户误以为没有强平风险。
String formatFuturesRiskRate(String value) {
  final rate = Decimal.tryParse(value);
  if (rate == null || rate < Decimal.zero) return '--';
  return '${(rate * Decimal.fromInt(100)).formatString(digits: 2, mode: MSXRoundingMode.ceil)}%';
}
