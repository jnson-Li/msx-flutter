import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_stopPL_valid.dart';

BigInt? _cacheLongZhang = BigInt.zero;
BigInt? _cacheShortZhang = BigInt.zero;
String _keyCacheLongZhang = "_keyCacheLongZhang";
String _keyCacheShortZhang = "_keyCacheShortZhang";

extension MSXFuturesSateNotifierEx on MSXFuturesState {
  // 是否显示预估强平价格
  bool isShowLiquidatePrice() {
    if (orderSide != MSXPositionDirection.OPEN) {
      return false;
    }
    if (orderType == MSXFuturesOrderType.TRIGGER ||
        orderType == MSXFuturesOrderType.TRACKING) {
      return false;
    }
    final count = getZhang(MSXLongShortDirection.LONG);
    return count.decimal > 0.decimal;
  }

  // 计算真实可用余额
  String getRealAvailableBalance({required int scale}) {
    final res = MSXFuturesDataCenter.getRealAvailableBalance(
      coinType: coinType,
      symbolM: symbolM,
      scale: scale,
    );
    return res;
  }

  // 获取的价格输入框计算步长后的文本
  String getFinalStepPrice(String value) {
    final v = value.removeGroupingSeparator() ?? "";
    final minStepPrice = symbolM.minStepPrice.decimal;
    var price = (v.decimal | minStepPrice).ceil() * minStepPrice;
    final res = price
            .formatString(digits: symbolM.pricePrecision)
            .removeGroupingSeparator() ??
        "";
    return res;
  }

  // 获取杠杆倍数(传多空类型)
  BigInt getLeverage(MSXLongShortDirection longshortType) {
    // 简约模式取多仓杠杆倍数
    if (kGlobalRef.read(leverModelProvider).isSimpleMode) {
      longshortType = MSXLongShortDirection.LONG;
    }
    final position = allPositionList.firstWhereOrNull((e) =>
        e.positionSide == longshortType.value &&
        e.symbol == symbolM.symbol &&
        e.welfareAccount == false);

    int initLever = symbolM.initLeverage;
    if (symbolLeverList.isNotEmpty) {
      final maxLever =
          symbolLeverList.map((e) => e.maxLeverage.toInt()).toList().max;
      if (maxLever > 0) {
        initLever = min(symbolM.initLeverage, maxLever);
      }
    }
    final lever = position == null ? initLever : position.leverage;
    return lever.decimal.toBigInt();
  }

  // 获取多空杠杆类型(传多空类型)
  MSXLeverageType getLeverType(MSXLongShortDirection longshortType) {
    final position = allPositionList.firstWhereOrNull((e) =>
        e.positionSide == longshortType.value &&
        e.symbol == symbolM.symbol &&
        e.welfareAccount == false);
    String? positionType = position?.positionType;
    // 简约模式优先取持仓数据对应的类型，没有则获取杠杠模式的数据
    if (positionType == null &&
        kGlobalRef.read(leverModelProvider).isSimpleMode &&
        coinType.isOpenFuture == true) {
      positionType ??= kGlobalRef.read(leverModelProvider).positionType;
    }
    // 没有持仓数据，显示初始仓位类型
    positionType ??= symbolM.initPositionType;
    final leverType =
        positionType == "CROSSED" ? MSXLeverageType.CROSS : MSXLeverageType.ISOLATED;
    return leverType;
  }

  // 获取最大可开和可平张数
  BigInt getMaxOpenOrCloseZhang(MSXLongShortDirection longshortType) {
    // logger.d("getMaxOpenOrCloseZhang $coinType");
    final math = getMaxOpenOrCloseMath(longshortType);
    final max = orderSide == MSXPositionDirection.OPEN
        ? longshortType.isLong
            ? math.openLongAmounts()
            : math.openShortAmounts()
        : longshortType.isLong
            ? math.closeLongAmounts()
            : math.closeShortAmounts();
    return max.toBigInt();
  }

