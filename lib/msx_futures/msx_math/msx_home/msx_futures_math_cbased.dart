import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';

class MSXCoinBasedMath extends MSXFuturesMath {
  MSXCoinBasedMath({
    required super.coinType,
    required super.symbolM,
    required super.price,
    required super.zhang,
    required super.inputCount,
    super.costValueLeverage,
    required super.par,
    required super.takerFee,
    required super.balance,
  });

  @override
  Decimal openLongAmounts() => openingQuantity(isLong: true)
      .toDecimal(scaleOnInfinitePrecision: 32);

  @override
  Decimal openShortAmounts() => openingQuantity(isLong: false)
      .toDecimal(scaleOnInfinitePrecision: 32);

  @override
  Decimal openLongDisplayAmounts() =>
      Decimal.fromBigInt(openingQuantity(isLong: true).floor());

  @override
  Decimal openShortDisplayAmounts() =>
      Decimal.fromBigInt(openingQuantity(isLong: false).floor());

  /// 平仓滑杆和最大值共用扣除挂单占用后的可平数量。
  @override
  Decimal closeLongAmounts() => MSXFuturesMath.closableQuantity(longPosition);

  @override
  Decimal closeShortAmounts() => MSXFuturesMath.closableQuantity(shortPosition);
}
