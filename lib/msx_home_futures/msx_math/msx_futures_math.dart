
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

class MSXJCFuturesMath {
  MSXKlineMarketType coinType = MSXKlineMarketType.uType;

  MSXJCFuturesMath({
    required this.coinType,
  });

  /// 预估保证金
  Decimal estimateMargins({
    required Decimal price,
    required Decimal zhang,
    required Decimal contractSize,
    required Decimal leverage,
  }) {
    // price * zhang * par | shortLever;
    if (coinType.isUBased) {
      return price * zhang * contractSize | leverage;
    }
    // zhang * par | price | shortLever;
    return zhang * contractSize | price | leverage;
  }

  // 涨跌幅
  Decimal getChgValue({
    //
    required bool isLong,
    // 价格
    required Decimal mathPrice,
    // 输入的触发价
    required Decimal triggerPrice,
  }) {
    Decimal res = 0.decimal;
    if (isLong) {
      // 多-涨 = (触发价-价格) / 价格
      res = (triggerPrice - mathPrice) * 100.decimal | mathPrice;
    } else {
      // 空-跌 = (触发价-价格) / 价格
      res = (mathPrice - triggerPrice) * 100.decimal | mathPrice;
    }
    return res;
  }

  // 获取触发价
  Decimal getTriggerPrice({
    //
    required bool isLong,
    // 价格
    required Decimal mathPrice,
    // 涨跌幅
    required Decimal chgValue,
  }) {
    Decimal res = 0.decimal;
    if (isLong) {
      // 触发价 = 价格*（1+涨幅）
      res = mathPrice * (1.decimal + (chgValue | 100.decimal));
    } else {
      // 触发价 = 价格*（1+跌幅）
      res = mathPrice * (1.decimal + (chgValue | 100.decimal));
    }
    return res;
  }

  // 获取盘口显示行数
  // int getOrderbookShowCount({
  //   required bool isShowForbid,
  //   required bool isShowValidCoupons,
  //   required MSXJCDepthChooseType depthChoose,
  // }) {
  //   late int count = 0;
  //   //
  //   // final stopPL = ref.read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
  //   //
  //   final ref = kGlobalRef;
  //   final MSXPositionDirection orderSide = ref.read(futuresStateProvider(type: coinType)).orderSide;
  //   final orderType = ref.read(futuresStateProvider(type: coinType)).orderType;
  //   // 是否设置了高级止盈止损数据
  //   // final isHighSettings = stopPL.isHighSettings;
  //   // 是否开启止盈
  //   // final isEnableP = stopPL.isEnableP;
  //   // 是否开启止损
  //   // final isEnableL = stopPL.isEnableL;
  //   ///
  //   bool isSelectedActivatePrice = ref.read(futuresStateProvider(type: coinType)).isSelectedActivatePrice;
  //   /// 是否选择了止盈止损
  //   bool isSelectedTpSl = ref.read(futuresStateProvider(type: coinType)).isEnabledProfitLoss;
  //   /// 是否显示预估强平价格
  //   bool isShowLiquidatePrice = ref.read(futuresStateProvider(type: coinType)).isShowLiquidatePrice();

  //   if (orderSide == MSXPositionDirection.OPEN) {
  //     if (orderType == MSXFuturesOrderType.TRACKING) {
  //       count = isSelectedActivatePrice ? 10 : 9;
  //     } else {
  //       count = isSelectedTpSl ? 9 : 8;
  //     }
  //   } else {
  //     if (orderType == MSXFuturesOrderType.LIMIT) {
  //       count = 6;
  //     } else if (orderType == MSXFuturesOrderType.MARKET) {
  //       count = 5;
  //     } else if (orderType == MSXFuturesOrderType.TRIGGER) {
  //       count = 7;
  //     }  else if (orderType == MSXFuturesOrderType.TRACKING) {
  //       count = isSelectedActivatePrice ? 8 : 7;
  //     } else {
  //       count = 6;
  //     }
  //   }
  //   if (isShowForbid) {
  //     count += 1;
  //   }
  //   if (isShowValidCoupons) {
  //     count += 2;
  //   }
  //   if (isShowLiquidatePrice) {
  //     count += 1;
  //   }
  //   if (depthChoose != MSXJCDepthChooseType.defaultText) {
  //     count = count * 2;
  //   }
  //   return count;
  // }
}
