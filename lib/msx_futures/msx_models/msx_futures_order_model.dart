import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';

extension MSXFuturesOrderModelEx on MSXFuturesOrderModel {
  /// 历史数量按订单自身价格估值；缺少有效价格时保留未知，不查询当前行情。
  String get quantityDisplayPrice {
    for (final value in [avgPrice, price, stopPrice, delegatePrice]) {
      if (value.decimal > 0.decimal) return value;
    }
    return '';
  }

  String getSideText(BuildContext context) {
    if (orderSide == "BUY" && positionSide == "LONG") {
      //买入开多
      return context.l10n().futures_buy_open_long;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      //卖出开空
      return context.l10n().futures_sell_open_short;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      //卖出平多
      return context.l10n().futures_sell_close_long;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      //买入平空
      return context.l10n().futures_buy_close_short;
    }
    return "--";
  }

  String getSideText2(BuildContext context) {
    var sideValue = "";
    if (orderSide == "BUY" && positionSide == "LONG") {
      sideValue = context.l10n().futures_open_long;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_open_short;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      sideValue = context.l10n().futures_close_long;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_close_short;
    }
    return sideValue;
  }

  String getTypeText(BuildContext context) {
    var typeValue = "";
    if (trackId.isNotEmpty) {
      typeValue = context.l10n().futures_tracking;
    } else if (entrustType.isNotEmpty) {
      typeValue = context.l10n().futures_trigger;
    } else if (orderType == "MARKET") {
      typeValue = context.l10n().market_price;
    } else if (forceClose) {
      typeValue = context.l10n().futures_forceClose_price;
    } else {
      typeValue = context.l10n().jc_limit_price;
    }
    return typeValue;
  }

  String getTypeSideText(BuildContext context) {
    var typeValue = "";
    var sideValue = "";
    if (trackId.isNotEmpty) {
      typeValue = context.l10n().futures_tracking;
    } else if (entrustType.isNotEmpty) {
      typeValue = context.l10n().futures_trigger;
    } else if (orderType == "MARKET") {
      typeValue = context.l10n().market_price;
    } else if (forceClose) {
      typeValue = context.l10n().futures_forceClose_price;
    } else {
      typeValue = context.l10n().jc_limit_price;
    }
    if (orderSide == "BUY" && positionSide == "LONG") {
      sideValue = context.l10n().futures_open_long;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_open_short;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      sideValue = context.l10n().futures_close_long;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_close_short;
    }
    return "$typeValue/$sideValue";
  }

  String getSideValue(BuildContext context) {
    var sideValue = "";
    if (orderSide == "BUY" && positionSide == "LONG") {
      sideValue = context.l10n().futures_open_long;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_open_short;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      sideValue = context.l10n().futures_close_long;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      sideValue = context.l10n().futures_close_short;
    }
    return sideValue;
  }

  Color getSideColor(BuildContext context) {
    return orderSide == "BUY" ? context.cvColors().positive : context.cvColors().negative;
  }

  // 是否是开仓
  bool get isOpenSide {
    if (orderSide == "BUY" && positionSide == "LONG") {
      return true;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      return true;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      return false;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      return false;
    }
    return false;
  }

  // 是否移除
  bool get needRemove {
    return [
      "USER_REVOCATION",
      "CANCELED",
      "REJECTED",
      "FILLED",
      "EXPIRED",
      "TRIGGERED",
      "PLATFORM_REVOCATION"
    ].contains(state);
  }

  // 是否添加
  bool get neeAdd {
    // return ["NEW", "PARTIALLY_FILLED", "TRIGGERING", "NOT_TRIGGERED"].contains(state);
    return !needRemove;
  }

  // 是否是平仓
  bool get isCloseSide {
    if (orderSide == "BUY" && positionSide == "LONG") {
      return false;
    } else if (orderSide == "SELL" && positionSide == "SHORT") {
      return false;
    } else if (orderSide == "SELL" && positionSide == "LONG") {
      return true;
    } else if (orderSide == "BUY" && positionSide == "SHORT") {
      return true;
    }
    return false;
  }

  // 转为持仓model,便于计算
  MSXFuturesPositionModel toPostionModel() {
    var m = MSXFuturesPositionModel.init();
    m.profitId = profitId;
    m.symbol = symbol;
    m.openMargin = marginFrozen;
    m.isolatedMargin = marginFrozen;
    m.positionType = positionType;
    m.positionSide = positionSide;
    m.leverage = leverage;
    m.entryPrice = entryPrice.decimal > 0.decimal ? entryPrice : price;
    m.openOrderMarginFrozen = marginFrozen;
    m.positionSize = positionSize;
    m.origQty = origQty;
    // m.closeOrderSize = "$closeOrderSize";
    m.triggerProfitPrice = triggerProfitPrice.decimal;
    m.profitDelegateOrderType = profitDelegateOrderType;
    m.profitDelegatePrice = profitDelegatePrice.decimal;
    m.triggerStopPrice = triggerStopPrice.decimal;
    m.stopDelegateOrderType = stopDelegateOrderType;
    m.stopDelegatePrice = stopDelegatePrice.decimal;
    m.triggerPriceType = triggerPriceType;
    return m;
  }
}

