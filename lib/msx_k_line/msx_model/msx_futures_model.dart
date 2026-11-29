import 'package:msx/msx_futures/msx_models/msx_futures_position_updated_time.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:k_chart/entity/order_entity.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

class MSXFuturesTrade {
  /// 成交时间
  int? time;

  /// 成交价
  String? price;

  /// 成交量
  String? amount;

  /// 方向 ASK:卖 BID：买
  String? type;

  /// 交易对
  String? symbol;

  MSXFuturesTrade({this.time, this.price, this.amount, this.type, this.symbol});

  MSXFuturesTrade.fromJson(Map<String, dynamic> json) {
    symbol = json['s']?.toString();
    time = _futuresTickerMillis(json['t']);
    price = json['p']?.toString();
    amount = json['a']?.toString();
    type = json['m']?.toString();
  }
}

class MSXFuturesKline {
  /// 开盘时间
  int? time;

  /// 开盘价
  String? open;

  /// 收盘价
  String? close;

  /// 最高价
  String? high;

  /// 最低价
  String? low;

  /// 成交量，对应接口和推送的 `a`。
  String? quantity;

  /// 成交额，对应接口和推送的 `v`。
  String? volume;

  /// 交易对
  String? symbol;

  /// 间隔
  String? interval;

  MSXFuturesKline.fromJson(Map<String, dynamic> json, {this.interval}) {
    symbol = json['s'];
    time = json['t'];
    close = json['c'];
    high = json['h'];
    low = json['l'];
    quantity = json['a'];
    volume = json['v'];
    open = json['o'];
  }
}

/// 全量深度
class MSXFuturesDepth {
  /// 最后更新记录
  int? lastUpdateId;

  /// 买盘 [price: quantity]
  Map<String, String>? bids;

  /// 卖盘 [price: quantity]
  Map<String, String>? asks;

  /// 交易对
  String? symbol;

  /// 时间
  int? timestamp;

  MSXFuturesDepth({this.lastUpdateId, this.bids, this.asks, this.symbol, this.timestamp});

  MSXFuturesDepth.fromJson(Map<String, dynamic> json) {
    lastUpdateId = json['u'];
    symbol = json['s'];
    var b = <String, String>{};
    if (json['b'] != null && json['b'] is List) {
      for (var element in json['b']) {
        if (element is List && element.length == 2) {
          b[element.first] = element.last;
        }
      }
    }
    bids = b;
    var a = <String, String>{};
    if (json['a'] != null && json['a'] is List) {
      for (var element in json['a']) {
        if (element is List && element.length == 2) {
          a[element.first] = element.last;
        }
      }
    }
    asks = a;
  }
}

/// 增量深度
class MSXFuturesDepthUpdate {
  /// 时间戳
  int? timestamp;

  /// 上次的最后一条
  // int? previousUpdateId;

  /// 最后更新记录
  int? lastUpdateId;

  /// 第一条更新记录
  int? firstUpdateId;

  /// 买盘 [price: quantity]
  Map<String, String>? bids;

  /// 卖盘 [price: quantity]
  Map<String, String>? asks;

  /// 交易对
  String? symbol;

  MSXFuturesDepthUpdate(
      {this.timestamp,
      // this.previousUpdateId,
      this.lastUpdateId,
      this.firstUpdateId,
      this.bids,
      this.asks,
      this.symbol});

  MSXFuturesDepthUpdate.fromWsJson(Map<String, dynamic> json) {
    timestamp = json['t'];
    // previousUpdateId = (json['pu'] as String).toInt();
    lastUpdateId = tryParseToInt(json['u']);
    firstUpdateId = tryParseToInt(json['fu']);
    symbol = json['s'];
    var b = <String, String>{};
    for (var element in json['b']) {
      if (element is List && element.length == 2) {
        b[element.first] = element.last;
      }
    }
    bids = b;
    var a = <String, String>{};
    for (var element in json['a']) {
      if (element is List && element.length == 2) {
        a[element.first] = element.last;
      }
    }
    asks = a;
  }
}

class MSXFuturesTicker {
  /// 交易对
  String? symbol;

  /// 价格变动百分比
  String? changeRate;

  /// 最早一笔
  String? open;

  /// 最低
  String? low;

  /// 最高
  String? high;

  /// 最后一笔
  String? close;

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  /// 时间戳
  int? timestamp;

  /// ticker 原始开盘价。时区开盘价缓存不会改这个值。
  String? rawOpen;

  /// 交易时段，如 REGULAR、CLOSED。
  String? marketSession;

  /// 供应商事件时间。没有 et 时用 ticker 时间 t。
  int? eventTime;

