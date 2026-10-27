// ignore: file_names
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
/* 11.确认：按钮，校验规则：
  
  买入开多
  勾选止盈选项，必须输入止盈触发价和止盈委托价（止盈委托价在限价模式下必须输入，市价模式不可输入）。
  校验止盈触发价是否输入。未输入，点击【确认】按钮，弹出提示：请输入止盈触发价；
  校验止盈触发价是否小于等于订单委托价。小于等于订单委托价时，弹出提示：止盈触发价格需大于订单委托价格；
  校验止盈委托价是否输入。未输入，点击【确认】按钮，弹出提示：请输入止盈委托价；
  
  新增：市价委托校验
  校验止盈触发价是否大于卖一价。若小于等于卖一价，则提示：止盈触发价需大于卖一价；
  校验止损触发价是否小于卖一价。若大于等于卖一价，则提示：止损触发价需小于卖一价；
  
  勾选止损选项(同止盈, 提示换成止损)
  
  卖出开空
  勾选止盈选项，必须输入止盈触发价和止盈委托价（止盈委托价在限价模式下必须输入，市价模式不可输入）。
  校验止盈触发价是否输入。未输入，点击【确认】按钮，弹出提示：请输入止盈触发价；
  校验止盈触发价是否大于等于订单委托价。大于等于订单委托价时，弹出提示：止盈触发价格需小于订单委托价格；–限价委托校验

  新增：市价委托校验
  校验止盈触发价是否小于买一价。若大于等于买一价，则提示：止盈触发价需小于买一价；
  校验止损触发价是否大于买一价。若小于等于买一价，则提示：止损触发价需大于买一价；
  
  勾选止损选项(同止盈, 提示换成止损)

  新增：计划委托校验
  计划委托限价
  多单：
  止盈触发价格需大于订单委托价格
  止损触发价格需小于订单委托价格
  空单：
  止盈触发价格需小于订单委托价格
  止损触发价格需大于订单委托价格
  计划委托市价
  多单：
  止盈触发价格需大于计划委托单触发价格
  止损触发价格需小于计划委托单触发价格
  空单：
  止盈触发价格需小于计划委托单触发价格
  止损触发价格需大于计划委托单触发价格
*/