  // 优化获取计算的张数量
  BigInt getZhang(MSXLongShortDirection longshortType) {
    if (sliderValue <= 0 && countInputValue.isNullOrEmpty) {
      return BigInt.zero;
    }
    // _cacheLongZhang = _getMathZhang(MSXLongShortDirection.LONG);
    // _cacheShortZhang = _getMathZhang(MSXLongShortDirection.SHORT);
    EasyThrottle.throttle(_keyCacheLongZhang, const Duration(milliseconds: 100),
        () {
      _cacheLongZhang = _getMathZhang(MSXLongShortDirection.LONG);
    });
    EasyThrottle.throttle(
        _keyCacheShortZhang, const Duration(milliseconds: 100), () {
      _cacheShortZhang = _getMathZhang(MSXLongShortDirection.SHORT);
    });
    // 取缓存
    var zhang = longshortType.isLong ? _cacheLongZhang : _cacheShortZhang;
    if (MSXLongShortDirection.LONG == longshortType && _cacheLongZhang == null) {
      zhang = _getMathZhang(longshortType);
    }
    if (MSXLongShortDirection.SHORT == longshortType && _cacheShortZhang == null) {
      zhang = _getMathZhang(longshortType);
    }
    zhang ??= BigInt.zero;
    return zhang;
  }

  // 获取转化后的张数(传多空类型)
  BigInt _getMathZhang(MSXLongShortDirection longshortType) {
    final par = symbolM.contractSize;
    final count = countInputValue;
    final newestPrice = tickerM.c;
    final leverage = getLeverage(longshortType);

    // 滑动条数量
    if (sliderValue > 0) {
      final max = getMaxOpenOrCloseZhang(longshortType).decimal;
      var zhang = (max * sliderValue.decimal | 100.decimal);
      // 滑动条>0时，最小为1张
      if (zhang < 1.decimal) {
        zhang = 1.decimal;
      }
      return zhang.toBigInt();
    }

    // 计算张，市价&名义价值取最新价
    var finalPrice = getMathPrice(longshortType);
    if (orderType == MSXFuturesOrderType.MARKET &&
        unitType == MSXUnitType.nominalValue) {
      finalPrice = newestPrice;
    }
    // count转为张数
    final zhang = MSXUnitConverter.getZhang(
      unitType: unitType,
      sideType: longshortType,
      isUBased: symbolM.isUBased,
      par: "$par",
      amounts: count,
      inputPrice: finalPrice,
      newestPrice: newestPrice,
      leverage: leverage,
    );
    return zhang;
  }

  // 获取订单交易的数量(当前选中单位)
  String getFinalOrderCount(MSXLongShortDirection longshortType) {
    var count = countInputValue;
    if (sliderValue > 0) {
      Decimal maxCount = 0.decimal;
      // 平仓成本价值特殊处理
      if (orderSide.isClose && unitType == MSXUnitType.costValue) {
        final math = getMaxOpenOrCloseMath(longshortType);
        final position =
            longshortType.isLong ? math.longPosition : math.shortPosition;
        maxCount = position.isolatedMargin.decimal;
      } else {
        final maxZhang = getMaxOpenOrCloseZhang(longshortType);
        maxCount =
            getShowAmounts(maxZhang, isLong: longshortType.isLong).decimal;
      }

      final maxF = MSXFuturesDataCenter.getCountPrecision(
          coinType: coinType, symbolM: symbolM);
      final mode = (orderSide.isClose && unitType == MSXUnitType.costValue)
          ? MSXRoundingMode.ceil
          : MSXRoundingMode.floor;
      count = (maxCount * sliderValue.decimal | 100.decimal)
          .scaleString(digits: maxF, mode: mode);
    }
    return count;
  }

  // 张转为对应单位的数量
  String getShowAmounts(BigInt zhang, {required bool isLong, String? price}) {
    final par = symbolM.contractSize.toString();
    // final newestPrice = tickerM.c;
    final lsType = isLong ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    price ??= getMathPrice(lsType);
    final leverage = getLeverage(lsType);
    // count转为张数
    final res = MSXUnitConverter.getShowAmounts(
      unitType: unitType,
      isUBased: symbolM.isUBased,
      zhang: zhang,
      par: par,
      price: price,
      lever: leverage.toInt(),
    );
    return res;
  }

  // 获取taker费率
  Decimal getMathTakerFee() {
    var takerFee = stepRateM.takerFee.decimal;
    if (takerFee <= 0.decimal) {
      takerFee = symbolM.takerFee.decimal;
    }
    return takerFee;
  }