class MSXFuturesOrderModel {
  factory MSXFuturesOrderModel.fromOrder(MSXFuturesOrder m) {
    return MSXFuturesOrderModel.fromMap(m.toMap());
  }
  factory MSXFuturesOrderModel.fromProfitOrder(MSXFuturesProfitOrder m) {
    return MSXFuturesOrderModel.fromMap(m.toMap());
  }

  ///id
  String profitId = "";

  ///id
  String entrustId = "";

  ///总手续费(自己加的字段)
  String totalFee = "";

  /// 订单汇总抵扣金额，详情页优先展示此字段，缺失时沿用 totalFee。
  String? totalDeductFee;

  /// 保留原抵扣字段解析；汇总金额以 totalDeductFee 为准。
  String? deductFee;
  String? deductCoin;

  /// 成交均价
  String avgPrice = "";

  /// 是否条件全平仓
  bool closePosition = false;

  /// 平仓盈亏
  String closeProfit = "";

  /// 创建时间
  int createdTime = 0;

  /// 条件触发id
  int entrustOrderId = 0;

  /// 委托类型
  String entrustType = "";

  /// 已成交数量
  String executedQty = "";

  ///是否强平
  bool forceClose = false;

  /// 订单id
  int id = 0;

  /// 订单ID
  int? orderId = 0;

  /// 币种方向
  String positionSize = "";

  /// 接管金额
  String nominalValue = "";

  /// 接管价格
  String markPrice = "";

  /// 币种U
  String coin = "";

  /// 杠杆倍数
  int leverage = 0;

  /// 占用保证金
  String marginFrozen = "";

  /// 市价最优档：1：对手价；当前价；5，10，15挡
  int marketOrderLevel = 0;

  /// 买卖方向
  String orderSide = "";

  /// 订单类型
  String orderType = "";

  /// 数量
  String origQty = "";

  /// 持仓方向
  String positionSide = "";

  /// 仓位类型
  String positionType = "";

  /// 委托价格
  String price = "";
  String entryPrice = "";

  /// 订单状态 NEW：新建订单（未成交）；PARTIALLY_FILLED：部分成交；FILLED：全部成交；CANCELED：用户撤销；REJECTED：下单失败；EXPIRED：已过期 USER_REVOCATION，用户撤销 ，PLATFORM_REVOCATION:拒绝 ，TRIGGERED：已触发 TRIGGERING：触发中 NOT_TRIGGERED：未触发
  String state = "";

  /// 触发价格
  String stopPrice = "";

  /// 交易对
  String symbol = "";
  int? assetType;

  /// 有效类型
  String timeInForce = "";

  /// 触发价格类型：INDEX_PRICE(指数价格)，MARK_PRICE(标记价格)，LATEST_PRICE(最新价格)
  String triggerPriceType = "";
  String delegateTriggerPriceType = ""; // 计划委托止盈止损触发价格类

  /// 止盈触发价
  String triggerProfitPrice = "";

  /// 止损触发价
  String triggerStopPrice = "";

  String profitDelegateOrderType = "";
  String profitDelegateTimeInForce = "";
  String profitDelegatePrice = '0';

  String stopDelegateOrderType = "";
  String stopDelegateTimeInForce = "";
  String stopDelegatePrice = '0';

  /// 平仓类型：FIXED 固定 ALL全部
  String closeType = "";

  /// 类型：ORDER(限价和市价委托)，ENTRUST(计划委托)
  String type = "";

  ///挂单数量(预测合约)
  String openOrderSize = "";

  /// 来源 DEFAULT:普通订单，ENTRUST:计划委托，PROFIR:止盈止损，GRID:网格，COPY_TRADE_LEADER:带单，COPY_TRADE_FOLLOWER:跟单，COPY_TRADE_LEADER_REVERSE:带单反手-平仓
  String sourceType = "";

  /// 更新时间
  int updatedTime = 0;

  /// 是否体验金账户
  bool welfareAccount = false;

  /// 平仓盈亏
  String realizedProfit = "";

  /// 数量
  String quantity = "";

  /// 激活价格，如果没有配置，则用当前价格为激活价格
  String activationPrice = "";

  /// 回调幅度配置 1 比例 2 固定
  String callback = "";

