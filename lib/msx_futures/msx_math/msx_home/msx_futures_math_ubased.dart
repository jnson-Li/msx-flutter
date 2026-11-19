import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_open_max_diagnostics.dart';

class MSXUsdtBasedMath extends MSXFuturesMath {
  MSXUsdtBasedMath({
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
  Decimal openLongAmounts() => Decimal.fromBigInt(_openAmounts(isLong: true).floor());

  @override
  Decimal openShortAmounts() => Decimal.fromBigInt(_openAmounts(isLong: false).floor());

  Rational _openAmounts({required bool isLong}) {
    final quantity = openingQuantity(isLong: isLong);
    if (MSXFuturesOpenMaxDiagnostics.enabled) {
      _logOpenMaxCalculation(
        side: isLong ? 'LONG' : 'SHORT',
        maxBalanceOpen: balanceOpeningLimit(isLong: isLong).toDecimal(scaleOnInfinitePrecision: 32),
        maxRiskOpen: riskOpeningLimit(isLong: isLong)?.toDecimal(scaleOnInfinitePrecision: 32),
        maxZhang: quantity.toDecimal(scaleOnInfinitePrecision: 32),
      );
    }
    return quantity;
  }

  // 每隔数秒记录一次完整公式快照，便于区分余额限制和风险档位限制。
  void _logOpenMaxCalculation({
    required String side,
    required Decimal maxBalanceOpen,
    required Decimal? maxRiskOpen,
    required Decimal maxZhang,
  }) {
    final isLong = side == 'LONG';
    final position = isLong ? longPosition : shortPosition;
    final leverage = isLong ? longLever : shortLever;
    final maxNominalValue = isLong ? longLeverMaxNominal : shortLeverMaxNominal;
    final positionValue =
        position.positionSize.decimal * position.entryPrice.decimal * par;
    final frozenMargin = position.openOrderMarginFrozen.decimal;
    final rate = openingRate(leverage);
    final orderNominalValue = frozenMargin <= Decimal.zero || rate <= Rational.zero
        ? Decimal.zero
        : (frozenMargin.toRational() / rate).toDecimal(scaleOnInfinitePrecision: 32);

    MSXFuturesOpenMaxDiagnostics.log(
      key: '${symbolM.symbol}:$side:formula',
      message: 'stage=formula type=$coinType price=$price '
          'par=$par balance=${balance.toDecimal(scaleOnInfinitePrecision: 32)} '
          'leverage=$leverage takerFee=$takerFee '
          'balanceCap=$maxBalanceOpen riskCap=$maxRiskOpen selectedCap=$maxZhang '
          'maxNominal=$maxNominalValue positionSize=${position.positionSize} '
          'entryPrice=${position.entryPrice} positionValue=$positionValue '
          'openOrderMarginFrozen=$frozenMargin orderNominal=$orderNominalValue',
    );
  }

  // 部分市场面值为 1，但最小数量允许小数。Max 不能在换算前按整张取整，
  // 应按最小数量的小数位向下截断；余额不足最小数量时仍显示真实的 0。
  Decimal _displayAmounts(Rational value) {
    final minimum = symbolM.tradeMinQty.decimal;
    if (minimum <= Decimal.zero || minimum >= Decimal.one) {
      return Decimal.fromBigInt(value.floor());
    }
    if (value < minimum.toRational()) return Decimal.zero;
    final factor = BigInt.from(10).pow(minimum.scale);
    return Decimal.fromBigInt((value * Rational(factor)).floor())
        .shift(-minimum.scale);
  }

  @override
  Decimal openLongDisplayAmounts() => _displayAmounts(_openAmounts(isLong: true));

  @override
  Decimal openShortDisplayAmounts() => _displayAmounts(_openAmounts(isLong: false));

  /// 平仓滑杆和最大值共用扣除挂单占用后的可平数量。
  @override
  Decimal closeLongAmounts() => MSXFuturesMath.closableQuantity(longPosition);

  @override
  Decimal closeShortAmounts() => MSXFuturesMath.closableQuantity(shortPosition);
}
