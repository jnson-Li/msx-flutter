import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_enums.dart';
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
    required super.par,
    required super.takerFee,
    required super.balance,
  });

  /// 可开多数量
  @override
  Decimal openLongAmounts() {
    return _openLongAmounts().floor();
  }

  Decimal _openLongAmounts() {
    // (净资产余额最大可开) = 可用/【(最新成交价【输入框中的价格】*面值 * （起始保证金率 + Taker费率）)】
    Decimal maxBalanceOpen =
        balance | (price * par * ((Decimal.one | longLever) + takerFee));
    //多仓风险档位最大可开
    Decimal maxRiskOpen = longRiskMaxValue();
    Decimal maxZhang = MSXDecimalEx.min(maxBalanceOpen, maxRiskOpen);
    maxZhang = MSXDecimalEx.max(0.decimal, maxZhang);
    _logOpenMaxCalculation(
      side: 'LONG',
      maxBalanceOpen: maxBalanceOpen,
      maxRiskOpen: maxRiskOpen,
      maxZhang: maxZhang,
    );
    return maxZhang;
  }

  /// 可开空数量
  @override
  Decimal openShortAmounts() {
    return _openShortAmounts().floor();
  }

  Decimal _openShortAmounts() {
    // 净资产余额最大可开 = 可用/【最新成交价【max(最新成交价，输入框中的价格）】*面值*(起始保证金率 + Taker费率）】
    Decimal maxBalanceOpen =
        balance | (price * par * ((Decimal.one | shortLever) + takerFee));
    //空仓风险档位最大可开
    Decimal maxRiskOpen = shortRiskMaxValue();
    Decimal maxZhang = MSXDecimalEx.min(maxBalanceOpen, maxRiskOpen);
    maxZhang = MSXDecimalEx.max(0.decimal, maxZhang);
    _logOpenMaxCalculation(
      side: 'SHORT',
      maxBalanceOpen: maxBalanceOpen,
      maxRiskOpen: maxRiskOpen,
      maxZhang: maxZhang,
    );
    return maxZhang;
  }

  // 每隔数秒记录一次完整公式快照，便于区分余额限制和风险档位限制。
  void _logOpenMaxCalculation({
    required String side,
    required Decimal maxBalanceOpen,
    required Decimal maxRiskOpen,
    required Decimal maxZhang,
  }) {
    final isLong = side == 'LONG';
    final position = isLong ? longPosition : shortPosition;
    final leverage = isLong ? longLever : shortLever;
    final maxNominalValue = isLong ? longLeverMaxNominal : shortLeverMaxNominal;
    final positionValue =
        position.positionSize.decimal * position.entryPrice.decimal * par;
    final frozenMargin = position.openOrderMarginFrozen.decimal;
    final orderNominalValue = frozenMargin <= Decimal.zero
        ? Decimal.zero
        : frozenMargin | ((Decimal.one | leverage) + takerFee);

    MSXFuturesOpenMaxDiagnostics.log(
      key: '${symbolM.symbol}:$side:formula',
      message: 'stage=formula type=$coinType price=$price '
          'par=$par balance=$balance leverage=$leverage takerFee=$takerFee '
          'balanceCap=$maxBalanceOpen riskCap=$maxRiskOpen selectedCap=$maxZhang '
          'maxNominal=$maxNominalValue positionSize=${position.positionSize} '
          'entryPrice=${position.entryPrice} positionValue=$positionValue '
          'openOrderMarginFrozen=$frozenMargin orderNominal=$orderNominalValue',
    );
  }

  // 部分市场面值为 1，但最小数量允许小数。Max 不能在换算前按整张取整，
  // 应按最小数量的小数位向下截断；余额不足最小数量时仍显示真实的 0。
  Decimal _displayAmounts(Decimal value) {
    final minimum = symbolM.minQty.decimal;
    final displayValue = minimum <= Decimal.zero || minimum >= Decimal.one
        ? value.floor()
        : value < minimum
            ? Decimal.zero
            : value.floor(scale: minimum.scale);
    if (displayValue != value) {
      MSXFuturesOpenMaxDiagnostics.log(
        key: '${symbolM.symbol}:display-precision',
        message: 'stage=display rawContracts=$value displayedContracts=$displayValue '
            'minQty=$minimum integerOrderRequired=true',
      );
    }
    return displayValue;
  }

  @override
  Decimal openLongDisplayAmounts() => _displayAmounts(_openLongAmounts());

  @override
  Decimal openShortDisplayAmounts() => _displayAmounts(_openShortAmounts());

  /// 平仓滑杆和最大值共用扣除挂单占用后的可平数量。
  @override
  Decimal closeLongAmounts() => MSXFuturesMath.closableQuantity(longPosition);

  @override
  Decimal closeShortAmounts() => MSXFuturesMath.closableQuantity(shortPosition);

  /// 开多保证金
  @override
  Decimal openLongMargins() {
    if (unitType == MSXUnitType.costValue) {
      return inputCount;
    }
    Decimal res = price * zhang * par | longLever;
    return res;
  }

  /// 开空保证金
  @override
  Decimal openShortMargins() {
    if (unitType == MSXUnitType.costValue) {
      return inputCount;
    }
    Decimal res = price * zhang * par | shortLever;
    return res;
  }

  /// 多仓风险档位最大可开
  @override
  Decimal longRiskMaxValue() {
    final position = longPosition;
    //最大名义价值
    Decimal? maxNominalValue = longLeverMaxNominal;
    if (maxNominalValue == null) {
      return double.maxFinite.decimal;
    }
    //持仓价值
    Decimal positionValue =
        position.positionSize.decimal * position.entryPrice.decimal * par;
    //订单占用保证金
    Decimal orderZYMargin = position.openOrderMarginFrozen.decimal;
    //订单名义价值
    Decimal orderNominalValue =
        orderZYMargin | ((Decimal.one | longLever) + takerFee);
    //多仓[DOWN]：风险档位最大可开 = (最大名义价值 - 持仓价值【多仓】 - 订单名义价值【多仓】) / (价格【输入框中的价格】* 面值)
    Decimal res =
        (maxNominalValue - positionValue - orderNominalValue) | (price * par);
    return res;
  }

  /// 空仓风险档位最大可开
  @override
  Decimal shortRiskMaxValue() {
    final position = shortPosition;
    //最大名义价值
    Decimal? maxNominalValue = shortLeverMaxNominal;
    if (maxNominalValue == null) {
      return double.maxFinite.decimal;
    }
    //持仓价值
    Decimal positionValue =
        position.positionSize.decimal * position.entryPrice.decimal * par;
    //订单占用保证金
    Decimal orderZYMargin = position.openOrderMarginFrozen.decimal;
    //订单名义价值
    Decimal orderNominalValue =
        orderZYMargin | ((Decimal.one | shortLever) + takerFee);
    //空仓[DOWN]：风险档位最大可开 = (最大名义价值 - 持仓价值【空仓】 - 订单名义价值【空仓】) / (价格【max(最新成交价, 输入框中的价格)】* 面值)
    Decimal res =
        (maxNominalValue - positionValue - orderNominalValue) | (price * par);
    return res;
  }
}