  // 获取计算对象 (计算可开、保证金等)
  MSXFuturesMath getMath(MSXLongShortDirection longshortType) {
    var inputCount = 0.decimal;
    if (unitType == MSXUnitType.costValue) {
      inputCount = getFinalOrderCount(longshortType).decimal;
    }
    return MSXFuturesMath.init(
      coinType: coinType,
      symbolM: symbolM,
      price: getMathPrice(longshortType).decimal,
      zhang: getZhang(longshortType).decimal,
      inputCount: inputCount, //只有成本价值用到
      par: symbolM.contractSize.decimal,
      takerFee: getMathTakerFee(),
      balance: getRealAvailableBalance(scale: 16).decimal,
    );
  }

  MSXFuturesMath getMaxOpenOrCloseMath(MSXLongShortDirection longshortType) {
    final math = MSXFuturesMath.init(
      coinType: coinType,
      symbolM: symbolM,
      price: getMathPrice(longshortType).decimal,
      zhang: 0.decimal,
      inputCount: 0.decimal,
      par: symbolM.contractSize.decimal,
      takerFee: getMathTakerFee(),
      balance: getRealAvailableBalance(scale: 16).decimal,
    );
    return math;
  }

  // 获取计算价格(传多空类型)
  String getMathPrice(MSXLongShortDirection longshortType, {bool? isValid}) {
    // 平仓取最新价
    if (orderSide == MSXPositionDirection.CLOSE) {
      return tickerM.c;
    }
    var inputPrice = priceInputValue.decimal;
    if (isValid == true) {
      inputPrice = MSXDecimalEx.max(tickerM.c.decimal, inputPrice);
    }
    // 计算市价单价格
    bool isPlanMarket =
        (orderType == MSXFuturesOrderType.TRIGGER && isPlanMarketPrice);
    bool isMarket = (orderType == MSXFuturesOrderType.MARKET || isPlanMarket);
    final markPrice = markPriceM.p.decimal;
    if (isMarket) {
      if (longshortType == MSXLongShortDirection.LONG) {
        inputPrice = markPrice * (1.decimal + symbolM.marketTakeBound.decimal);
      } else {
        inputPrice = markPrice * (1.decimal - symbolM.marketTakeBound.decimal);
      }
    }

    final newestPrice = tickerM.c;
    var price = 0.decimal;

    if (symbolM.isUBased) {
      //U本位
      if (longshortType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.max(inputPrice, 0.decimal);
      } else {
        price = MSXDecimalEx.max(inputPrice, newestPrice.decimal);
      }
    } else {
      //币本位
      if (longshortType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.min(inputPrice, newestPrice.decimal);
      } else {
        price = MSXDecimalEx.max(inputPrice, 0.decimal);
      }
    }
    return "$price";
  }

  // 获取下单校验的数量
  String getValidAmounts({
    required MSXLongShortDirection longshortType,
    required Decimal nominalValue,
    required MSXRoundingMode zhangMode,
  }) {
    final par = symbolM.contractSize.decimal;
    final price = getMathPrice(longshortType, isValid: true).decimal;
    Decimal zhangValue;
    if (symbolM.isUBased) {
      zhangValue = nominalValue | price | par;
    } else {
      zhangValue = nominalValue * price | par;
    }
    final zhang = zhangValue.scaleString(digits: 0, mode: zhangMode);
    final maxF = MSXFuturesDataCenter.getCountPrecision(
        coinType: coinType, symbolM: symbolM);
    final count = getShowAmounts(zhang.decimal.toBigInt(),
            price: price.toString(), isLong: longshortType.isLong)
        .decimal
        .scaleString(digits: maxF);
    return count;
  }
}

/// 数据校验
extension MSXFuturesStateValidator on MSXFuturesState {
  /// 数量校验
  bool isCountValid(BuildContext context) {
    if (countInputValue.isNullOrEmpty && sliderValue <= 0) {
      XCMToast.error(context.l10n().jc_enter_count);
      return false;
    }
    return true;
  }

