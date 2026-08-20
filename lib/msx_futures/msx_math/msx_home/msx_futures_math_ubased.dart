import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';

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
  Decimal openLongAmounts() {
    // (净资产余额最大可开) = 可用/【(最新成交价【输入框中的价格】*面值 * （起始保证金率 + Taker费率）)】
    Decimal maxBalanceOpen =
        balance | (price * par * ((Decimal.one | longLever) + takerFee));
    //多仓风险档位最大可开
    Decimal maxRiskOpen = longRiskMaxValue();
    Decimal maxZhang = MSXDecimalEx.min(maxBalanceOpen, maxRiskOpen);
    maxZhang = MSXDecimalEx.max(0.decimal, maxZhang);
    return maxZhang.floor();
  }

  /// 可开空数量
  Decimal openShortAmounts() {
    // 净资产余额最大可开 = 可用/【最新成交价【max(最新成交价，输入框中的价格）】*面值*(起始保证金率 + Taker费率）】
    Decimal maxBalanceOpen =
        balance | (price * par * ((Decimal.one | shortLever) + takerFee));
    //空仓风险档位最大可开
    Decimal maxRiskOpen = shortRiskMaxValue();
    Decimal maxZhang = MSXDecimalEx.min(maxBalanceOpen, maxRiskOpen);
    maxZhang = MSXDecimalEx.max(0.decimal, maxZhang);
    return maxZhang.floor();
  }

  /// 可平多数量
  Decimal closeLongAmounts() {
    final position = longPosition;
    Decimal res = position.positionSize.decimal;
    return res;
  }

  /// 可平空数量
  Decimal closeShortAmounts() {
    final position = shortPosition;
    Decimal res = position.positionSize.decimal;
    return res;
  }

  /// 开多保证金
  Decimal openLongMargins() {
    if (unitType == MSXUnitType.costValue) {
      return inputCount;
    }
    Decimal res = price * zhang * par | longLever;
    return res;
  }

  /// 开空保证金
  Decimal openShortMargins() {
    if (unitType == MSXUnitType.costValue) {
      return inputCount;
    }
    Decimal res = price * zhang * par | shortLever;
    return res;
  }

  /// 多仓风险档位最大可开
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
