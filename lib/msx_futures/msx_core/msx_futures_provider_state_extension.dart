import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_stopPL_valid.dart';
import 'package:msx/msx_rwa/msx_rwa_market_policy.dart';

extension MSXFuturesSateNotifierEx on MSXFuturesState {
  bool _isManualPriceOnTick(BuildContext context, String rawPrice) {
    final price = (rawPrice.removeGroupingSeparator() ?? '').decimal;
    final isValid = MSXFuturesPriceRule.isValid(
      price: price,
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
    return count > Decimal.zero;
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
    final alignedPrice = MSXFuturesPriceRule.alignUp(
      price: v.decimal,
      tickSize: symbolM.minStepPrice.decimal,
    );
    if (alignedPrice.scale > symbolM.pricePrecision) {
      return alignedPrice.toString();
    }
    return alignedPrice.formatString(digits: symbolM.pricePrecision)
            .removeGroupingSeparator() ??
        "";
  }

  // 获取杠杆倍数(传多空类型)
  BigInt getLeverage(MSXLongShortDirection longshortType) {
    // 简约模式取多仓杠杆倍数
    if (kGlobalRef.read(leverModelProvider(coinType)).isSimpleMode) {
      longshortType = MSXLongShortDirection.LONG;
    }
    final position = allPositionList.firstWhereOrNull((e) =>
        e.positionSide == longshortType.value &&
        e.symbol == symbolM.symbol &&
        e.welfareAccount == false);

    int initLever = coinType == MSXKlineMarketType.rwaFutures
        ? resolveRwaDefaultLeverage(symbolM.initLeverage)
        : symbolM.initLeverage;
    if (symbolLeverList.isNotEmpty) {
      final maxLever =
          symbolLeverList.map((e) => e.maxLeverage.toInt()).toList().max;
      if (maxLever > 0) {
        initLever = min(initLever, maxLever);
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
        kGlobalRef.read(leverModelProvider(coinType)).isSimpleMode &&
        coinType.isOpenFuture == true) {
      positionType ??= kGlobalRef.read(leverModelProvider(coinType)).positionType;
    }
    // 没有持仓数据，显示初始仓位类型
    positionType ??= symbolM.initPositionType;
    positionType = resolveDefaultFuturesPositionType(
      market: coinType,
      configuredPositionType: positionType,
    );
    final leverType = positionType == "CROSSED"
        ? MSXLeverageType.CROSS
        : MSXLeverageType.ISOLATED;
    return leverType;
  }

  // 获取最大可开和可平张数
  Decimal getMaxOpenOrCloseZhang(MSXLongShortDirection longshortType) {
    // logger.d("getMaxOpenOrCloseZhang $coinType");
    final math = getMaxOpenOrCloseMath(longshortType);
    final max = orderSide == MSXPositionDirection.OPEN
        ? longshortType.isLong
            ? math.openLongDisplayAmounts()
            : math.openShortDisplayAmounts()
        : longshortType.isLong
            ? math.closeLongAmounts()
            : math.closeShortAmounts();
    return max;
  }

  // 下单数量必须每次根据当前交易对、方向和滑杆重新计算，避免缓存旧数量。
  Decimal getZhang(MSXLongShortDirection longshortType) {
    if (sliderValue <= 0 && countInputValue.isNullOrEmpty) {
      return Decimal.zero;
    }
    return _getMathZhang(longshortType);
  }

  // 获取转化后的张数(传多空类型)
  Decimal _getMathZhang(MSXLongShortDirection longshortType) {
    final par = symbolM.tradeContractSize;
    final count = countInputValue;
    final newestPrice = latestTradeOrTickerPrice;
    final leverage = getLeverage(longshortType);

    // 滑动条数量
    if (sliderValue > 0) {
      return MSXFuturesOrderQuantity.floor(
        (getMaxOpenOrCloseZhang(longshortType) * sliderValue.decimal).shift(-2),
        minQty: symbolM.tradeMinQty.decimal,
      );
    }

    // count转为张数
    final rawZhang = MSXUnitConverter.getDecimalZhang(
      unitType: unitType,
      sideType: longshortType,
      isUBased: symbolM.isUBased,
      par: par,
      amounts: count,
      inputPrice: _orderQuantityPrice(longshortType),
      newestPrice: newestPrice,
      leverage: leverage,
    );
    // 手动币数量/张数原样换算；金额模式是系统计算，向下对齐后统一展示与提交。
    if (unitType == MSXUnitType.cont || unitType == MSXUnitType.amount) {
      return rawZhang;
    }
    return MSXFuturesOrderQuantity.floor(rawZhang, minQty: symbolM.tradeMinQty.decimal);
  }

  // 市价名义价值用最新成交价，确认回显与输入反算共用这一定价规则。
  String _orderQuantityPrice(MSXLongShortDirection direction) {
    if (orderType == MSXFuturesOrderType.MARKET &&
        unitType == MSXUnitType.nominalValue) {
      return latestTradeOrTickerPrice;
    }
    return getMathPrice(direction);
  }

  // 获取订单交易的数量(当前选中单位)
  String getFinalOrderCount(MSXLongShortDirection longshortType) {
    return getShowDecimalAmounts(getZhang(longshortType),
        isLong: longshortType.isLong, price: _orderQuantityPrice(longshortType));
  }

  // 整数张步长对应一张的币数量精度，不能被市场展示精度放宽。
  int getOrderCountPrecision() {
    if (unitType == MSXUnitType.cont) return 0;
    if (unitType == MSXUnitType.amount) return symbolM.tradeContractSize.decimal.scale;
    return MSXFuturesDataCenter.getCountPrecision(coinType: coinType, symbolM: symbolM);
  }

  // 张转为对应单位的数量
  String getShowAmounts(BigInt zhang, {required bool isLong, String? price}) {
    return getShowDecimalAmounts(zhang.decimal, isLong: isLong, price: price);
  }

  // Max 等展示场景保留小数数量，整数张调用继续走原来的入口。
  String getShowDecimalAmounts(Decimal zhang, {required bool isLong, String? price}) {
    final par = symbolM.tradeContractSize;
    // final newestPrice = latestTradeOrTickerPrice;
    final lsType = isLong ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    price ??= getMathPrice(lsType);
    final leverage = getLeverage(lsType);
    // count转为张数
    final res = MSXUnitConverter.getShowDecimalAmounts(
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
      takerFee = symbolM.tradeTakerFee.decimal;
    }
    return takerFee;
  }

  // 获取计算对象 (计算可开、保证金等)
  MSXFuturesMath getMath(MSXLongShortDirection longshortType) {
    return MSXFuturesMath.init(
      coinType: coinType,
      symbolM: symbolM,
      price: getMathPrice(longshortType).decimal,
      zhang: getZhang(longshortType),
      inputCount: Decimal.zero,
      costValueLeverage: unitType == MSXUnitType.costValue
          ? getLeverage(longshortType).decimal
          : null,
      par: symbolM.tradeContractSize.decimal,
      takerFee: getMathTakerFee(),
      balance: MSXFuturesDataCenter.tryGetAvailableBalanceRatio(
        coinType: coinType,
        symbolM: symbolM,
      ) ?? Decimal.zero.toRational(),
    );
  }

  MSXFuturesMath getMaxOpenOrCloseMath(MSXLongShortDirection longshortType) {
    final math = MSXFuturesMath.init(
      coinType: coinType,
      symbolM: symbolM,
      price: getMathPrice(longshortType).decimal,
      zhang: 0.decimal,
      inputCount: 0.decimal,
      par: symbolM.tradeContractSize.decimal,
      takerFee: getMathTakerFee(),
      balance: MSXFuturesDataCenter.tryGetAvailableBalanceRatio(
        coinType: coinType,
        symbolM: symbolM,
      ) ?? Decimal.zero.toRational(),
    );
    return math;
  }

  bool hasOpeningMargin(MSXLongShortDirection direction) =>
      getMath(direction).hasOpeningMargin(isLong: direction.isLong);

  // 获取计算价格(传多空类型)
  String getMathPrice(MSXLongShortDirection longshortType, {bool? isValid}) {
    // 平仓取最新价
    if (orderSide == MSXPositionDirection.CLOSE) {
      return latestTradeOrTickerPrice;
    }
    var inputPrice = priceInputValue.decimal;
    if (isValid == true) {
      inputPrice = MSXDecimalEx.max(latestTradeOrTickerPrice.decimal, inputPrice);
    }
    // 计算市价单价格
    bool isPlanMarket =
        (orderType == MSXFuturesOrderType.TRIGGER && isPlanMarketPrice);
    bool isMarket = (orderType == MSXFuturesOrderType.MARKET || isPlanMarket);
    final markPrice = markPriceM.p.decimal;
    if (isMarket) {
      if (longshortType == MSXLongShortDirection.LONG) {
        inputPrice = markPrice * (1.decimal + symbolM.tradeMarketTakeBound.decimal);
      } else {
        inputPrice = markPrice * (1.decimal - symbolM.tradeMarketTakeBound.decimal);
      }
    }

    final newestPrice = latestTradeOrTickerPrice;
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
    final par = symbolM.tradeContractSize.decimal;
    final price = getMathPrice(longshortType, isValid: true).decimal;
    final dividend = symbolM.isUBased ? nominalValue : nominalValue * price;
    final divisor = symbolM.isUBased ? price * par : par;
    // 名义金额只在最终张数边界取整，避免多次除法把阈值推过一张。
    var zhang = Decimal.zero;
    if (divisor != Decimal.zero) {
      final quantity = dividend / divisor;
      zhang = Decimal.fromBigInt(zhangMode == MSXRoundingMode.ceil
          ? quantity.ceil()
          : quantity.floor());
    }
    final maxF = getOrderCountPrecision();
    final count = getShowDecimalAmounts(zhang,
            price: price.toString(), isLong: longshortType.isLong)
        .decimal
        .scaleString(digits: maxF);
    return count;
  }
}

/// 数据校验
extension MSXFuturesStateValidator on MSXFuturesState {
  /// 数量校验
  bool isCountValid(BuildContext context, {bool? isBuy}) {
    if (countInputValue.isNullOrEmpty && sliderValue <= 0) {
      XCMToast.error(context.l10n().jc_enter_count);
      return false;
    }
    // 高级设置尚未选择买卖方向，允许任一方向满足数量；提交则校验实际开平方向。
    final directions = isBuy == null
        ? [MSXLongShortDirection.LONG, MSXLongShortDirection.SHORT]
        : [(orderSide.isClose ? !isBuy : isBuy)
            ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT];
    if (!directions.any((direction) => MSXFuturesOrderQuantity.isValid(
        getZhang(direction), minQty: symbolM.tradeMinQty.decimal))) {
      final quantity = getZhang(directions.first);
      final message = quantity <
              MSXFuturesOrderQuantity.minimum(symbolM.tradeMinQty.decimal)
          ? MSXFuturesQuantityText.minimumContractHint(context, symbolM)
          : MSXFuturesQuantityText.error(context, symbolM, quantity);
      XCMToast.error(message);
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
          getMaxOpenOrCloseZhang(longshortType) <= Decimal.zero) {
        XCMToast.error(context.l10n().toast_num_can_close_max_error);
        return false;
      }
    }
    // 风控阈值继续使用既有校验价格，确认页的金额按输入换算价格回显。
    final orderCount = getShowDecimalAmounts(getZhang(longshortType),
        isLong: longshortType.isLong);
    final countUnit = coinType.amountsUnit(ref: (context as WidgetRef));
    // 最小名义价值校验
    final min = getValidAmounts(
        longshortType: longshortType,
        nominalValue: symbolM.tradeMinNotional.decimal,
        zhangMode: MSXRoundingMode.ceil);
    // 后台 maxNotional 为 0 表示未配置；换算上限无效时跳过，避免误报“最多 0 ETH”。
    final configuredMaxNotional = symbolM.tradeMaxNotional.decimal;
    if (configuredMaxNotional > Decimal.zero) {
      final max = getValidAmounts(
          longshortType: longshortType,
          nominalValue: configuredMaxNotional,
          zhangMode: MSXRoundingMode.floor);

      if (MSXFuturesOrderQuantity.exceedsConfiguredMaximum(
        value: orderCount.decimal,
        maximum: max.decimal,
        configuredLimit: configuredMaxNotional,
      )) {
        final text = context
            .l10n()
            .jc_count_cannot_be_greater_than
            .format([max, countUnit]);
        XCMToast.error(text);
        return false;
      }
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
    final maximumError = maximumQuantityError(context,
        longshortType: longshortType, countUnit: countUnit);
    if (maximumError != null) {
      XCMToast.error(maximumError);
      return false;
    }
    return true;
  }

  /// 最大数量校验使用真实数量比较，显示精度不能把剩余额度截成零。
  /// 已有持仓和挂单占满风险额度时说明杠杆限制；资金不足沿用保证金提示。
  String? maximumQuantityError(BuildContext context, {
    required MSXLongShortDirection longshortType,
    required String countUnit,
  }) {
    final maxZhang = getMaxOpenOrCloseZhang(longshortType);
    if (orderSide.isClose && maxZhang <= Decimal.zero) {
      return context.l10n().toast_num_can_close_max_error;
    }
    final maxF = MSXUnitConverter.maxDisplayPrecision(
      unitType: unitType,
      symbol: symbolM,
      unitPrecision: getOrderCountPrecision(),
    );
    final mode = unitType == MSXUnitType.costValue
        ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
    final maximum = getShowDecimalAmounts(maxZhang,
        isLong: longshortType.isLong).decimal;
    var maxOpenCount = maximum.scaleString(digits: maxF, mode: mode);
    // 所有单位按最终提交张数校验，避免保证金或展示金额舍入误拦截全部平仓。
    final exceedsMaximum = getZhang(longshortType) > maxZhang;
    if (!exceedsMaximum) return null;
    if (maxZhang <= Decimal.zero || maximum <= Decimal.zero) {
      if (orderSide.isClose) return context.l10n().toast_num_can_close_max_error;
      final math = getMaxOpenOrCloseMath(longshortType);
      final riskMaximum = math.riskOpeningLimit(isLong: longshortType.isLong);
      final minimum = symbolM.tradeMinQty.decimal > Decimal.zero
          ? symbolM.tradeMinQty.decimal : Decimal.one;
      return riskMaximum != null && riskMaximum < minimum.toRational()
          ? context.l10n().leverage_max_quantity_limit
          : context.l10n().jc_cost_margin_under;
    }
    // 正数额度在金额等低精度单位下仍可能显示为零，提示保留实际小数。
    if (maxOpenCount.decimal <= Decimal.zero) maxOpenCount = maximum.toString();
    return context.l10n().jc_count_cannot_be_greater_than
        .format([maxOpenCount, countUnit]);
  }

  /// 保证金校验
  bool isCostMarginsValid(BuildContext context,
      {required bool isBuy, required MSXKlineMarketType coinType}) {
    // 平仓不校验
    if (orderSide == MSXPositionDirection.CLOSE) {
      return true;
    }
    final direction = isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    final state = kGlobalRef.read(futuresStateProvider(type: coinType));
    if (!state.hasOpeningMargin(direction)) {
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
      if (!_isManualPriceOnTick(context, triggerPriceInputValue)) {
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
    if (!_isManualPriceOnTick(context, priceInputValue)) {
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
      if (!_isManualPriceOnTick(context, activationPrice)) {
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
      priceValue = latestTradeOrTickerPrice.decimal;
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