  // 名义价值数量校验
  bool isNominalValid(BuildContext context, {required bool isBuy}) {
    MSXLongShortDirection longshortType =
        isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    if (orderSide == MSXPositionDirection.CLOSE) {
      longshortType =
          isBuy ? MSXLongShortDirection.SHORT : MSXLongShortDirection.LONG;
      // 超出可平数量
      if (sliderValue > 0 &&
          getMaxOpenOrCloseZhang(longshortType) <= BigInt.zero) {
        XCMToast.error(context.l10n().toast_num_can_close_max_error);
        return false;
      }
    }
    final orderCount = getFinalOrderCount(longshortType);
    final countUnit = coinType.amountsUnit(ref: (context as WidgetRef));
    // 最小名义价值校验
    final min = getValidAmounts(
        longshortType: longshortType,
        nominalValue: symbolM.minNotional.decimal,
        zhangMode: MSXRoundingMode.ceil);
    // 最大名义价值校验
    final max = getValidAmounts(
        longshortType: longshortType,
        nominalValue: symbolM.maxNotional.decimal,
        zhangMode: MSXRoundingMode.floor);

    // 是否大于最大名义价值数量
    if (orderCount.decimal > max.decimal) {
      var text = context
          .l10n()
          .jc_count_cannot_be_greater_than
          .format([max, countUnit]);
      XCMToast.error(text);
      return false;
    }
    // 是否低于最小名义价值数量
    if (orderSide == MSXPositionDirection.OPEN &&
        orderCount.decimal < min.decimal) {
      var text = context.l10n().toast_num_min_error.format([min, countUnit]);
      XCMToast.error(text);
      return false;
    }
    // 余额校验
    // if (balanceM.availableBalance.decimal <= 0.decimal) {
    //   final text = orderSide == MSXPositionDirection.OPEN
    //       ? context.l10n().jc_cost_margin_under
    //       : context.l10n().toast_num_can_close_max_error;
    //   XCMToast.error(text);
    //   return false;
    // }
    //是否大于最大可开数量
    final maxZhang = getMaxOpenOrCloseZhang(longshortType);
    final maxF = MSXFuturesDataCenter.getCountPrecision(
        coinType: coinType, symbolM: symbolM);
    final mode =
        unitType == MSXUnitType.costValue ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
    String maxOpenCount = getShowAmounts(maxZhang, isLong: longshortType.isLong)
        .decimal
        .scaleString(digits: maxF, mode: mode);
    // 平仓成本价值特殊处理
    if (orderSide.isClose && unitType == MSXUnitType.costValue) {
      final math = getMaxOpenOrCloseMath(longshortType);
      final position =
          longshortType.isLong ? math.longPosition : math.shortPosition;
      maxOpenCount = position.isolatedMargin.decimal
          .scaleString(digits: maxF, mode: MSXRoundingMode.ceil);
    }
    if (orderCount.decimal > maxOpenCount.decimal) {
      var text = context
          .l10n()
          .jc_count_cannot_be_greater_than
          .format([maxOpenCount.toString(), countUnit]);
      XCMToast.error(text);
      return false;
    }

    return true;
  }

  /// 保证金校验
  bool isCostMarginsValid(BuildContext context,
      {required bool isBuy, required MSXKlineMarketType coinType}) {
    // 平仓不校验
    if (orderSide == MSXPositionDirection.CLOSE) {
      return true;
    }
    // 可用余额
    final ab = getRealAvailableBalance(scale: 16).decimal;
    // 委托保证金
    final longMath = kGlobalRef
        .read(futuresStateProvider(type: coinType))
        .getMath(MSXLongShortDirection.LONG);
    final shortMath = kGlobalRef
        .read(futuresStateProvider(type: coinType))
        .getMath(MSXLongShortDirection.SHORT);
    final longCost = longMath.openLongMargins();
    final shortCost = shortMath.openShortMargins();
    // 下单时判断可用是否大于委托保证金，如果大于等于则可下单，如果小于则提示：保证金不足
    if (isBuy && longCost > ab) {
      XCMToast.error(context.l10n().jc_cost_margin_under);
      return false;
    }
    if (!isBuy && shortCost > ab) {
      XCMToast.error(context.l10n().jc_cost_margin_under);
      return false;
    }
    return true;
  }