  /// 回调幅度配置值,大于0
  String callbackVal = "";

  /// 是否配置激活价格
  bool configActivation = false;

  /// 下单时对应类型的实时价格，激活价格和下单行情价格比较，判断激活价格的方向。
  String currentPrice = "";

  ///
  bool ordinary = false;

  /// 跟踪委托id
  String trackId = '';
  // 状态详情
  String desc = '';
  // 实际触发方式：PROFIT 止盈触发,STOP 止损触发
  String triggerPriceSide = '';
  // 实际委托价格
  String delegatePrice = '';
  // 实际委托数量
  String delegateQty = '';

  ///开仓价格
  String openPrice = "";

  //强平价格
  String liqPrice = "";

  //手续费
  String fee = "";

  /// 抵扣金
  String? couponAmount;

  /// 体验金
  String? bonusAmount;

  MSXFuturesOrderModel(
      {required this.profitId,
      required this.entrustId,
      required this.totalFee,
      this.totalDeductFee,
      this.deductFee,
      this.deductCoin,
      required this.avgPrice,
      required this.closePosition,
      required this.closeProfit,
      required this.createdTime,
      required this.entrustOrderId,
      required this.entrustType,
      required this.executedQty,
      required this.forceClose,
      required this.id,
      this.orderId,
      required this.positionSize,
      required this.nominalValue,
      required this.markPrice,
      required this.coin,
      required this.leverage,
      required this.marginFrozen,
      required this.marketOrderLevel,
      required this.orderSide,
      required this.orderType,
      required this.origQty,
      required this.positionSide,
      required this.positionType,
      required this.price,
      required this.entryPrice,
      required this.state,
      required this.stopPrice,
      required this.symbol,
      required this.timeInForce,
      required this.delegateTriggerPriceType,
      required this.triggerPriceType,
      required this.triggerProfitPrice,
      required this.triggerStopPrice,
      required this.profitDelegateOrderType,
      required this.profitDelegateTimeInForce,
      required this.profitDelegatePrice,
      required this.stopDelegateOrderType,
      required this.stopDelegateTimeInForce,
      required this.stopDelegatePrice,
      required this.closeType,
      required this.type,
      required this.openOrderSize,
      required this.sourceType,
      required this.updatedTime,
      required this.welfareAccount,
      this.assetType,
      required this.realizedProfit,
      required this.quantity,
      required this.activationPrice,
      required this.callback,
      required this.callbackVal,
      required this.configActivation,
      required this.currentPrice,
      required this.ordinary,
      required this.trackId,
      required this.desc,
      required this.triggerPriceSide,
      required this.delegatePrice,
      required this.delegateQty,
      required this.openPrice,
      required this.liqPrice,
      required this.fee,
      this.couponAmount,
      this.bonusAmount});

