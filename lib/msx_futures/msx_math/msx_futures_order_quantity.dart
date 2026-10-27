import 'package:decimal/decimal.dart';

/// 下单统一使用整数张，最小张数与面值分别校验，不以显示精度代替交易步长。
class MSXFuturesOrderQuantity {
  static Decimal minimum(Decimal configured) =>
      configured > Decimal.one ? configured.ceil() : Decimal.one;

  static bool isValid(Decimal value, {Decimal? minQty}) =>
      value >= minimum(minQty ?? Decimal.one) &&
      value == Decimal.fromBigInt(value.toBigInt());

  /// maxNotional 为 0 表示后台未配置有效上限，不应被转换成“最多 0 ETH”。
  static bool exceedsConfiguredMaximum({
    required Decimal value,
    required Decimal maximum,
    required Decimal configuredLimit,
  }) =>
      configuredLimit > Decimal.zero &&
      maximum > Decimal.zero &&
      value > maximum;

  static bool hasNoClosableAmount({
    required bool isClose,
    required Decimal maximum,
  }) =>
      isClose && maximum <= Decimal.zero;

  /// 手动数量只能校验，序列化不得改变用户数量；失败时不允许发出请求。
  static String serialize(Decimal value, {Decimal? minQty}) {
    if (!isValid(value, minQty: minQty)) {
      throw const FormatException('Invalid whole-contract order quantity');
    }
    return value.toBigInt().toString();
  }

  /// 仅系统计算使用向下对齐；不足最小张数返回零，禁止向上补仓。
  static Decimal floor(Decimal value, {Decimal? minQty}) {
    if (value <= Decimal.zero) return Decimal.zero;
    final result = Decimal.fromBigInt(value.toBigInt());
    return isValid(result, minQty: minQty) ? result : Decimal.zero;
  }
}