  MSXFuturesTicker(
      {this.symbol,
      this.timestamp,
      this.changeRate,
      this.open,
      this.low,
      this.high,
      this.close,
      this.quantity,
      this.volume}) {
    open = MSXOpenPriceManager().getFutureOpenPrice(symbol ?? '', open);
    changeRate = MSXOpenPriceManager().getFuturePriceChangeOrigin(symbol ?? '', close, changeRate);
  }

  MSXFuturesTicker.fromJson(
    Map<String, dynamic> json, {
    bool applyOpenPrice = true,
  }) {
    symbol = json['s'];
    timestamp = json['t'];
    low = json['l'];
    high = json['h'];
    close = json['c'];
    quantity = json['a'];
    volume = json['v'];
    rawOpen = json['o']?.toString();
    final session = json['ss']?.toString().trim() ?? '';
    marketSession = session.isEmpty ? null : session;
    eventTime = _futuresTickerMillis(json['et']) ?? _futuresTickerMillis(json['t']);

    // RWA 合约只查自己的今开表。普通合约在允许改写时查普通今开表，否则保留 `r`。
    final manager = MSXOpenPriceManager();
    final rate24h = json['r']?.toString();
    if (msxFuturesTickerUsesRwaOpenPrice(json)) {
      open = manager.getRwaFutureOpenPrice(symbol ?? '', json['o']?.toString());
      changeRate = manager.getRwaFuturePriceChangeOrigin(
        symbol ?? '',
        close,
        rate24h,
      );
    } else if (applyOpenPrice) {
      open = manager.getFutureOpenPrice(symbol ?? '', json['o']);
      changeRate =
          manager.getFuturePriceChangeOrigin(symbol ?? '', close, rate24h);
    } else {
      open = json['o']?.toString();
      changeRate = rate24h;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      's': symbol,
      'r': changeRate,
      'o': open,
      'l': low,
      'h': high,
      'c': close,
      'a': quantity,
      'v': volume,
      't': timestamp,
    };
  }
}

int? _futuresTickerMillis(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    if (!value.isFinite) return null;
    return value.toInt();
  }
  final text = value.toString().trim();
  if (text.isEmpty || text == 'null') {
    return null;
  }
  return int.tryParse(text);
}

enum MSXFuturesMarkIndexPriceType {
  /// 标记价格
  markPrice,

  /// 指数价格
  indexPrice,
}

class MSXFuturesMarkIndexPrice {
  /// 交易对
  String? symbol;

  /// 价格
  String? price;

  /// 时间戳
  int? timestamp;

  /// 价格类型
  MSXFuturesMarkIndexPriceType? type;

  MSXFuturesMarkIndexPrice({this.symbol, this.price, this.timestamp, this.type});

  MSXFuturesMarkIndexPrice.fromJson(Map<String, dynamic> json, {this.type}) {
    symbol = json['s'];
    price = json['p'];
    timestamp = json['t'];
  }

  Map<String, dynamic> toMap() {
    return {
      's': symbol,
      'p': price,
      't': timestamp,
    };
  }
}

class MSXFuturesFundRate {
  /// 交易对
  String? symbol;

  /// 资金费率
  String? rate;

  /// 时间戳
  int? timestamp;

  MSXFuturesFundRate({this.symbol, this.rate, this.timestamp});

  MSXFuturesFundRate.fromJson(Map<String, dynamic> json) {
    symbol = json['s'];
    rate = json['r'];
    timestamp = json['t'];
  }

  Map<String, dynamic> toMap() {
    return {
      'symbol': symbol,
      'rate': rate,
      'timestamp': timestamp,
    };
  }
}

class MSXFuturesTradeOrder {
  /// 订单id
  String? orderId;

  /// 价格
  String? price;

  /// 数量
  String? quantity;

  /// 保证金解冻数量
  String? marginUnfrozen;

  /// 时间戳
  int? timestamp;

  MSXFuturesTradeOrder({
    this.orderId,
    this.price,
    this.quantity,
    this.marginUnfrozen,
    this.timestamp,
  });

  MSXFuturesTradeOrder.fromJson(Map<String, dynamic> json) {
    orderId = json['orderId'];
    price = json['price'];
    quantity = json['quantity'];
    marginUnfrozen = json['marginUnfrozen'];
    timestamp = json['timestamp'];
  }
}

class MSXFuturesOrder {
  ///id
  String? entrustId;

  ///总手续费(自己加的字段)
  String? totalFee;

  /// 成交均价
  String? avgPrice;

  /// 是否条件全平仓
  bool? closePosition;

  /// 平仓盈亏
  String? closeProfit;

  /// 创建时间
  int? createdTime;

  /// 条件触发id
  int? entrustOrderId;

  /// 委托类型
  String? entrustType;

  /// 已成交数量
  String? executedQty;

  ///是否强平
  bool? forceClose;

  /// 订单id
  String? id;

  /// 币种方向
  String? positionSize;

  /// 接管金额
  String? nominalValue;

