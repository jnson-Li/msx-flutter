import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';

extension MSXFuturesStopPLStateEx on MSXFuturesStopPLState {
  /// 成功下单后重置订单级止盈止损输入，保留用户选择的触发价格类型。
  MSXFuturesStopPLState resetOrderDraft() {
    return copyWith(
      isHighSettings: false,
      isEnableP: true,
      isEnableL: true,
      isBuyLong: true,
      isProfitDelegateMarket: true,
      isLossDelegateMarket: true,
      pTriggerNormalPrice: '',
      lTriggerNormalPrice: '',
      pTriggerPrice: '',
      pDelegatePrice: '',
      lTriggerPrice: '',
      lDelegatePrice: '',
      amounts: '',
    );
  }

  /// 将表单输入框的当前值一次性写回状态，确保外层提交读取到最新值。
  MSXFuturesStopPLState copyWithInputValues({
    required String pTriggerPrice,
    required String pDelegatePrice,
    required String lTriggerPrice,
    required String lDelegatePrice,
  }) {
    return copyWith(
      pTriggerPrice: pTriggerPrice,
      pDelegatePrice: pDelegatePrice,
      lTriggerPrice: lTriggerPrice,
      lDelegatePrice: lDelegatePrice,
    );
  }

  // 下单区高级止盈止损-接口参数
  Map<String, String> get orderTabParams {
    if (isHighSettings == true) {
      return fixedTabParams;
    }
    // 普通止盈止损
    if (pTriggerNormalPrice.isNullOrEmpty && lTriggerNormalPrice.isNullOrEmpty) {
      return {};
    }
    Map<String, String> params = {
      "triggerPriceType": priceType.triggerPriceType,
    };
    if (pTriggerNormalPrice.isNotNullOrEmpty) {
      params["triggerProfitPrice"] = pTriggerNormalPrice.decimal.toString();
    }
    if (lTriggerNormalPrice.isNotNullOrEmpty) {
      params["triggerStopPrice"] = lTriggerNormalPrice.decimal.toString();
    }
    return params;
  }
  
  // 全部仓位-接口参数
  Map<String, String> get allTabParams {
    Map<String, String> params = {
      "triggerPriceType": priceType.triggerPriceType,
    };
    if (isEnableP && pTriggerPrice.isNotNullOrEmpty) {
      params["triggerProfitPrice"] = pTriggerPrice.decimal.toString();
    }
    if (isEnableL && lTriggerPrice.isNotNullOrEmpty) {
      params["triggerStopPrice"] = lTriggerPrice.decimal.toString();
    }
    return params;
  }

  // 固定数量-接口参数
  Map<String, String> get fixedTabParams {
    Map<String, String> params = {};
    //止盈
    if (isEnableP && pTriggerPrice.isNotNullOrEmpty) {
      params.addAll({
        "triggerProfitPrice": pTriggerPrice.decimal.toString(),
        "profitDelegateOrderType": isProfitDelegateMarket ? "MARKET" : "LIMIT",
        "profitDelegateTimeInForce": isProfitDelegateMarket ? "IOC" : "GTC",
        if (!isProfitDelegateMarket) ...{"profitDelegatePrice": pDelegatePrice.decimal.toString(),},
      });
    }
    //止损
    if (isEnableL && lTriggerPrice.isNotNullOrEmpty) {
      params.addAll({
        "triggerStopPrice": lTriggerPrice.decimal.toString(),
        "stopDelegateOrderType": isLossDelegateMarket ? "MARKET" : "LIMIT",
        "stopDelegateTimeInForce": isLossDelegateMarket ? "IOC" : "GTC",
        if (!isLossDelegateMarket) ...{"stopDelegatePrice": lDelegatePrice.decimal.toString(),},        
      });
    }
    if (params.isNotEmpty) {
      params.addAll({
        "triggerPriceType": priceType.triggerPriceType,
      });
    }
    return params;
  }
}

// 止盈止损数据
class MSXFuturesStopPLState {
  // 是否设置了高级止盈止损数据
  bool isHighSettings = false;
  // 价格类型 MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)；INDEX_PRICE(指数价格)
  MSXJCCoinSelectedPrice priceType = MSXJCCoinSelectedPrice.NEW;
  // 是否开启止盈
  bool isEnableP = true;
  // 是否开启止损
  bool isEnableL = true;
  // 是否为买入开多
  bool isBuyLong = true;
  // 是否为止盈委托市价
  bool isProfitDelegateMarket = true;
  // 是否为止损委托市价
  bool isLossDelegateMarket = true;

