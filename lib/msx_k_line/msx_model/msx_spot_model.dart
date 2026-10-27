import 'dart:core';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

class MSXSpotBalance {
  /// 发生时间
  int? time;

  /// 币种
  String? currency;

  /// 余额
  String? balance;

  /// 帐户 id
  int? accountId;

  /// 冻结
  String? frozen;

  /// 业务类型 SPOT：现货 LEVER：杠杆
  MSXBizType? bizType;

  /// 私有 WS 原始业务分栏；RWA_SPOT 与 SPOT 使用相同的页面业务类型。
  String? balanceCategory;

  /// 市场（杠杆市场专用）
  String? symbol;

  /// 可用 = 余额 - 冻结
  double? available;

  MSXSpotBalance({this.time,
    this.currency,
    this.balance,
    this.accountId,
    this.frozen,
    this.bizType,
    this.balanceCategory,
    this.symbol,
    this.available});

  MSXSpotBalance.fromJson(Map<String, dynamic> json) {
    time = json['t'];
    currency = json['c'];
    balance = json['b'];
    accountId = json['a'];
    frozen = json['f'];
    balanceCategory = json['z'] as String?;
    bizType = balanceCategory == 'RWA_SPOT'
        ? MSXBizType.spot
        : MSXBizType.fromString(balanceCategory);
    symbol = json['s'];
    Decimal b = Decimal.tryParse(balance ?? '0') ?? Decimal.zero;
    Decimal f = Decimal.tryParse(frozen ?? '0') ?? Decimal.zero;
    available = (b - f).toDouble();
  }
}

class MSXSpotTrade {
  /// 成交时间
  int? time;

  /// 成交价
  String? price;

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  /// 方向
  bool? buyerMaker;

  /// 交易对
  String? symbol;

  ///股票专用 方向,0默认方向 1买入 2卖出
  int? direction;

  MSXSpotTrade({this.time,
    this.price,
    this.quantity,
    this.volume,
    this.buyerMaker,
    this.direction,
    this.symbol});

  MSXSpotTrade.fromWsJson(Map<String, dynamic> json) {
    symbol = json['s'];
    time = json['t'];
    price = json['p'];
    quantity = json['q'];
    buyerMaker = json['b'];
    direction = json['d'];
  }

  MSXSpotTrade.fromJson(Map<String, dynamic> json, {required String this.symbol}) {
    time = json['t'];
    price = json['p'];
    quantity = json['q'];
    volume = json['v'];
    buyerMaker = json['b'];
    direction = json['d'];
  }
}

class MSXSpotKline {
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

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  /// 交易对
  String? symbol;

  /// 间隔
  String? interval;

  MSXSpotKline({this.time,
    this.open,
    this.close,
    this.high,
    this.low,
    this.quantity,
    this.volume,
    this.symbol,
    this.interval});

  MSXSpotKline.fromWsJson(Map<String, dynamic> json) {
    symbol = json['s'];
    time = json['t'];
    interval = json['i'];
    close = json['c'];
    high = json['h'];
    low = json['l'];
    quantity = json['q'];
    volume = json['v'];
    open = json['o'];
  }

  MSXSpotKline.fromJson(Map<String, dynamic> json, {this.symbol, this.interval}) {
    time = json['t'];
    close = json['c'];
    high = json['h'];
    low = json['l'];
    quantity = json['q'];
    volume = json['v'];
    open = json['o'];
  }
}


class MSXSpotDepth {
  /// 时间戳
  int? timestamp;

  /// 最后更新记录
  int? lastUpdateId;

  /// 买盘 [price: quantity]
  Map<String, String>? bids;

  /// 卖盘 [price: quantity]
  Map<String, String>? asks;

  /// 第一数据更新记录（ws 使用）
  int? firstUpdateId;

  /// 交易对
  String? symbol;

  ///
  MSXSpotDepth({this.timestamp,
    this.lastUpdateId,
    this.bids,
    this.asks,
    this.firstUpdateId,
    this.symbol,});

