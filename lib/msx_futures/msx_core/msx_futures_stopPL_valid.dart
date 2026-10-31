// ignore_for_file: file_names
import 'package:dartx/dartx.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_price_rule.dart';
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
  
  市价开仓按所选触发价格类型的当前价格校验；最新价与盘口最近成交来源一致。
  
  勾选止损选项(同止盈, 提示换成止损)
  
  卖出开空
  勾选止盈选项，必须输入止盈触发价和止盈委托价（止盈委托价在限价模式下必须输入，市价模式不可输入）。
  校验止盈触发价是否输入。未输入，点击【确认】按钮，弹出提示：请输入止盈触发价；
  校验止盈触发价是否大于等于订单委托价。大于等于订单委托价时，弹出提示：止盈触发价格需小于订单委托价格；–限价委托校验

  市价开仓按所选触发价格类型的当前价格校验；最新价与盘口最近成交来源一致。
  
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
  /// 当前触发价校验供市价开仓和持仓提交共用；缺少行情时阻止提交，避免以零比较。
  static bool validCurrentPrice(BuildContext context, {
    required MSXFuturesStopPLState stopPL,
    required bool isBuyLong,
    required String price,
    bool isHigh = true,
  }) {
    final error = currentPriceError(context.l10n(), stopPL: stopPL,
        isBuyLong: isBuyLong, price: price, isHigh: isHigh);
    if (error == null) return true;
    XCMToast.error(error);
    return false;
  }

  /// 返回可测试的校验结果；只有 UI 包装层负责弹出提示。
  static String? currentPriceError(Lt l10n, {
    required MSXFuturesStopPLState stopPL,
    required bool isBuyLong,
    required String price,
    bool isHigh = true,
  }) {
    final profit = isHigh ? stopPL.pTriggerPrice : stopPL.pTriggerNormalPrice;
    final loss = isHigh ? stopPL.lTriggerPrice : stopPL.lTriggerNormalPrice;
    for (final isProfit in [true, false]) {
      final enabled = isProfit ? stopPL.isEnableP : stopPL.isEnableL;
      final trigger = (isProfit ? profit : loss).decimal;
      if (!enabled || trigger <= Decimal.zero) continue;
      final reference = Decimal.tryParse(price);
      if (reference == null || reference <= Decimal.zero) {
        return l10n.k_line_data_loading;
      }
      if (MSXFuturesStopPLPriceRule.accepts(
        trigger: trigger, reference: reference,
        isBuyLong: isBuyLong, isProfit: isProfit,
      )) {
        continue;
      }
      final greater = isBuyLong == isProfit;
      // 触发类型决定比较价格和提示，不能用标记/指数价格校验后提示“最新价”。
      final String text;
      switch (stopPL.priceType) {
        case MSXJCCoinSelectedPrice.NEW:
          text = isProfit
              ? (greater ? l10n.futures_profit_price_more_than_new_price : l10n.futures_profit_price_less_than_new_price)
              : (greater ? l10n.futures_stop_price_more_new_price : l10n.futures_stop_price_less_new_price);
          break;
        case MSXJCCoinSelectedPrice.MARK:
          text = isProfit
              ? (greater ? l10n.trigger_profit_price_less_than_mark_price : l10n.trigger_profit_price_more_than_mark_price)
              : (greater ? l10n.trigger_stop_price_less_than_mark_price : l10n.trigger_stop_price_more_than_mark_price);
          break;
        case MSXJCCoinSelectedPrice.INDEX:
          text = isProfit
              ? (greater ? l10n.trigger_profit_price_less_than_index_price : l10n.trigger_profit_price_more_than_index_price)
              : (greater ? l10n.trigger_stop_price_less_than_index_price : l10n.trigger_stop_price_more_than_index_price);
          break;
      }
      return text;
    }
    return null;
  }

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

    // 市价开仓与持仓共用当前触发价格校验，提示必须对应实际比较的价格类型。
    // 限价和计划委托仍使用委托价/计划触发价，避免改变尚未成交订单的基准。
    if (isMarketOrder && !validCurrentPrice(
      context, stopPL: stopPL, isBuyLong: isBuyLong,
      price: price, isHigh: isHighSettings,
    )) {
      return false;
    }

    if (pTriggerPrice <= 0.decimal &&
        stopPL.pDelegatePrice.decimal > 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_profit);
      return false;
    }
    if (stopPL.isEnableP && pTriggerPrice > 0.decimal) {
      if (isBuyLong) {
        if (!isMarketOrder && pTriggerPrice <= price.decimal) {
          var text = context
              .l10n()
              .trigger_profit_price_less_than_order_delegate_price;
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_profit_price_greater_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      } else {
        if (!isMarketOrder && pTriggerPrice >= price.decimal) {
          var text = context
              .l10n()
              .trigger_profit_price_more_than_order_delegate_price;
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
        if (!isMarketOrder && lTriggerPrice >= price.decimal) {
          var text =
              context.l10n().trigger_stop_price_more_than_order_delegate_price;
          if (isPlanMarketOrder) {
            text = context
                .l10n()
                .futures_trigger_loss_price_less_than_trigger_price;
          }
          XCMToast.error(text);
          return false;
        }
      } else {
        if (!isMarketOrder && lTriggerPrice <= price.decimal) {
          var text =
              context.l10n().trigger_stop_price_less_than_order_delegate_price;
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
