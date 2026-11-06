import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';

class MSXFuturesStopPLMath {
  final MSXStopPLType type;
  final bool isUBased;
  final bool isLong;
  final Decimal orderPrice;
  final Decimal zhang;
  final Decimal par;
  final Decimal lever;
  MSXFuturesStopPLMath({
    required this.type,
    required this.isUBased,
    required this.isLong,
    required this.orderPrice,
    required this.zhang,
    required this.par,
    required this.lever,
  });

  /// 涨跌幅只依赖参考价；盈亏另需数量与面值，收益率还需实际杠杆。
  /// 输入未就绪或反算分母为零时返回未知，真实零盈亏仍然是有效结果。
  bool get isReady => orderPrice > Decimal.zero &&
      (type == MSXStopPLType.updown ||
          (zhang > Decimal.zero && par > Decimal.zero &&
              (type != MSXStopPLType.yield || lever > Decimal.zero)));

  Decimal? _calculate(Decimal Function() operation, {bool positive = false}) {
    if (!isReady) return null;
    try {
      final result = operation();
      return positive && result <= Decimal.zero ? null : result;
    } on MSXFuturesZeroDivisorException {
      return null;
    }
  }

  Decimal? mathTriggerPrice({required Decimal typeValue}) =>
      _calculate(() => _mathTriggerPrice(typeValue: typeValue), positive: true);

  Decimal? mathTypeValue({required Decimal triggerPrice}) =>
      triggerPrice <= Decimal.zero ? null
          : _calculate(() => _mathTypeValue(triggerPrice: triggerPrice));

  // 计算触发价格
  Decimal _mathTriggerPrice({
    required Decimal typeValue,
  }) {
    switch (type) {
      case MSXStopPLType.updown:
        return MSXFuturesStopPLMath._triggerPriceFromUpdown(
          updownValue: typeValue,
          orderPrice: orderPrice,
        );
      case MSXStopPLType.pnl:
        return MSXFuturesStopPLMath._triggerPriceFromProfitLoss(
          isUBased: isUBased,
          isLong: isLong,
          profitLoss: typeValue,
          orderPrice: orderPrice,
          zhang: zhang,
          par: par,
        );
      case MSXStopPLType.yield:
        return MSXFuturesStopPLMath._triggerPriceFromYield(
          isUBased: isUBased,
          isLong: isLong,
          yield: typeValue,
          orderPrice: orderPrice,
          zhang: zhang,
          par: par,
          lever: lever,
        );
    }
  }

  // 计算对应类型值
  Decimal _mathTypeValue({
    required Decimal triggerPrice,
  }) {
    switch (type) {
      case MSXStopPLType.updown:
        return MSXFuturesStopPLMath._updownFromTriggerPrice(
          triggerPrice: triggerPrice,
          orderPrice: orderPrice,
        );
      case MSXStopPLType.pnl:
        return MSXFuturesStopPLMath._profitLossFromTriggerPrice(
          isUBased: isUBased,
          isLong: isLong,
          triggerPrice: triggerPrice,
          orderPrice: orderPrice,
          zhang: zhang,
          par: par,
        );
      case MSXStopPLType.yield:
        return MSXFuturesStopPLMath._yieldFromTriggerPrice(
          isUBased: isUBased,
          isLong: isLong,
          triggerPrice: triggerPrice,
          orderPrice: orderPrice,
          zhang: zhang,
          par: par,
          lever: lever,
        );
    }
  }

  // 涨跌幅设置止盈止损触发价
  // 多单：
  // 止盈触发价=委托价格*（1+涨幅），涨幅为正值
  // 止损触发价=委托价格*（1+跌幅），跌幅为负值
  // 空单：
  // 止盈触发价=委托价格*（1+跌幅），跌幅为负值
  // 止损触发价=委托价格*（1+涨幅），涨幅为正值
  // 计算涨跌幅
  static Decimal _updownFromTriggerPrice({
    required Decimal triggerPrice,
    required Decimal orderPrice,
  }) {
    final res = triggerPrice.divideExactOrThrow(orderPrice) - 1.decimal;
    return res * 100.decimal;
  }

  // 计算触发价格
  static Decimal _triggerPriceFromUpdown({
    required Decimal updownValue,
    required Decimal orderPrice,
  }) {
    final updownRate = updownValue.divideExactOrThrow(Decimal.fromInt(100));
    final triggerPrice = orderPrice * (1.decimal + updownRate);
    return MSXDecimalEx.max(0.decimal, triggerPrice);
  }