  MSXSpotDepth.fromWsJson(Map<String, dynamic> json) {
    timestamp = json['t'];
    lastUpdateId = json['i'];
    firstUpdateId = json['fi'];
    symbol = json['s'];
    var b = <String, String>{};
    if (json.containsKey('b')) {
      for (var element in json['b']) {
        if (element is List && element.length == 2) {
          b[element.first] = element.last;
        }
      }
    }
    bids = b;
    var a = <String, String>{};
    if (json.containsKey('a')) {
      for (var element in json['a']) {
        if (element is List && element.length == 2) {
          a[element.first] = element.last;
        }
      }
    }
    asks = a;
  }

  MSXSpotDepth.fromJson(Map<String, dynamic> json, {this.symbol}) {
    timestamp = json['timestamp'];
    lastUpdateId = json['lastUpdateId'];
    var b = <String, String>{};
    for (var element in json['bids']) {
      if (element is List && element.length == 2) {
        b[element.first] = element.last;
      }
    }
    bids = b;
    var a = <String, String>{};
    for (var element in json['asks']) {
      if (element is List && element.length == 2) {
        a[element.first] = element.last;
      }
    }
    asks = a;
  }
}

/// 24h统计
class MSXSpotTicker24h {
  /// 交易对
  String? symbol;

  /// 价格变动
  // String? changeValue;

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

  /// ticker 原始开盘价。时区开盘价未缓存时，RWA 详情的今开仍用这个值。
  String? rawOpen;

  /// 涨跌额，RWA ticker 的 cv。
  String? changeValue;

  /// 交易时段，RWA ticker 的 ss。
  String? marketSession;

  /// 供应商事件时间，毫秒。
  int? eventTime;

  /// RWA ticker 的附加字段。币币行情里这些字段为空。
  MSXRwaTickerExtra? rwaExtra;

  /// 从不同行情来源提取涨跌幅：REST 使用 cr，WebSocket 使用 r。
  static String? changeRateFromJson(Map<String, dynamic> json) {
    //20260914 历史代码读取cr，断点调试看实际ws返回数据r字段
    final rawChangeRate = json['cr'] ?? json['r'];
    return rawChangeRate?.toString();
  }

  MSXSpotTicker24h({this.symbol,
    this.changeRate,
    this.open,
    this.low,
    this.high,
    this.close,
    this.quantity,
    this.volume}) {
    /// 开盘价和涨跌幅需要根据时区改变
    open = MSXOpenPriceManager().getSpotOpenPrice(symbol ?? '', open);
    changeRate = MSXOpenPriceManager().getSpotPriceChangeOrigin(symbol ?? '', close, changeRate);
  }

  MSXSpotTicker24h.fromJson(Map<String, dynamic> json) {
    // 现货 ticker 同时来自 REST 和 WebSocket：WebSocket 使用 r，REST 使用 cr。
    // 统一转换为 changeRate，保证顶部行情涨跌幅在两种数据源下都能显示。
    symbol = json['s'];
    low = json['l'];
    high = json['h'];
    close = json['c'];
    quantity = json['q'];
    volume = json['v'];
    final extra = MSXRwaTickerExtra.fromJson(json);
    rwaExtra = extra;
    rawOpen = extra.rawOpen;
    changeValue = extra.changeValue;
    marketSession = extra.marketSession;
    eventTime = extra.eventTime;

    // RWA 现货只查自己的今开表；币币继续查币币表。没有今开时保留 24 小时涨跌幅。
    final manager = MSXOpenPriceManager();
    final rate24h = changeRateFromJson(json);
    if (msxTickerUsesRwaOpenPrice(extra)) {
      open = manager.getRwaSpotOpenPrice(symbol ?? '', json['o']);
      changeRate =
          manager.getRwaSpotPriceChangeOrigin(symbol ?? '', close, rate24h);
    } else {
      open = manager.getSpotOpenPrice(symbol ?? '', json['o']);
      changeRate =
          manager.getSpotPriceChangeOrigin(symbol ?? '', close, rate24h);
    }
  }
}