  // 普通止盈价
  String pTriggerNormalPrice = "";
  // 普通止损价
  String lTriggerNormalPrice = "";

  // 止盈触发价
  String pTriggerPrice = "";
  // 止盈委托价
  String pDelegatePrice = "";
  // 止损触发价
  String lTriggerPrice = "";
  // 止损委托价
  String lDelegatePrice = "";
  // 数量
  String amounts = "";
  MSXFuturesStopPLState.init() {
    initPriceType();
  }

  void initPriceType() {
    final key  = kGlobalRef.read(mmkvPreferenceProvider).getInt(kJCCoinSelectedPrice);
    final cachePriceType = MSXJCCoinSelectedPrice.fromInt(key) ?? MSXJCCoinSelectedPrice.NEW;
    priceType = cachePriceType;
  }

  factory MSXFuturesStopPLState.initPositionM(MSXFuturesPositionModel? positionM) {
    var s = MSXFuturesStopPLState.init();
    if (positionM == null) {
      return s;
    }
    final m = positionM;
    if (m.triggerPriceType.isNotNullOrEmpty) {
      final priceType = MSXJCCoinSelectedPrice.fromType(m.triggerPriceType);
      s.priceType = priceType ?? s.priceType;
    }
    if (m.triggerProfitPrice > 0.decimal) {
      s.pTriggerPrice = m.triggerProfitPrice.toString();
    }
    if (m.triggerStopPrice > 0.decimal) {
      s.lTriggerPrice = m.triggerStopPrice.toString();
    }
    if (m.profitDelegateOrderType == "LIMIT") {
      s.isProfitDelegateMarket = false;
      s.pDelegatePrice = "${m.profitDelegatePrice}";
    }
    if (m.stopDelegateOrderType == "LIMIT") {
      s.isLossDelegateMarket = false;
      s.lDelegatePrice = "${m.stopDelegatePrice}";
    }
    s.isBuyLong = m.isLong;
    return s;
  }

  MSXFuturesStopPLState({
    required this.isHighSettings,
    required this.priceType,
    required this.isEnableP,
    required this.isEnableL,
    required this.isBuyLong,
    required this.isProfitDelegateMarket,
    required this.isLossDelegateMarket,
    required this.pTriggerNormalPrice,
    required this.lTriggerNormalPrice,
    required this.pTriggerPrice,
    required this.pDelegatePrice,
    required this.lTriggerPrice,
    required this.lDelegatePrice,
    required this.amounts,
  });

  MSXFuturesStopPLState copyWith({
    bool? isHighSettings,
    MSXJCCoinSelectedPrice? priceType,
    bool? isEnableP,
    bool? isEnableL,
    bool? isBuyLong,
    bool? isProfitDelegateMarket,
    bool? isLossDelegateMarket,
    String? pTriggerNormalPrice,
    String? lTriggerNormalPrice,
    String? pTriggerPrice,
    String? pDelegatePrice,
    String? lTriggerPrice,
    String? lDelegatePrice,
    String? amounts,
  }) {
    return MSXFuturesStopPLState(
      isHighSettings: isHighSettings ?? this.isHighSettings,
      priceType: priceType ?? this.priceType,
      isEnableP: isEnableP ?? this.isEnableP,
      isEnableL: isEnableL ?? this.isEnableL,
      isBuyLong: isBuyLong ?? this.isBuyLong,
      isProfitDelegateMarket: isProfitDelegateMarket ?? this.isProfitDelegateMarket,
      isLossDelegateMarket: isLossDelegateMarket ?? this.isLossDelegateMarket,
      pTriggerNormalPrice: pTriggerNormalPrice ?? this.pTriggerNormalPrice,
      lTriggerNormalPrice: lTriggerNormalPrice ?? this.lTriggerNormalPrice,
      pTriggerPrice: pTriggerPrice ?? this.pTriggerPrice,
      pDelegatePrice: pDelegatePrice ?? this.pDelegatePrice,
      lTriggerPrice: lTriggerPrice ?? this.lTriggerPrice,
      lDelegatePrice: lDelegatePrice ?? this.lDelegatePrice,
      amounts: amounts ?? this.amounts,
    );
  }
}