  /// 价格校验
  bool isPriceValid(BuildContext context, {required bool isBuy}) {
    // 市价单不校验
    if (orderType == MSXFuturesOrderType.MARKET) {
      return true;
    }
    // 计划单校验触发价, 计划单市价价格不校验
    if (orderType == MSXFuturesOrderType.TRIGGER) {
      if (triggerPriceInputValue.isNullOrEmpty ||
          triggerPriceInputValue.decimal <= 0.decimal) {
        XCMToast.error(context.l10n().jc_enter_trigger_price);
        return false;
      }
      // 计划单价格为市价不校验
      if (isPlanMarketPrice) {
        return true;
      }
    }
    Decimal price = priceInputValue.decimal;
    Decimal markPrice = markPriceM.p.decimal;
    final priceUnit = symbolM.isUBased ? "USDT" : "USD";
    if (price <= 0.decimal) {
      XCMToast.error(context.l10n().jc_enter_price);
      return false;
    }
    // 平仓不校验其它
    if (orderSide == MSXPositionDirection.CLOSE) {
      return true;
    }
    // 预测合约
    if (symbolM.isPredict) {
      final max = isBuy
          ? (markPrice + symbolM.multiplierUp.decimal)
          : (markPrice - symbolM.multiplierUp.decimal);
      if (price > max) {
        final s = context.l10n().jc_price_cannot_lower_than.format([
          max.toString(),
          priceUnit,
        ]);
        XCMToast.error(s);
        return false;
      }
      if (price > symbolM.maxPrice.decimal) {
        final s = context.l10n().jc_price_cannot_higher_than.format([
          symbolM.maxPrice.toString(),
          priceUnit,
        ]);
        XCMToast.error(s);
        return false;
      }
      if (price < symbolM.minPrice.decimal) {
        final s = context.l10n().jc_price_cannot_lower_than.format([
          symbolM.minPrice.toString(),
          priceUnit,
        ]);
        XCMToast.error(s);
        return false;
      }
      return true;
    }

    // 走接口校验 (特殊账号可以修改价格限制数据)
    // if (isBuy) {
    //   // 提示优化：买入价格不能超过P1，P1=标记价格 * (1 + 买单限制)，精度与市场价格精度一致，向下取整
    //   final max = (1.decimal + symbolM.multiplierUp.decimal) * markPrice;
    //   if (price > max) {
    //     final s = context.l10n().jc_price_cannot_higher_than.format([
    //       max.formatString(digits: symbolM.pricePrecision, mode: MSXRoundingMode.floor),
    //       priceUnit,
    //     ]);
    //     XCMToast.error(s);
    //     return false;
    //   }
    // } else {
    //   // 提示优化：卖出价格不能低于P2，P2=标记价格 * (1 - 卖单限制)，精度与市场价格精度一致，向上取整
    //   final min = (1.decimal - symbolM.multiplierDown.decimal) * markPrice;
    //   if (price < min) {
    //     final s = context.l10n().jc_price_cannot_lower_than.format([
    //       min.formatString(digits: symbolM.pricePrecision, mode: MSXRoundingMode.ceil),
    //       priceUnit,
    //     ]);
    //     XCMToast.error(s);
    //     return false;
    //   }
    // }

    return true;
  }

