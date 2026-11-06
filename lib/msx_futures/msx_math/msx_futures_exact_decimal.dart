import 'package:decimal/decimal.dart';

/// 改单和止盈止损计算保持十进制精度；仅无限循环小数在 32 位边界截断。
/// 零分母显式报错，由计算边界转为未知，不能返回看似有效的零值。
extension MSXFuturesExactDecimal on Decimal {
  Decimal divideExact(Decimal divisor) {
    if (divisor == Decimal.zero) throw const MSXFuturesZeroDivisorException();
    return (this / divisor).toDecimal(scaleOnInfinitePrecision: 32);
  }
}

/// 仅标识业务输入或反算分母未就绪，不吞掉其他真实计算错误。
class MSXFuturesZeroDivisorException implements Exception {
  const MSXFuturesZeroDivisorException();
}
