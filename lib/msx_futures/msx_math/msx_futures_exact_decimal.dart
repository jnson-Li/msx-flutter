import 'package:decimal/decimal.dart';

/// 改单和止盈止损计算保持十进制精度；仅无限循环小数在 32 位边界截断。
/// 公共入口保留零除返回零的兼容契约；需要识别未知值时显式使用严格入口。
extension MSXFuturesExactDecimal on Decimal {
  Decimal divideExact(Decimal divisor) {
    if (divisor == Decimal.zero) return Decimal.zero;
    return divideExactOrThrow(divisor);
  }

  /// 除数必须非零；调用方需校验输入或在业务计算边界捕获此异常并转为未知。
  Decimal divideExactOrThrow(Decimal divisor) {
    if (divisor == Decimal.zero) throw const MSXFuturesZeroDivisorException();
    return (this / divisor).toDecimal(scaleOnInfinitePrecision: 32);
  }
}

/// 仅标识业务输入或反算分母未就绪，不吞掉其他真实计算错误。
class MSXFuturesZeroDivisorException implements Exception {
  const MSXFuturesZeroDivisorException();
}