  bool isStopPLValid(BuildContext context,
      {required bool isBuy, required MSXKlineMarketType coinType}) {
    final ref = kGlobalRef;
    // 未开启止盈止损不校验
    if (isEnabledProfitLoss == false) {
      return true;
    }
    // 平仓不校验
    if (orderSide == MSXPositionDirection.CLOSE) {
      return true;
    }
    // 跟踪委托不校验
    if (orderType == MSXFuturesOrderType.TRACKING) {
      return true;
    }
    // 计划单不校验
    // if (orderType == MSXFuturesOrderType.TRIGGER) {
    //   return true;
    // }
    final stopPL = ref.read(stopPLProvider(
        coinType: coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
    // 预测合约
    if (symbolM.isPredict) {
      if (stopPL.pTriggerPrice.decimal > 1.decimal ||
          stopPL.pTriggerPrice.decimal < 0.decimal) {
        XCMToast.error(context.l10n().jc_stop_profit_loss_price_valid);
        return false;
      }
      if (stopPL.lTriggerPrice.decimal > 1.decimal ||
          stopPL.lTriggerPrice.decimal < 0.decimal) {
        XCMToast.error(context.l10n().jc_stop_profit_loss_price_valid);
        return false;
      }
    }
    // 高级设置止盈止损数据, 在弹窗页面校验
    // if (stopPL.isHighSettings) {
    //   return true;
    // }

    final res = MSXFuturesStopPLValid.validRules(
      context,
      coinType: coinType,
      stopPL: stopPL,
      isBuyLong: isBuy,
    );
    return res;
  }

  /// 效验跟踪委托的数据
  bool trackOrderValid(BuildContext context) {
    if (orderType != MSXFuturesOrderType.TRACKING) {
      return true;
    }
    if (callbackVal.isNullOrEmpty || callbackVal.decimal == 0.decimal) {
      // 请输入比例 请输入价距
      XCMToast.error(trackType.noInputTips(context));
      return false;
    }
    final percentageValue = callbackVal.decimal * 100.decimal;
    if (trackType == MSXJCFuturesTrackType.ratio) {
      // 比例
      if (percentageValue < _minTrackCallbackRate) {
        // 回调幅度设置不能低于最小值0.1%
        XCMToast.error(context
            .l10n()
            .invalid_below_min_rate_limit
            .format(["$_minTrackCallbackRate%"]));
        return false;
      } else if (percentageValue > _maxTrackCallbackRate) {
        // 回调幅度设置不能超过最大值10%
        XCMToast.error(context
            .l10n()
            .invalid_exceed_max_rate_limit
            .format(["$_maxTrackCallbackRate%"]));
        return false;
      }
    } else if (trackType == MSXJCFuturesTrackType.distance) {
      // 价距
      if (percentageValue < _distanceMixValue) {
        // 回调率设置不能低于最新成交价的0.1%
        XCMToast.error(context
            .l10n()
            .invalid_exceed_min_price_limit
            .format(["$_minTrackCallbackRate%"]));
        return false;
      } else if (percentageValue > _distanceMaxValue) {
        // 回调幅度设置不能超过最新成交价的10%
        XCMToast.error(context
            .l10n()
            .invalid_exceed_max_price_limit
            .format(["$_maxTrackCallbackRate%"]));
        return false;
      }
    }
    if (isSelectedActivatePrice == true) {
      /// 勾选了激活价格
      if (activationPrice.decimal == 0.decimal) {
        // 请输入激活价格
        XCMToast.error(context.l10n().futures_activation_price_tips);
        return false;
      }
      if (activationPrice.decimal > 1000000.decimal) {
        // 激活价格不可大于1000000
        XCMToast.error(context.l10n().futures_activation_price_max_tips);
        return false;
      }
    }
    return true;
  }

  // 回调率最大值和最小值
  // 回调率最小值：用户设置回调率不能低于该值，默认值0.001即0.1%
  Decimal get _minTrackCallbackRate {
    late Decimal minTrackCallbackRate =
        symbolM.minTrackCallbackRate.decimal * 100.decimal;
    if (symbolM.minTrackCallbackRate.isNullOrEmpty) {
      minTrackCallbackRate = 0.1.decimal;
    }
    return minTrackCallbackRate;
  }

  // 回调率最大值：用户设置回调率不能高于该值，默认值0.1即10%
  Decimal get _maxTrackCallbackRate {
    late Decimal maxTrackCallbackRate =
        symbolM.maxTrackCallbackRate.decimal * 100.decimal;
    if (symbolM.maxTrackCallbackRate.isNullOrEmpty) {
      maxTrackCallbackRate = 10.decimal;
    }
    return maxTrackCallbackRate;
  }

  //
  Decimal get _priceValue {
    late Decimal priceValue = 0.decimal;
    if (priceType == MSXJCCoinSelectedPrice.NEW) {
      // 最新价格
      priceValue = tickerM.c.decimal;
    } else if (priceType == MSXJCCoinSelectedPrice.MARK) {
      // 标记价格
      priceValue = markPriceM.p.decimal;
    } else if (priceType == MSXJCCoinSelectedPrice.INDEX) {
      // 指数价格
      priceValue = indexPriceM.p.decimal;
    }
    return priceValue;
  }

  //
  Decimal get _distanceMixValue {
    final distanceMixValue = _priceValue * _minTrackCallbackRate;
    return distanceMixValue;
  }

  //
  Decimal get _distanceMaxValue {
    final distanceMaxValue = _priceValue * _maxTrackCallbackRate;
    return distanceMaxValue;
  }
}