/// RWA ticker 才带产品或时段字段。用这些字段选择今开表，避免币币涨跌幅读到 RWA 今开。
bool msxTickerUsesRwaOpenPrice(MSXRwaTickerExtra extra) {
  return extra.productId != null ||
      extra.productType != null ||
      extra.marketSession != null ||
      extra.symbolId != null;
}

/// RWA ticker 附加字段。单独解析，避免读取时区开盘价缓存。
class MSXRwaTickerExtra {
  const MSXRwaTickerExtra({
    this.rawOpen,
    this.changeValue,
    this.marketSession,
    this.eventTime,
    this.symbolId,
    this.productId,
    this.productType,
    this.source,
    this.quality,
    this.receiveTime,
  });

  final String? rawOpen;
  final String? changeValue;
  final String? marketSession;
  final int? eventTime;

  /// 交易对 ID，ticker 的 `si`。
  final int? symbolId;

  /// RWA 产品 ID，ticker 的 `rp`。
  final String? productId;

  /// 产品类型，ticker 的 `pt`。
  final String? productType;

  /// 行情来源，ticker 的 `sr`。
  final String? source;

  /// 行情质量，ticker 的 `ql`。
  final String? quality;

  /// 平台接收时间，ticker 的 `rt`。
  final int? receiveTime;

  factory MSXRwaTickerExtra.fromJson(Map<String, dynamic> json) {
    return MSXRwaTickerExtra(
      rawOpen: json['o']?.toString(),
      changeValue: json['cv']?.toString(),
      marketSession: json['ss']?.toString(),
      eventTime: _millis(json['et']),
      symbolId: _millis(json['si']),
      productId: _text(json['rp']),
      productType: _text(json['pt']),
      source: _text(json['sr']),
      quality: _text(json['ql']),
      receiveTime: _millis(json['rt']),
    );
  }
}

int? _millis(dynamic value) {
  if (value is num) {
    return value.toInt();
  }
  final text = value?.toString() ?? '';
  if (text.isEmpty) {
    return null;
  }
  return int.tryParse(text);
}

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

class MSXSpotSymbolStar {
  /// 收藏id
  int? id;

  /// 市场id
  int? symbolId;

  /// 市场名
  String? symbol;

  ///展示市场名称
  String? symbolDisplayName;

  ///自定义字段：是否选中
  bool? isSelect;

  ///用于合约那边显示市场类型的字段
  String? contractType;

  String? cnName;
  String? enName;

  ///on chain专用
  MSXOnChainQuotaModel? onChainQuotaModel;

  MSXSpotSymbolStar({this.id,
    this.symbolId,
    this.symbol,
    this.isSelect,
    this.contractType,
    this.symbolDisplayName,
    this.onChainQuotaModel,
    this.cnName,
    this.enName});

  MSXSpotSymbolStar.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    symbolId = json['symbolId'];
    symbol = json['symbol'];
  }
}

class MSXCurrencyInfo {
  /// 币种名称
  String? currency;

  /// 币种全称
  String? fullName;

  /// 币种logo
  String? logo;

  /// 发布时间
  int? publishTime;

  /// 众筹价格
  String? fundingPrice;

  /// 最大供应量
  num? maxSupply;

  /// 总供应量
  num? totalSupply;

  /// 流通供应量
  num? circulatingSupply;

  /// 官网链接
  String? websiteLink;

  /// 白皮书链接
  String? whitePaperLink;

  /// 区块查询链接
  String? blockLink;

  /// CMC币种详情链接
  String? cmcCurrencyLink;

  /// 简介
  String? introduction;

  MSXCurrencyInfo({this.currency,
    this.fullName,
    this.logo,
    this.publishTime,
    this.fundingPrice,
    this.maxSupply,
    this.totalSupply,
    this.circulatingSupply,
    this.websiteLink,
    this.whitePaperLink,
    this.blockLink,
    this.cmcCurrencyLink,
    this.introduction});

