import 'package:decimal/decimal.dart';

/// 改单和止盈止损计算保持十进制精度；仅无限循环小数在 32 位边界截断。
/// 分母为零沿用既有安全值，页面仍负责校验价格、面值和杠杆是否就绪。
extension MSXFuturesExactDecimal on Decimal {
  Decimal divideExact(Decimal divisor) => divisor == Decimal.zero
      ? Decimal.zero
      : (this / divisor).toDecimal(scaleOnInfinitePrecision: 32);
}