  // 回报率设置止盈止损触发价
  // 代币数量 = U本位：张数*单张价值；币本位张数/开仓价
  // 回报率 = 预估盈利金额/保证金
  // 保证金=U本位：张数*单张价值*开仓价/杠杆；币本位张数*单张价值/（开仓价*杠杆）
  // 多单
  // 预估盈利金额 = （止盈止损触发价 - 开仓价）*代币数量
  // 空单
  // 盈利金额 = （开仓价-止盈止损触发价）*代币数量
  // 根据触发价格计算收益率(回报率)
  static Decimal _yieldFromTriggerPrice({
    required bool isUBased,
    required bool isLong,
    required Decimal triggerPrice,
    required Decimal orderPrice,
    required Decimal zhang,
    required Decimal par,
    required Decimal lever,
  }) {
    final sign = isLong ? 1 : -1;
    if (isUBased) {
      // 代币数量
      final amounts = zhang * par;
      // 盈利金额
      final profit = (triggerPrice - orderPrice) * amounts;
      // 保证金
      final cost = (zhang * par * orderPrice).divideExactOrThrow(lever);
      final yield = profit.divideExactOrThrow(cost);
      final res =  yield * 100.decimal * sign.decimal;
      return res;
    } else {
      // 代币数量
      final amounts = zhang * par;
      // 盈利金额
      final profit = (Decimal.one.divideExactOrThrow(orderPrice) - Decimal.one.divideExactOrThrow(triggerPrice)) * amounts;
      // 保证金
      final cost = (zhang * par).divideExactOrThrow(orderPrice).divideExactOrThrow(lever);
      final yield = profit.divideExactOrThrow(cost);
      final res = yield * 100.decimal * sign.decimal;
      return res;
    }
  }

  // 根据收益率(回报率)计算触发价格
  static Decimal _triggerPriceFromYield({
    required bool isUBased,
    required bool isLong,
    required Decimal yield,
    required Decimal orderPrice,
    required Decimal zhang,
    required Decimal par,
    required Decimal lever,
  }) {
    if (isUBased) {
      // 代币数量
      final amounts = zhang * par;
      // 保证金
      final cost = (zhang * par * orderPrice).divideExactOrThrow(lever);
      // 盈利金额
      final profit = yield.divideExactOrThrow(Decimal.fromInt(100)) * cost;
      var triggerPrice = 0.decimal;
      if (isLong) {
        triggerPrice = profit.divideExactOrThrow(amounts) + orderPrice;
      } else {
        triggerPrice = orderPrice - profit.divideExactOrThrow(amounts);
      }
      return triggerPrice;
    } else {
      // 代币数量
      final amounts = zhang * par;
      // 保证金
      final cost = (zhang * par).divideExactOrThrow(orderPrice).divideExactOrThrow(lever);
      // 盈利金额
      final profit = yield.divideExactOrThrow(Decimal.fromInt(100)) * cost;
      var triggerPrice = 0.decimal;
      if (isLong) {
        triggerPrice = Decimal.one.divideExactOrThrow(Decimal.one.divideExactOrThrow(orderPrice) - profit.divideExactOrThrow(amounts));
      } else {
        triggerPrice = Decimal.one.divideExactOrThrow(Decimal.one.divideExactOrThrow(orderPrice) + profit.divideExactOrThrow(amounts));
      }
      return MSXDecimalEx.max(0.decimal, triggerPrice);
    }
  }

  // 盈亏金额设置止盈止损触发价
  // U本位：
  // 多单：盈亏金额(USDT) = （触发价-开仓价）*张数*单张价值，
  //      止盈/止损触发价 = 开仓价+盈亏金额/(张数*单张价值)；盈利时盈亏金额为正值，亏损时盈利金额为负值
  // 空单：盈亏金额(USDT) = （开仓价-触发价）*张数*单张价值，
  //      止盈/止损触发价 = 开仓价-盈亏金额/(张数*单张价值)；盈利时盈亏金额为正值，亏损时盈亏金额为负值

  // 币本位：
  // 张数*单张价值/开仓价 = 开仓代币数量
  // 多单：盈亏金额（代币数量） = [（触发价-开仓价）*张数*单张价值/开仓价]/触发价，
  //      止盈/止损触发价 = 开仓价/（1-盈亏金额*开仓价/(张数*单张价值)），盈亏金额为盈亏代币的数量，盈利时盈亏金额为正值，亏损时盈亏金额为负值

  // 空单：盈亏金额（代币数量） = [（开仓价-触发价）*张数*单张价值/开仓价]/触发价，
  //      止盈/止损触发价 = 开仓价/（1+盈亏金额*开仓价/(张数*单张价值))
  // 根据触发价格计算盈亏金额
  static Decimal _profitLossFromTriggerPrice({
    required bool isUBased,
    required bool isLong,
    required Decimal triggerPrice,
    required Decimal orderPrice,
    required Decimal zhang,
    required Decimal par,
  }) {
    final sign = isLong ? 1 : -1;
    var profitLoss = 0.decimal;
    if (isUBased) {
      profitLoss = (triggerPrice - orderPrice) * zhang * par;
    } else {
      profitLoss = (Decimal.one.divideExactOrThrow(orderPrice) - Decimal.one.divideExactOrThrow(triggerPrice)) * zhang * par;
    }
    final res = profitLoss * sign.decimal;
    return res;
  }

  static Decimal _triggerPriceFromProfitLoss({
    required bool isUBased,
    required bool isLong,
    required Decimal profitLoss,
    required Decimal orderPrice,
    required Decimal zhang,
    required Decimal par,
  }) {
    final sign = isLong ? 1 : -1;
    var triggerPrice = 0.decimal;
    if (isUBased) {
      triggerPrice = orderPrice + (profitLoss * sign.decimal).divideExactOrThrow(zhang).divideExactOrThrow(par);
    } else {
      triggerPrice = (zhang * par).divideExactOrThrow((zhang * par).divideExactOrThrow(orderPrice) - profitLoss * sign.decimal);
    }
    return MSXDecimalEx.max(0.decimal, triggerPrice);
  }
}