  MSXCurrencyInfo.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    fullName = json['fullName'];
    logo = json['logo'];
    publishTime = json['publishTime'];
    fundingPrice = json['fundingPrice'];
    maxSupply = json['maxSupply'];
    totalSupply = json['totalSupply'];
    circulatingSupply = json['circulatingSupply'];
    websiteLink = json['websiteLink'];
    whitePaperLink = json['whitePaperLink'];
    blockLink = json['blockLink'];
    cmcCurrencyLink = json['cmcCurrencyLink'];
    introduction = json['introduction'];
  }
}

class MSXCurrencyOverview {
  /// 循环供应量
  String? circulatingSupply;

  /// 币种全称
  String? currencyFullName;

  /// 币种id
  String? currencyId;

  /// 币种简称
  String? currencyName;

  /// 币种详情
  String? desc;

  List? faqList;

  /// 完全摊薄估值
  String? fullyDilutedValuation;

  /// 合约是否可交易
  bool? futureEnabled;

  /// 网格是否可交易
  bool? gridEnabled;

  /// 24小时最高价格
  String? high24h;

  /// 7天最高价格
  String? high7d;

  /// 历史最高价格
  String? highAllTime;

  String? image;

  /// 杠杆是否可交易
  bool? leverEnabled;

  /// 24小时最低价格
  String? low24h;

  /// 7天最低价格
  String? low7d;

  /// 历史最低价格
  String? lowAllTime;

  /// 市值优势
  String? marketAdvantage;

  /// 市值
  String? marketCap;

  /// 市值排名
  int? marketRank;

  /// 最大供应量
  String? maxSupply;

  /// 价格
  String? price;

  /// 14天价格变化百分比
  String? priceChgRate14d;

  /// 1小时价格变化百分比
  String? priceChgRate1h;

  /// 1年价格变化百分比
  String? priceChgRate1y;

  /// 24小时价格变化百分比
  String? priceChgRate24h;

  /// 30天价格变化百分比
  String? priceChgRate30d;

  /// 7天价格变化百分比
  String? priceChgRate7d;

  /// 现货是否可交易
  bool? spotEnabled;

  /// 总供应量
  String? totalSupply;

  /// 24小时成交量
  String? totalVolume;

  /// 流通量/总市值
  String? volDivMarket;

  /// jc 平台是否拥有
  bool? jcOveride;

  MSXCurrencyOverview.fromJson(Map<String, dynamic> json) {
    circulatingSupply = json['circulatingSupply'];
    currencyFullName = json['currencyFullName'];
    currencyId = json['currencyId'];
    currencyName = json['currencyName'];
    desc = json['desc'];
    faqList = json['faqList'];
    fullyDilutedValuation = json['fullyDilutedValuation'];
    futureEnabled = json['futureEnabled'];
    gridEnabled = json['gridEnabled'];
    high24h = json['high24h'];
    high7d = json['high7d'];
    highAllTime = json['highAllTime'];
    image = json['image'];
    leverEnabled = json['leverEnabled'];
    low24h = json['low24h'];
    low7d = json['low7d'];
    lowAllTime = json['lowAllTime'];
    marketAdvantage = json['marketAdvantage'];
    marketCap = json['marketCap'];
    marketRank = json['marketRank'];
    maxSupply = json['maxSupply'];
    price = json['price'];
    priceChgRate14d = json['priceChgRate14d'];
    priceChgRate1h = json['priceChgRate1h'];
    priceChgRate1y = json['priceChgRate1y'];
    priceChgRate24h = json['priceChgRate24h'];
    priceChgRate30d = json['priceChgRate30d'];
    priceChgRate7d = json['priceChgRate7d'];
    spotEnabled = json['spotEnabled'];
    totalSupply = json['totalSupply'];
    totalVolume = json['totalVolume'];
    volDivMarket = json['volDivMarket'];
    jcOveride = json['jcOveride'];
  }
}

/// 数据库的表字段
String kPlateConfigId = "id";
String kPlateConfigPlate = "plate";
String kPlateConfigTableName = "MCMPlateConfig";

class MSXPlateConfig {
  /// ID
  String? id;

  /// 板块
  String? plate;

  // /// 板块标识，用于判断当前一级板块是否为NewListing
  // /// 如果为NewListing则取按照时间倒序，显示近30天的新交易对
  // String plateCode;
  //
  // /// 二级板块
  // List<MSXPlateConfig> subPlates;