  /// 接管价格
  String? markPrice;

  /// 币种U
  String? coin;

  /// 杠杆倍数
  int? leverage;

  /// 占用保证金
  String? marginFrozen;

  /// 市价最优档：1：对手价；当前价；5，10，15挡
  int? marketOrderLevel;

  /// 买卖方向
  String? orderSide;

  /// 订单类型
  String? orderType;

  /// 数量
  String? origQty;

  /// 持仓方向
  String? positionSide;

  /// 委托价格
  String? price;

  /// 订单状态 NEW：新建订单（未成交）；PARTIALLY_FILLED：部分成交；FILLED：全部成交；CANCELED：用户撤销；REJECTED：下单失败；EXPIRED：已过期 USER_REVOCATION，用户撤销 ，PLATFORM_REVOCATION:拒绝 ，TRIGGERED：已触发 TRIGGERING：触发中 NOT_TRIGGERED：未触发
  String? state;

  /// 触发价格
  String? stopPrice;

  /// 交易对
  String? symbol;
  int? assetType;

  /// 有效类型
  String? timeInForce;

  /// 触发价格类型：INDEX_PRICE(指数价格)，MARK_PRICE(标记价格)，LATEST_PRICE(最新价格)
  String? triggerPriceType;
  String? delegateTriggerPriceType; // 计划委托止盈止损触发价格类

  /// 止盈触发价
  String? triggerProfitPrice;

  /// 止损触发价
  String? triggerStopPrice;

  String? profitDelegateOrderType;
  String? profitDelegateTimeInForce;
  String? profitDelegatePrice;

  String? stopDelegateOrderType;
  String? stopDelegateTimeInForce;
  String? stopDelegatePrice;

  /// 类型：ORDER(限价和市价委托)，ENTRUST(计划委托)
  String? type;

  ///挂单数量(预测合约)
  String? openOrderSize;

  /// 来源 DEFAULT:普通订单，ENTRUST:计划委托，PROFIR:止盈止损，GRID:网格，COPY_TRADE_LEADER:带单，COPY_TRADE_FOLLOWER:跟单，COPY_TRADE_LEADER_REVERSE:带单反手-平仓
  String? sourceType;

  /// 更新时间
  int? updatedTime;

  /// 是否体验金账户
  bool? welfareAccount;

  /// 平仓盈亏
  String? realizedProfit;

  /// 数量
  String? quantity;

  /// 条件订单出发ID
  String? sourceId;
  String? clientOrderId;

  MSXFuturesOrder({
    this.entrustId,
    this.totalFee,
    this.avgPrice,
    this.closePosition,
    this.closeProfit,
    this.createdTime,
    this.entrustOrderId,
    this.entrustType,
    this.executedQty,
    this.forceClose,
    this.id,
    this.positionSize,
    this.nominalValue,
    this.markPrice,
    this.coin,
    this.leverage,
    this.marginFrozen,
    this.marketOrderLevel,
    this.orderSide,
    this.orderType,
    this.origQty,
    this.positionSide,
    this.price,
    this.state,
    this.stopPrice,
    this.symbol,
    this.timeInForce,
    this.triggerPriceType,
    this.delegateTriggerPriceType,
    this.triggerProfitPrice,
    this.triggerStopPrice,
    this.profitDelegateOrderType,
    this.profitDelegateTimeInForce,
    this.profitDelegatePrice,
    this.stopDelegateOrderType,
    this.stopDelegateTimeInForce,
    this.stopDelegatePrice,
    this.type,
    this.openOrderSize,
    this.sourceType,
    this.updatedTime,
    this.welfareAccount,
    this.realizedProfit,
    this.quantity,
    this.sourceId,
    this.clientOrderId,
  });