  factory MSXFuturesOrderModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesOrderModel(
      profitId: map['profitId'] ?? '',
      entrustId: map['entrustId'] ?? '',
      totalFee: map['totalFee'] ?? '',
      totalDeductFee: map['totalDeductFee']?.toString(),
      deductFee: map['deductFee']?.toString(),
      deductCoin: map['deductCoin']?.toString(),
      avgPrice: map['avgPrice'] ?? '',
      closePosition: map['closePosition'] ?? false,
      closeProfit: map['closeProfit'] ?? '',
      createdTime: int.tryParse('${map['createdTime']}') ?? 0,
      entrustOrderId: int.tryParse('${map['entrustOrderId']}') ?? 0,
      orderId: int.tryParse('${map['orderId']}') ?? 0,
      entrustType: map['entrustType'] ?? '',
      executedQty: map['executedQty'] ?? '',
      forceClose: map['forceClose'] ?? false,
      id: int.tryParse('${map['id']}') ?? 0,
      positionSize: map['positionSize'] ?? '',
      nominalValue: map['nominalValue'] ?? '',
      markPrice: map['markPrice'] ?? '',
      coin: map['coin'] ?? '',
      leverage: int.tryParse('${map['leverage']}') ?? 0,
      marginFrozen: map['marginFrozen'] ?? '',
      marketOrderLevel: int.tryParse('${map['marketOrderLevel']}') ?? 0,
      orderSide: map['orderSide'] ?? '',
      orderType: map['orderType'] ?? '',
      origQty: map['origQty'] ?? '',
      positionSide: map['positionSide'] ?? '',
      positionType: map['positionType'] ?? '',
      price: map['price'] ?? '',
      entryPrice: map['entryPrice'] ?? '',
      state: map['state'] ?? '',
      stopPrice: map['stopPrice'] ?? '',
      symbol: map['symbol'] ?? '',
      timeInForce: map['timeInForce'] ?? '',
      delegateTriggerPriceType: map['delegateTriggerPriceType'] ?? '',
      triggerPriceType: map['triggerPriceType'] ?? '',
      triggerProfitPrice: map['triggerProfitPrice'] ?? '',
      triggerStopPrice: map['triggerStopPrice'] ?? '',
      profitDelegateOrderType: map['profitDelegateOrderType'] ?? '',
      profitDelegateTimeInForce: map['profitDelegateTimeInForce'] ?? '',
      profitDelegatePrice: map['profitDelegatePrice']?.toString() ?? '0',
      stopDelegateOrderType: map['stopDelegateOrderType'] ?? '',
      stopDelegateTimeInForce: map['stopDelegateTimeInForce'] ?? '',
      stopDelegatePrice: map['stopDelegatePrice']?.toString() ?? '0',
      closeType: map['closeType'] ?? '',
      type: map['type'] ?? '',
      openOrderSize: map['openOrderSize'] ?? '',
      sourceType: map['sourceType'] ?? '',
      updatedTime: int.tryParse('${map['updatedTime']}') ?? 0,
      welfareAccount: map['welfareAccount'] ?? false,
      assetType: int.tryParse(map['assetType']?.toString() ?? ''),
      realizedProfit: map['realizedProfit'] ?? '',
      quantity: map['quantity'] ?? '',
      activationPrice: map['activationPrice'] ?? '',
      callback: map['callback'] ?? '',
      callbackVal: map['callbackVal'] ?? '',
      configActivation: map['configActivation'] ?? false,
      currentPrice: map['currentPrice'] ?? '',
      ordinary: map['ordinary'] ?? false,
      trackId: map['trackId'] ?? '',
      desc: map['desc'] ?? '',
      triggerPriceSide: map['triggerPriceSide'] ?? '',
      delegatePrice: map['delegatePrice'] ?? '',
      delegateQty: map['delegateQty'] ?? '',
      openPrice: map['openPrice'] ?? '',
      liqPrice: map['liqPrice'] ?? '',
      fee: map['fee'] ?? '',
      couponAmount: map['couponAmount'] ?? '',
      bonusAmount: map['bonusAmount'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'profitId': profitId,
      'entrustId': entrustId,
      'totalFee': totalFee,
      'totalDeductFee': totalDeductFee,
      'deductFee': deductFee,
      'deductCoin': deductCoin,
      'avgPrice': avgPrice,
      'closePosition': closePosition,
      'closeProfit': closeProfit,
      'createdTime': createdTime,
      'entrustOrderId': entrustOrderId,
      'entrustType': entrustType,
      'executedQty': executedQty,
      'forceClose': forceClose,
      'id': id,
      'orderId': orderId,
      'positionSize': positionSize,
      'nominalValue': nominalValue,
      'markPrice': markPrice,
      'coin': coin,
      'leverage': leverage,
      'marginFrozen': marginFrozen,
      'marketOrderLevel': marketOrderLevel,
      'orderSide': orderSide,
      'orderType': orderType,
      'origQty': origQty,
      'positionSide': positionSide,
      'positionType': positionType,
      'price': price,
      'entryPrice': entryPrice,
      'state': state,
      'stopPrice': stopPrice,
      'symbol': symbol,
      'timeInForce': timeInForce,
      'delegateTriggerPriceType': delegateTriggerPriceType,
      'triggerPriceType': triggerPriceType,
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
      'profitDelegateOrderType': profitDelegateOrderType,
      'profitDelegateTimeInForce': profitDelegateTimeInForce,
      'profitDelegatePrice': profitDelegatePrice,
      'stopDelegateOrderType': stopDelegateOrderType,
      'stopDelegateTimeInForce': stopDelegateTimeInForce,
      'stopDelegatePrice': stopDelegatePrice,
      'closeType': closeType,
      'type': type,
      'openOrderSize': openOrderSize,
      'sourceType': sourceType,
      'updatedTime': updatedTime,
      'welfareAccount': welfareAccount,
      'assetType': assetType,
      'realizedProfit': realizedProfit,
      'quantity': quantity,
      'activationPrice': activationPrice,
      'callback': callback,
      'callbackVal': callbackVal,
      'configActivation': configActivation,
      'currentPrice': currentPrice,
      'ordinary': ordinary,
      'trackId': trackId,
      'desc': desc,
      'triggerPriceSide': triggerPriceSide,
      'delegatePrice': delegatePrice,
      'delegateQty': delegateQty,
      'openPrice': openPrice,
      'liqPrice': liqPrice,
      'fee': fee,
      'couponAmount': couponAmount,
      'bonusAmount': bonusAmount,
    };
  }
}