  MSXPlateConfig({this.id, this.plate});

  MSXPlateConfig.fromJson(Map<String, dynamic> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    plate = json['plate'];
  }

  MSXPlateConfig.fromMap(Map<String, String> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    plate = json['plate'];
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'plate': plate,
    };
  }
}

///限价，市价,止盈止损，跟踪委托的订单数据类
class MSXSpotOrderInfo {
  /// 交易对
  String? symbol;

  /// 订单号
  String? orderId;

  //
  String? id;

  /// 客户端订单号
  String? clientOrderId;

  /// 订单方向 [ BUY,SELL ]
  MSXSpotTradeSide? side;

  /// 订单类型 [ LIMIT,MARKET, ENTRUST_PROFIT,ENTRUST_TRACK]
  MSXSpotDoOrderModel? type;

  /// 有效方式 [ GTC,IOC,FOK,GTX ]
  String? timeInForce;

  /// 价格
  String? price;

  ///下单时的最新价
  String? currentPrice;

  ///触发价格
  String? triggerPrice;

  ///数量
  String? quantity;

  ///激活价格
  String? activePrice;

  ///金额，跟踪委托买入时输入
  String? quoteQty;

  ///回调幅度，跟踪委托使用
  String? turnRate;

  ///价距，跟踪委托使用
  String? priceDiff;

  /// 原始数量
  String? origQty;

  /// 原始金额
  String? origQuoteQty;

  /// 已执行数量
  String? executedQty;

  /// 待执行数量（若撤单或下单拒绝，该值为0）
  String? leavingQty;

  /// 成交标的 （成交数量）
  String? tradeBase;

  /// 成交报价 （成交金额）
  String? tradeQuote;

  /// 成交均价
  String? avgPrice;

  /// 手续费
  String? fee;

  /// 手续费
  String? feeCurrency;

  /// 订单状态 [ NEW,PARTIALLY_FILLED,FILLED,CANCELED,REJECTED,EXPIRED ]
  ///   ///订单状态。1=新建(NEW);2:已触发(TRIGGERED);3=已过期(EXPIRED);4=已撤销(CANCLED);
  String? state;

  /// 订单时间
  int? time;

  ///创建时间
  int? createdTime;

  /// 订单更新时间
  int? updatedTime;

  MSXBizType? bizType;

  /// 私有订单原始 bt，用于区分共享 SPOT 业务模型的两类现货。
  String? orderCategory;

  String? activeState;

  ///手续费可能会有多种币种
  List<MSXSpotDealHistoryFeeModel>? deductServices;

  /// 股票显示名称
  String? displayName;
  /// 股票显示名称前半部分
  String? get displayNameFirst {
    return displayName?.split('/').first;
  }

  /// 股票代码 00981
  String? baseCurrency;
  /// hkdj
  String? quoteCurrency;

  bool isCanceledState()  => state == "CANCELED" || state == "EXPIRED";

  MSXSpotOrderInfo({this.symbol,
    this.state,
    this.id,
    this.price,
    this.triggerPrice,
    this.activePrice,
    this.turnRate,
    this.priceDiff,
    this.time,
    this.avgPrice,
    this.executedQty,
    this.quantity,
    this.quoteQty,
    this.fee,
    this.feeCurrency,
    this.orderId,
    this.origQty,
    this.origQuoteQty,
    this.side,
    this.tradeBase,
    this.tradeQuote,
    this.type,
    this.updatedTime,
    this.activeState,
    this.currentPrice,
    this.bizType,
    this.displayName,
    this.baseCurrency});