class MSXFuturesStopPLValid {
  // 校验止盈止损规则
  static bool validRules(
    BuildContext context, {
    required MSXKlineMarketType coinType,
    required MSXFuturesStopPLState stopPL,
    required bool isBuyLong,
    bool? isHigh,
  }) {
    // final stopPL = _stopPL;
    final ref = kGlobalRef;
    final futuresState = ref.read(futuresStateProvider(type: coinType));
    //卖一价,买一价
    final buyFirstPrice = ref.read(buyFirstPriceProvider(coinType));
    final sellFirstPrice = ref.read(sellFirstPriceProvider(coinType));
    final isMarketOrder =
        futuresState.orderType == MSXFuturesOrderType.MARKET; // 是否为市价委托
    final isPlanMarketOrder =
        futuresState.orderType == MSXFuturesOrderType.TRIGGER &&
            futuresState.isPlanMarketPrice; // 是否为计划委托市价

    final symbolM = ref.read(futuresStateProvider(type: coinType)).symbolM;
    var price = MSXFuturesDataCenter.getMathPrice(
        coinType: coinType,
        symbol: symbolM.symbol,
        priceType: stopPL.priceType);
    // 限价单/只做Maker返回输入框价格
    if (futuresState.orderType != MSXFuturesOrderType.MARKET) {
      price = futuresState.priceInputValue;
    }
    // 计划委托市价取触发价格
    if (isPlanMarketOrder) {
      price = futuresState.triggerPriceInputValue;
    }
    var isLatestPrice = false;
    // 卖一价/买一价为空时，提示最新价
    if (isMarketOrder) {
      price = stopPL.isBuyLong ? sellFirstPrice : buyFirstPrice;
      if (price.isNullOrEmpty) {
        price = futuresState.latestTradeOrTickerPrice;
        isLatestPrice = true;
      }
    }
    price = price.removeGroupingSeparator() ?? "";

    final isHighSettings = isHigh ?? stopPL.isHighSettings;
    // 校验止盈
    final pTriggerPrice = isHighSettings
        ? stopPL.pTriggerPrice.decimal
        : stopPL.pTriggerNormalPrice.decimal;

    // 校验止损
    final lTriggerPrice = isHighSettings
        ? stopPL.lTriggerPrice.decimal
        : stopPL.lTriggerNormalPrice.decimal;

    bool isManualPriceValid(String value) {
      if (value.isNullOrEmpty) return true;
      final isValid = MSXFuturesPriceRule.isValid(
        price: (value.removeGroupingSeparator() ?? '').decimal,
        tickSize: symbolM.minStepPrice.decimal,
        precision: symbolM.pricePrecision,
      );
      if (!isValid) {
        XCMToast.error(
          context.l10n().jc_price_tick_invalid.format([
            symbolM.minStepPrice.toString(),
          ]),
        );
      }
      return isValid;
    }

    // 手工止盈止损触发价和限价委托价只做合法 tick 校验，不在校验时修正用户输入。
    if (stopPL.isEnableP && pTriggerPrice > Decimal.zero) {
      final triggerValue = isHighSettings
          ? stopPL.pTriggerPrice
          : stopPL.pTriggerNormalPrice;
      if (!isManualPriceValid(triggerValue)) return false;
      if (!stopPL.isProfitDelegateMarket &&
          stopPL.pDelegatePrice.decimal > Decimal.zero &&
          !isManualPriceValid(stopPL.pDelegatePrice)) {
        return false;
      }
    }
    if (stopPL.isEnableL && lTriggerPrice > Decimal.zero) {
      final triggerValue = isHighSettings
          ? stopPL.lTriggerPrice
          : stopPL.lTriggerNormalPrice;
      if (!isManualPriceValid(triggerValue)) return false;
      if (!stopPL.isLossDelegateMarket &&
          stopPL.lDelegatePrice.decimal > Decimal.zero &&
          !isManualPriceValid(stopPL.lDelegatePrice)) {
        return false;
      }
    }

    /// 止盈止损价格如果都没有填写，则不校验
    if (pTriggerPrice <= 0.decimal && lTriggerPrice <= 0.decimal) {
      return true;
    }

    if (pTriggerPrice <= 0.decimal &&
        stopPL.pDelegatePrice.decimal > 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_profit);
      return false;
    }
    if (stopPL.isEnableP && pTriggerPrice > 0.decimal) {
      if (isBuyLong) {
        if (pTriggerPrice <= price.decimal) {
          var text = context
              .l10n()
              .trigger_profit_price_less_than_order_delegate_price;
          if (isMarketOrder) {
            text = context.l10n().futures_trigger_profit_greater_than_sell1;
          }
          if (isLatestPrice) {
            text = context.l10n().futures_profit_price_more_than_new_price;
          }
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_profit_price_greater_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      } else {
        if (pTriggerPrice >= price.decimal) {
          var text = context
              .l10n()
              .trigger_profit_price_more_than_order_delegate_price;
          if (isMarketOrder) {
            text = context.l10n().futures_trigger_profit_less_than_buy1;
          }
          if (isLatestPrice) {
            text = context.l10n().futures_profit_price_less_than_new_price;
          }
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_profit_price_less_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      }

      if (pTriggerPrice > 0.decimal &&
          stopPL.isProfitDelegateMarket == false &&
          stopPL.pDelegatePrice.decimal <= 0.decimal) {
        XCMToast.error(context.l10n().futures_toast_stop_profit);
        return false;
      }
    }
    // // 校验止损
    // final lTriggerPrice = isHighSettings ? stopPL.lTriggerPrice.decimal : stopPL.lTriggerNormalPrice.decimal;
    if (lTriggerPrice <= 0.decimal &&
        stopPL.lDelegatePrice.decimal > 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_loss);
      return false;
    }
    if (stopPL.isEnableL && lTriggerPrice > 0.decimal) {
      if (isBuyLong) {
        if (lTriggerPrice >= price.decimal) {
          var text =
              context.l10n().trigger_stop_price_more_than_order_delegate_price;
          if (isMarketOrder) {
            text = context.l10n().futures_trigger_loss_less_than_sell1;
          }
          if (isLatestPrice) {
            text = context.l10n().futures_stop_price_less_new_price;
          }
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_loss_price_less_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      } else {
        if (lTriggerPrice <= price.decimal) {
          var text =
              context.l10n().trigger_stop_price_less_than_order_delegate_price;
          if (isMarketOrder) {
            text = context.l10n().futures_trigger_loss_greater_than_buy1;
          }
          if (isLatestPrice) {
            text = context.l10n().futures_stop_price_more_new_price;
          }
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_loss_price_greater_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      }

      if (lTriggerPrice > 0.decimal &&
          stopPL.isLossDelegateMarket == false &&
          stopPL.lDelegatePrice.decimal <= 0.decimal) {
        XCMToast.error(context.l10n().futures_toast_stop_loss);
        return false;
      }
    }
    // 止盈止损都为空
    if (pTriggerPrice <= 0.decimal && lTriggerPrice <= 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_profit);
      return false;
    }
    return true;
  }
}