  MSXFuturesOrder.fromJson(Map<String, dynamic> json) {
    totalFee = json['fee'];
    entrustId = json['entrustId'];
    avgPrice = json['avgPrice'];
    closePosition = json['closePosition'];
    closeProfit = json['closeProfit'];
    createdTime = json['createdTime'];
    entrustOrderId = json['entrustOrderId'];
    entrustType = json['entrustType'];
    executedQty = json['executedQty'];
    forceClose = json['forceClose'];
    id = json['id'];
    leverage = json['leverage'];
    marginFrozen = json['marginFrozen'];
    marketOrderLevel = json['marketOrderLevel'];
    orderSide = json['orderSide'];
    orderType = json['orderType'];
    origQty = json['origQty'];
    positionSide = json['positionSide'];
    price = json['price'];
    state = json['state'];
    stopPrice = json['stopPrice'];
    markPrice = json['markPrice'];
    nominalValue = json['nominalValue'];
    positionSize = json['positionSize'];
    coin = json['coin'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
    timeInForce = json['timeInForce'];
    delegateTriggerPriceType = json['delegateTriggerPriceType'];
    triggerPriceType = json['triggerPriceType'];
    triggerProfitPrice = json['triggerProfitPrice'];
    triggerStopPrice = json['triggerStopPrice'];
    profitDelegateOrderType = json['profitDelegateOrderType'];
    profitDelegateTimeInForce = json['profitDelegateTimeInForce'];
    profitDelegatePrice = json['profitDelegatePrice']?.toString();
    stopDelegateOrderType = json['stopDelegateOrderType'];
    stopDelegateTimeInForce = json['stopDelegateTimeInForce'];
    stopDelegatePrice = json['stopDelegatePrice']?.toString();
    type = json['type'];
    openOrderSize = json['openOrderSize'];
    sourceType = json['sourceType'];
    updatedTime = json['updatedTime'];
    welfareAccount = json['welfareAccount'];
    realizedProfit = json['realizedProfit'];
    quantity = json['quantity'];
    sourceId = json['sourceId'];
    clientOrderId = json['clientOrderId'];
  }

  MSXFuturesOrder.fromWsJson(Map<String, dynamic> json) {
    totalFee = json['fee'];
    entrustId = json['entrustId'];
    avgPrice = json['avgPrice'];
    closePosition = json['closePosition'];
    closeProfit = json['closeProfit'];
    createdTime = json['createdTime'];
    entrustOrderId = json['entrustOrderId'];
    entrustType = json['entrustType'];
    executedQty = json['executedQty'];
    forceClose = json['forceClose'];
    id = json['orderId'];
    leverage = json['leverage'];
    marginFrozen = json['marginFrozen'];
    marketOrderLevel = json['marketOrderLevel'];
    orderSide = json['orderSide'];
    orderType = json['orderType'];
    origQty = json['origQty'];
    positionSide = json['positionSide'];
    price = json['price'];
    state = json['state'];
    stopPrice = json['stopPrice'];
    markPrice = json['markPrice'];
    nominalValue = json['nominalValue'];
    positionSize = json['positionSize'];
    coin = json['coin'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
    timeInForce = json['timeInForce'];
    delegateTriggerPriceType = json['delegateTriggerPriceType'];
    triggerPriceType = json['triggerPriceType'];
    triggerProfitPrice = json['triggerProfitPrice'];
    triggerStopPrice = json['triggerStopPrice'];
    profitDelegateOrderType = json['profitDelegateOrderType'];
    profitDelegateTimeInForce = json['profitDelegateTimeInForce'];
    profitDelegatePrice = json['profitDelegatePrice']?.toString();
    stopDelegateOrderType = json['stopDelegateOrderType'];
    stopDelegateTimeInForce = json['stopDelegateTimeInForce'];
    stopDelegatePrice = json['stopDelegatePrice']?.toString();
    type = json['type'];
    openOrderSize = json['openOrderSize'];
    sourceType = json['sourceType'];
    updatedTime = json['updatedTime'];
    welfareAccount = json['welfareAccount'];
    realizedProfit = json['realizedProfit'];
    quantity = json['quantity'];
    sourceId = json['sourceId'];
    clientOrderId = json['clientOrderId'];
  }

  Map<String, dynamic> toMap() {
    return {
      'entrustId': entrustId,
      'totalFee': totalFee,
      'avgPrice': avgPrice,
      'closePosition': closePosition,
      'closeProfit': closeProfit,
      'createdTime': createdTime,
      'entrustOrderId': entrustOrderId,
      'entrustType': entrustType,
      'executedQty': executedQty,
      'forceClose': forceClose,
      'id': id,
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
      'price': price,
      'state': state,
      'stopPrice': stopPrice,
      'symbol': symbol,
      'assetType': assetType,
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
      'type': type,
      'openOrderSize': openOrderSize,
      'sourceType': sourceType,
      'updatedTime': updatedTime,
      'welfareAccount': welfareAccount,
      'realizedProfit': realizedProfit,
      'quantity': quantity,
      'sourceId': sourceId,
      'clientOrderId': clientOrderId,
    };
  }
}

class MSXFuturesOrderPaging {
  int? page;
  int? ps;
  int? total;
  List<MSXFuturesOrder?>? items;

  MSXFuturesOrderPaging({this.page, this.ps, this.total, this.items});

  MSXFuturesOrderPaging.fromJson(Map<String, dynamic> json) {
    page = json['page'];
    ps = json['ps'];
    total = json['total'];
    if (json['items'] != null) {
      items = <MSXFuturesOrder>[];
      json['items'].forEach((v) {
        items!.add(MSXFuturesOrder.fromJson(v));
      });
    }
  }
}

class MSXFuturesProfitOrder {
  /// 时间
  int? createdTime;

  /// 开仓均价
  String? entryPrice;

  /// 实际成交
  String? executedQty;

  /// 数量
  String? origQty;

  /// 仓位方向：LONG;SHORT
  String? positionSide;

  /// 仓位类型
  String? positionType;

  String? triggerPriceType;

  /// 杠杆倍数
  int? leverage;

  /// 委托id
  String? profitId;

  /// 订单状态 NOT_TRIGGERED：新建委托（未触发）；TRIGGERING：触发中；TRIGGERED：已触发；USER_REVOCATION：用户撤销；PLATFORM_REVOCATION：平台撤销（拒绝）；EXPIRED：已过期
  String? state;

  /// 交易对
  String? symbol;
  int? assetType;

  /// 止盈价格
  String? triggerProfitPrice;

  /// 止损价格
  String? triggerStopPrice;

  /// 逐仓保证金
  String? isolatedMargin;

  /// 持仓数量（张）
  String? positionSize;

  /// 成交均价
  String? avgPrice;

  /// 止盈委托价
  String? profitDelegatePrice;

  /// 止损委托价
  String? stopDelegatePrice;

  /// 实际触发方式：PROFIT 止盈触发,STOP 止损触发
  String? triggerPriceSide;

  /// 实际委托价格
  String? delegatePrice;

  /// 实际委托数量
  String? delegateQty;

  /// 更新时间
  int? updatedTime;

  /// 止盈委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX
  String? profitDelegateTimeInForce;

  /// 止损委托订单类型:1限价、2市价
  String? stopDelegateOrderType;

  /// 止损委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX
  String? stopDelegateTimeInForce;

  /// 订单类型：LIMIT 限价；MARKET 市价
  String? profitDelegateOrderType;

  /// 状态详情
  String? desc;

  /// 平仓类型：FIXED 固定 ALL全部
  String? closeType;

  MSXFuturesProfitOrder(
      {this.createdTime,
      this.entryPrice,
      this.executedQty,
      this.origQty,
      this.positionSide,
      this.positionType,
      this.triggerPriceType,
      this.leverage,
      this.profitId,
      this.state,
      this.symbol,
      this.triggerProfitPrice,
      this.triggerStopPrice,
      this.isolatedMargin,
      this.positionSize,
      this.avgPrice,
      this.profitDelegatePrice,
      this.stopDelegatePrice,
      this.triggerPriceSide,
      this.delegatePrice,
      this.delegateQty,
      this.updatedTime,
      this.profitDelegateTimeInForce,
      this.stopDelegateOrderType,
      this.stopDelegateTimeInForce,
      this.profitDelegateOrderType,
      this.desc,
      this.closeType});

  MSXFuturesProfitOrder.fromJson(Map<String, dynamic> json) {
    createdTime = json['createdTime'];
    entryPrice = json['entryPrice'];
    executedQty = json['executedQty'];
    origQty = json['origQty'];
    positionSide = json['positionSide'];
    profitId = json['profitId'];
    state = json['state'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
    triggerProfitPrice = json['triggerProfitPrice']?.toString();
    triggerStopPrice = json['triggerStopPrice']?.toString();
    isolatedMargin = json['isolatedMargin'];
    positionSize = json['positionSize'];
    positionType = json['positionType'];
    leverage = json['leverage'];
    triggerPriceType = json['triggerPriceType'];
    avgPrice = json['avgPrice'];
    profitDelegatePrice = json['profitDelegatePrice']?.toString();
    stopDelegatePrice = json['stopDelegatePrice']?.toString();
    triggerPriceSide = json['triggerPriceSide'];
    delegatePrice = json['delegatePrice'];
    delegateQty = json['delegateQty'];
    updatedTime = json['updatedTime'];
    profitDelegateTimeInForce = json['profitDelegateTimeInForce'];
    stopDelegateOrderType = json['stopDelegateOrderType'];
    stopDelegateTimeInForce = json['stopDelegateTimeInForce'];
    profitDelegateOrderType = json['profitDelegateOrderType'];
    desc = json['desc'];
    closeType = json['closeType'];
  }

  Map<String, dynamic> toMap() {
    return {
      'createdTime': createdTime,
      'entryPrice': entryPrice,
      'executedQty': executedQty,
      'origQty': origQty,
      'positionSide': positionSide,
      'positionType': positionType,
      'triggerPriceType': triggerPriceType,
      'leverage': leverage,
      'profitId': profitId,
      'state': state,
      'symbol': symbol,
      'assetType': assetType,
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
      'isolatedMargin': isolatedMargin,
      'positionSize': positionSize,
      'avgPrice': avgPrice,
      'profitDelegatePrice': profitDelegatePrice,
      'stopDelegatePrice': stopDelegatePrice,
      'triggerPriceSide': triggerPriceSide,
      'delegatePrice': delegatePrice,
      'delegateQty': delegateQty,
      'updatedTime': updatedTime,
      'profitDelegateTimeInForce': profitDelegateTimeInForce,
      'stopDelegateOrderType': stopDelegateOrderType,
      'stopDelegateTimeInForce': stopDelegateTimeInForce,
      'profitDelegateOrderType': profitDelegateOrderType,
      'desc': desc,
      'closeType': closeType,
    };
  }
}

class MSXFuturesBalance {
  /// 本地诊断关联号，不来自后端、不写入协议序列化。
  String? diagnosticWsTraceId;

  /// 可用余额
  String? availableBalance;

  /// 可用余额（基础值）
  String? availableBalanceBase;

  /// 可用币种
  String? coin;

  /// 1:币本位，2:U本位
  int? underlyingType;

  /// 逐仓保证金
  String? isolatedMargin;

  /// 全仓保证金
  String? crossedMargin;

  /// 订单冻结
  String? openOrderMarginFrozen;

  /// 钱包余额
  String? walletBalance;

  /// 体验金
  String? bonus;

  ///抵扣金
  String? coupon;

  /// 带单员id
  int? leaderAccountId;

  MSXFuturesBalance({
    this.availableBalance,
    this.availableBalanceBase,
    this.coin,
    this.underlyingType,
    this.isolatedMargin,
    this.crossedMargin,
    this.openOrderMarginFrozen,
    this.walletBalance,
    this.bonus,
    this.coupon,
    this.leaderAccountId,
  });

  MSXFuturesBalance.fromJson(Map<String, dynamic> json) {
    availableBalance = json['availableBalance'];
    availableBalanceBase = json['availableBalanceBase'];
    coin = json['coin'];
    underlyingType = json['underlyingType'];
    isolatedMargin = json['isolatedMargin'];
    crossedMargin = json['crossedMargin'];
    openOrderMarginFrozen = json['openOrderMarginFrozen'];
    walletBalance = json['walletBalance'];
    bonus = json['bonus'];
    coupon = json['coupon'];
    leaderAccountId = json['leaderAccountId'];
  }

  Map<String, dynamic> toMap() {
    return {
      'availableBalance': availableBalance,
      'availableBalanceBase': availableBalanceBase,
      'coin': coin,
      'underlyingType': underlyingType,
      'isolatedMargin': isolatedMargin,
      'crossedMargin': crossedMargin,
      'openOrderMarginFrozen': openOrderMarginFrozen,
      'walletBalance': walletBalance,
      'bonus': bonus,
      'coupon': coupon,
      'leaderAccountId': leaderAccountId,
    };
  }
}

class MSXFuturesPosition {
  /// 本地诊断关联号，不来自服务端、不写入协议序列化。
  String? diagnosticWsTraceId;

  /// 服务端持仓更新时间，保留原协议单位。
  int? updatedTime;

  String? contactMessage;

  /// 是否自动追加保证金
  bool? autoMargin;

  /// 平仓挂单数量
  String? closeOrderSize;

  /// 开仓均价
  String? entryPrice;

  /// 逐仓保证金,全仓保证金
  String? isolatedMargin;

  /// 杠杆倍数
  int? leverage;

  /// 持仓方向：LONG;SHORT
  String? positionSide;

  /// 持仓数量（张）
  String? positionSize;

  /// 仓位类型, ISOLATED =逐仓
  String? positionType;

  /// 已实现盈亏
  String? realizedProfit;

  /// 交易对
  String? symbol;
  int? assetType;
  int? stockType;
  String? instrumentId;

  /// 开仓订单保证金占用
  String? openOrderMarginFrozen;

  String? availableCloseSize;

  ///挂单数量(预测合约)
  String? openOrderSize;
  String? contractType;
  bool? isEffective;

  ///止盈止损id
  String? profitId;

  /// 触发价格类型 1、指数价格 2：标记价格（合理价格）；3：最新价',
  String? triggerPriceType;

  /// 止盈触发价
  String? triggerProfitPrice;

  ///止损触发价
  String? triggerStopPrice;

  ///体验金券id
  String? specId;

  /// 是不是体验金账户
  bool? welfareAccount;

  /// COIN_BASED, U_BASED
  String? underlyingType;

  String? closeProfit;
  String? totalFee;
  String? totalFundFee;

  MSXFuturesPosition(
      {this.updatedTime,
      this.contactMessage,
      this.autoMargin,
      this.closeOrderSize,
      this.entryPrice,
      this.isolatedMargin,
      this.leverage,
      this.positionSide,
      this.positionSize,
      this.positionType,
      this.realizedProfit,
      this.symbol,
      this.assetType,
      this.stockType,
      this.instrumentId,
      this.openOrderMarginFrozen,
      this.availableCloseSize,
      this.openOrderSize,
      this.contractType,
      this.isEffective,
      this.profitId,
      this.triggerPriceType,
      this.triggerProfitPrice,
      this.triggerStopPrice,
      this.specId,
      this.welfareAccount,
      this.underlyingType,
      this.totalFee,
      this.closeProfit,
      this.totalFundFee});

  MSXFuturesPosition.fromJson(Map<String, dynamic> json) {
    updatedTime = parseFuturesPositionUpdatedTime(json['updatedTime']);
    autoMargin = json['autoMargin'];
    closeOrderSize = json['closeOrderSize'];
    entryPrice = json['entryPrice'];
    isolatedMargin = json['isolatedMargin'];
    leverage = json['leverage'];
    positionSide = json['positionSide'];
    positionSize = json['positionSize'];
    positionType = json['positionType'];
    realizedProfit = json['realizedProfit'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
    stockType = int.tryParse(json['stockType']?.toString() ?? '');
    instrumentId = json['instrumentId']?.toString();
    openOrderMarginFrozen = json['openOrderMarginFrozen'];
    availableCloseSize = json['availableCloseSize'];
    openOrderSize = json['openOrderSize'];
    contractType = json['contractType'];
    profitId = json['profitId'];
    triggerPriceType = json['triggerPriceType'];
    triggerProfitPrice = json['triggerProfitPrice'].toString();
    triggerStopPrice = json['triggerStopPrice']?.toString();
    specId = json['specId'];
    welfareAccount = json['welfareAccount'];
    isEffective = (Decimal.tryParse(positionSize ?? '') ?? Decimal.zero) > Decimal.zero;
    underlyingType = json['underlyingType'];
    totalFee = json['totalFee']?.toString();
    closeProfit = json['closeProfit']?.toString();
    totalFundFee = json['totalFundFee']?.toString();
  }

  Map<String, dynamic> toMap() {
    return {
      'updatedTime': updatedTime,
      'contactMessage': contactMessage,
      'autoMargin': autoMargin,
      'closeOrderSize': closeOrderSize,
      'entryPrice': entryPrice,
      'isolatedMargin': isolatedMargin,
      'leverage': leverage,
      'positionSide': positionSide,
      'positionSize': positionSize,
      'positionType': positionType,
      'realizedProfit': realizedProfit,
      'symbol': symbol,
      'assetType': assetType,
      'stockType': stockType,
      'instrumentId': instrumentId,
      'openOrderMarginFrozen': openOrderMarginFrozen,
      'availableCloseSize': availableCloseSize,
      'openOrderSize': openOrderSize,
      'contractType': contractType,
      'isEffective': isEffective,
      'profitId': profitId,
      'triggerPriceType': triggerPriceType,
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
      'specId': specId,
      'welfareAccount': welfareAccount,
      'underlyingType': underlyingType,
      'totalFee': totalFee,
      'closeProfit': closeProfit,
      'totalFundFee': totalFundFee,
    };
  }
}

class MSXFuturesTradeInfo {
  /// 手续费
  num? fee;

  /// 手续费币种
  String? feeCoin;

  /// 订单id
  int? orderId;

  /// 成交价格
  int? price;

  /// 成交数量
  int? quantity;

  /// 交易对
  String? symbol;

  /// 时间
  int? timestamp;

  String? takerMaker;

  MSXFuturesTradeInfo.fromJson(Map<String, dynamic> json) {
    fee = json['fee'];
    feeCoin = json['feeCoin'];
    orderId = json['orderId'];
    price = json['price'];
    quantity = json['quantity'];
    symbol = json['symbol'];
    timestamp = json['timestamp'];
    takerMaker = json['takerMaker'];
  }
}

class MSXFuturesTradeInfoPaging {
  int? page;
  int? ps;
  int? total;
  List<MSXFuturesTradeInfo?>? items;

  MSXFuturesTradeInfoPaging({this.page, this.ps, this.total, this.items});

  MSXFuturesTradeInfoPaging.fromJson(Map<String, dynamic> json) {
    page = json['page'];
    ps = json['ps'];
    total = json['total'];
    if (json['items'] != null) {
      items = <MSXFuturesTradeInfo>[];
      json['items'].forEach((v) {
        items!.add(MSXFuturesTradeInfo.fromJson(v));
      });
    }
  }
}

class MSXFuturesNotify {
  String? symbol;
  String? positionType;
  String? positionSide;

  /// 持仓数量
  String? positionSize;

  /// 通知类型:  WARN：告警，即将被强平，PARTIAL：部分强平，LIQUIDATION：全部强平，ADL：自动减仓
  String? notifyType;

  MSXFuturesNotify.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    positionType = json['positionType'];
    positionSide = json['positionSide'];
    positionSize = json['positionSize'];
    notifyType = json['notifyType'];
  }
}

class MSXFuturesChartCurrentOrderEntity {
  int createdTime;

  List<CurrentOrderEntity> entity;

  MSXFuturesChartCurrentOrderEntity({
    required this.createdTime,
    required this.entity,
  });

  static MSXFuturesChartCurrentOrderEntity fromModel(
    BuildContext context,
    MSXFuturesOrderModel model, {
    required MSXFuturesEntrustTabType type,
    required MSXKlineMarketType marketType,
  }) {
    final symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: marketType, symbol: model.symbol);
    // 后台数量均为张，剩余委托也先以 Decimal 相减，再按页面单位换算一次。
    // 禁止把不足一张的原值当作币数量兜底；成本单位使用该笔订单杠杆。
    final zhang = type == MSXFuturesEntrustTabType.limit
        ? model.origQty.decimal - model.executedQty.decimal
        : model.origQty.decimal;
    final amountValue = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
      coinType: marketType,
      symbolM: symbolM,
      zhang: zhang,
      price: model.quantityDisplayPrice,
      leverage: model.leverage,
    );
    var precision = MSXFuturesDataCenter.getCountPrecision(coinType: marketType, symbolM: symbolM);
    final unit = kGlobalRef.read(futuresStateProvider(type: marketType)).unitType;
    if (unit == MSXUnitType.cont || unit == MSXUnitType.amount) {
      final valueScale = Decimal.tryParse(amountValue)?.scale ?? 0;
      if (valueScale > precision) precision = valueScale;
    }
    final amount = amountValue.quantityFormat(digits: precision);

    var entity = <CurrentOrderEntity>[];
    switch (type) {
      case MSXFuturesEntrustTabType.limit:
        String orderName = '';
        if (model.timeInForce == 'GTX') {
          orderName = context.l10n().futures_only_maker;
        } else {
          orderName = context.l10n().k_line_limit_entrust;
        }
        final price = model.price.toDoubleOrNull();

        if (price != null) {
          entity.add(CurrentOrderEntity(
              price: price,
              amount: amount,
              orderType: model.orderSide == 'BUY' ? OrderDirection.buy : OrderDirection.sell,
              orderName: orderName));
        }
        break;
      case MSXFuturesEntrustTabType.stopPL:
        if (model.triggerProfitPrice.decimal > 0.decimal) {
          final price = model.triggerProfitPrice.toDoubleOrNull();
          final orderName = model.profitDelegateOrderType == 'MARKET'
              ? context.l10n().jc_market_profit
              : context.l10n().jc_limit_profit;

          if (price != null) {
            entity.add(CurrentOrderEntity(
                price: price,
                amount: model.closeType == 'ALL' ? context.l10n().all : amount,
                orderType: model.positionSide == 'SHORT' ? OrderDirection.buy : OrderDirection.sell,
                orderName: orderName));
          }
        }
        if (model.triggerStopPrice.decimal > 0.decimal) {
          final price = model.triggerStopPrice.toDoubleOrNull();
          final orderName = model.stopDelegateOrderType == 'MARKET'
              ? context.l10n().jc_market_stop
              : context.l10n().jc_limit_loss;

          if (price != null) {
            entity.add(CurrentOrderEntity(
                price: price,
                amount: model.closeType == 'ALL' ? context.l10n().all : amount,
                orderType: model.positionSide == 'SHORT' ? OrderDirection.buy : OrderDirection.sell,
                orderName: orderName));
          }
        }
        break;
      case MSXFuturesEntrustTabType.plan:
        String orderName = '';
        if (model.entrustType == 'STOP' || model.entrustType == 'TAKE_PROFIT') {
          orderName = context.l10n().k_line_plan_limit;
        } else if (model.entrustType == 'STOP_MARKET' ||
            model.entrustType == 'TAKE_PROFIT_MARKET') {
          orderName = context.l10n().k_line_plan_market;
        }
        final price = model.stopPrice.toDoubleOrNull();

        if (price != null) {
          entity.add(CurrentOrderEntity(
              price: price,
              amount: amount,
              orderType: model.orderSide == 'BUY' ? OrderDirection.buy : OrderDirection.sell,
              orderName: orderName));
        }
        break;
      case MSXFuturesEntrustTabType.tracking:
        final orderName = context.l10n().futures_tracking;
        double? price = model.stopPrice.toDoubleOrNull();
        price ??= model.activationPrice.toDoubleOrNull();

        if (price != null) {
          entity.add(CurrentOrderEntity(
              price: price,
              amount: amount,
              orderType: model.orderSide == 'BUY' ? OrderDirection.buy : OrderDirection.sell,
              orderName: orderName));
        }
        break;
      case MSXFuturesEntrustTabType.all:
      case MSXFuturesEntrustTabType.liqEntrust:
      case MSXFuturesEntrustTabType.takeover:
      case MSXFuturesEntrustTabType.deleverage:
        break;
    }

    return MSXFuturesChartCurrentOrderEntity(createdTime: model.createdTime, entity: entity);
  }
}