  MSXSpotOrderInfo.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    orderId = json['orderId'];
    activeState = json['activeState'];
    id = json['id'];
    turnRate = json['turnRate'];
    priceDiff = json['priceDiff'];
    quantity = json['quantity'];
    quoteQty = json['quoteQty'];
    clientOrderId = json['clientOrderId'];
    side = MSXSpotTradeSide.fromString(json['side']);
    type = MSXSpotDoOrderModel.fromString(json['type']);
    timeInForce = json['timeInForce'];
    price = json['price'];
    currentPrice = json['currentPrice'];
    triggerPrice = json['triggerPrice'];
    activePrice = json['activePrice'];
    origQty = json['origQty'];
    origQuoteQty = json['origQuoteQty'];
    executedQty = json['executedQty'];
    leavingQty = json['leavingQty'];
    tradeBase = json['tradeBase'];
    tradeQuote = json['tradeQuote'];
    avgPrice = json['avgPrice'];
    fee = json['fee'];
    feeCurrency = json['feeCurrency'];
    state = json['state'];
    time = json['time'];
    createdTime = json['createdTime'];
    updatedTime = json['updatedTime'];
    displayName = json['displayName'];
    baseCurrency = json['baseCurrency'];
    bizType = MSXBizType.fromString(json['bt']);
    final list = json['deductServices'];
    if (list is List) {
      deductServices = list.map((e) => MSXSpotDealHistoryFeeModel.fromJson(e)).toList();
    }
  }

  MSXSpotOrderInfo.fromWsJson(Map<String, dynamic> json) {
    type = MSXSpotDoOrderModel.fromString(json['tp']);
    if (type == MSXSpotDoOrderModel.limit || type == MSXSpotDoOrderModel.market) {
      /*
    *stock
    * {"topic":"order","event":"order","data":{"s":"qqq_usdt","bc":"qqq","qc":"usdt","ct":1759030943662,"i":"542444905718544896","st":"NEW","sd":"BUY","tp":"LIMIT","bt":"EQUITY","oq":"3","oqq":"1671.000","p":"557.000"}}
    * */
      orderId = json['i'];
      origQty = json['oq'];
      origQuoteQty = json['oqq'];
      executedQty = json['eq'];
      leavingQty = json['lq'];
      tradeBase = json['eq'];
      tradeQuote = json['qc'];
      avgPrice = json['ap'];
      fee = json['f'];
      time = json['ct'];
      updatedTime = json['t'];

    } else {
      time = json['t'];
      createdTime = json['ct'];
      activeState = json['ast'];
      quantity = json['qt'];
      quoteQty = json['qty'];
      triggerPrice = json['tgp'];
      activePrice = json['acp'];
      currentPrice = json['cp'];
      turnRate = json['tr'];
      priceDiff = json['pd'];
      id = json['i'];
    }
    symbol = json['s'];
    side = MSXSpotTradeSide.fromString(json['sd']);
    orderCategory = json['bt'] as String?;
    bizType = orderCategory == 'RWA_SPOT'
        ? MSXBizType.spot
        : MSXBizType.fromString(orderCategory);
    state = json['st'];
    price = json['p'];
    clientOrderId = json['ci'];
    displayName = json['displayName'];

    /*
    * @Zoe.Z-Flutter   参考这个
{"topic":"order","event":"order",
* "data":{"s":"00700_hkdj","bc":"00700","qc":"hkdj",
* "ct":1759040134515,"i":"542483454949903872",
* "st":"NEW","sd":"BUY","tp":"LIMIT",
* "bt":"EQUITY","oq":"100","oqq":"100.000","p":"1.000"}}
    * */
    baseCurrency = json['bc'];
    quoteCurrency = json['qc'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['orderId'] = orderId;
    data['clientOrderId'] = clientOrderId;
    data['side'] = side;
    data['type'] = type;
    data['timeInForce'] = timeInForce;
    data['price'] = price;
    data['origQty'] = origQty;
    data['origQuoteQty'] = origQuoteQty;
    data['executedQty'] = executedQty;
    data['leavingQty'] = leavingQty;
    data['tradeBase'] = tradeBase;
    data['tradeQuote'] = tradeQuote;
    data['avgPrice'] = avgPrice;
    data['fee'] = fee;
    data['feeCurrency'] = feeCurrency;
    data['state'] = state;
    data['time'] = time;
    data['updatedTime'] = updatedTime;
    data['deductServices'] = deductServices?.map((e) => e.toJson()).toList();
    data['displayName'] = displayName;
    return data;
  }
}

class MSXSpotDealHistoryFeeModel{
  String? feeCurrency; //手续费资产类型
  String? fee; //手续费资产金额
  MSXSpotDealHistoryFeeModel.fromJson(Map<String, dynamic> json) {
    feeCurrency = json['feeCurrency'];
    fee = json['fee'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['feeCurrency'] = feeCurrency;
    data['fee'] = fee;
    return data;
  }
}

class MSXSpotOrderInfoPaging {
  /// 上一页
  bool? hasPrev;

  /// 下一页
  bool? hasNext;

  /// 列表数据
  List<MSXSpotOrderInfo?>? items;

  MSXSpotOrderInfoPaging({this.hasPrev, this.hasNext, this.items});

  MSXSpotOrderInfoPaging.fromJson(Map<String, dynamic> json) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXSpotOrderInfo>[];
      json['items'].forEach((v) {
        items!.add(MSXSpotOrderInfo.fromJson(v));
      });
    }
  }
}

class MSXSpotTradeInfo {
  /// 交易对
  String? symbol;

  /// 成交单号
  String? tradeId;

  /// 订单号
  String? orderId;

  /// 订单方向
  String? orderSide;

  /// 订单类型
  String? orderType;

  /// 业务类型
  String? bizType;

  /// 成交时间
  int? time;

  /// 成交价格
  String? price;

  /// 成交数量
  String? quantity;

  /// 成交金额
  String? quoteQty;

  /// 标的币种类型
  String? baseCurrency;

  /// 报价币种类型
  String? quoteCurrency;

  /// 手续费资产金额
  String? fee;

  /// 手续费资产类型
  String? feeCurrency;

  /// TAKER, MAKER
  String? takerMaker;

  MSXSpotTradeInfo.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    tradeId = json['tradeId'];
    orderId = json['orderId'];
    orderSide = json['orderSide'];
    orderType = json['orderType'];
    bizType = json['bizType'];
    time = json['time'];
    price = json['price'];
    quantity = json['quantity'];
    quoteQty = json['quoteQty'];
    baseCurrency = json['baseCurrency'];
    quoteCurrency = json['quoteCurrency'];
    fee = json['fee'];
    feeCurrency = json['feeCurrency'];
    takerMaker = json['takerMaker'];
  }
}

class MSXSpotTradeInfoPaging {
  /// 上一页
  bool? hasPrev;

  /// 下一页
  bool? hasNext;

  /// 列表数据
  List<MSXSpotTradeInfo?>? items;

  MSXSpotTradeInfoPaging({this.hasPrev, this.hasNext, this.items});

  MSXSpotTradeInfoPaging.fromJson(Map<String, dynamic> json) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXSpotTradeInfo>[];
      json['items'].forEach((v) {
        items!.add(MSXSpotTradeInfo.fromJson(v));
      });
    }
  }
}

class MSXSpotCopyTradeOrder {
  String? symbol;

  String? orderId;

  String? buySize;

  String? sellSize;

  String? buyPrice;

  String? triggerProfitPrice;

  String? triggerStopPrice;

  /// true表示订单更新，false表示订单完结
  bool? working;

  String? leaderOrderId;

  // 昵称
  String? leaderNickName;

  // 头像
  String? leaderAvatar;

  MSXSpotCopyTradeOrder.fromJson(Map<String, dynamic> json) {
    symbol = json['s'];
    orderId = json['i'];
    buySize = json['bs'];
    sellSize = json['ss'];
    buyPrice = json['bp'];
    triggerProfitPrice = json['tp'];
    triggerStopPrice = json['ts'];
    working = json['w'];
    leaderOrderId = json['lo'];
    leaderNickName = json['ln'];
    leaderAvatar = json['la'];
  }
}

// 净值
class MSXEtfNetAsset {
  // 市场
  String? symbol;

  // 净值
  String? netAsset;

  MSXEtfNetAsset({this.symbol, this.netAsset});

  MSXEtfNetAsset.fromJson(Map<String, dynamic> json) {
    symbol = json['s'];
    netAsset = json['n'];
  }
}
