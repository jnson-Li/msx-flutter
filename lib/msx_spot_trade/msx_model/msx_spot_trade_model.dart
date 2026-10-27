import 'package:dartx/dartx.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

enum MSXCouponStatus {
  available('AVAILABLE'),
  frozen('FROZEN');

  final String value;

  const MSXCouponStatus(this.value);

  static MSXCouponStatus? fromString(dynamic value) =>
      MSXCouponStatus.values.firstOrNullWhere((element) => element.value == value);
}

///券 list 数据类
class MSXCouponModel {
  String? nftId;
  int? currencyId;
  String? currency;
  String? amount;
  int? createdTime;
  MSXCouponStatus? status; // AVAILABLE, FROZEN

  MSXCouponModel(
      {this.nftId,
      this.currencyId,
      this.currency,
      this.amount,
      this.createdTime,
      this.status});

  MSXCouponModel.fromJson(Map<String, dynamic> json) {
    nftId = json['nftId'];
    currencyId = json['currencyId'];
    currency = json['currency'];
    amount = json['amount'];
    createdTime = json['createdTime'];
    status = MSXCouponStatus.fromString(json['status']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['nftId'] = nftId;
    data['currencyId'] = currencyId;
    data['currency'] = currency;
    data['amount'] = amount;
    data['createdTime'] = createdTime;
    data['status'] = status?.value;
    return data;
  }
}

///vip list 数据类
class MSXVipModel {
  double? makerFeeRate;
  double? takerFeeRate;

  MSXVipModel({this.makerFeeRate, this.takerFeeRate});

  MSXVipModel.fromJson(Map<String, dynamic> json) {
    makerFeeRate = json['makerFeeRate'];
    takerFeeRate = json['takerFeeRate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['makerFeeRate'] = makerFeeRate;
    data['takerFeeRate'] = takerFeeRate;
    return data;
  }
}

///维护提示-数据类
class MSXMaintenanceTips {
  // 内容
  String? content;

  // 标题
  String? title;

  // 判断是否是空的
  bool get isEmpty {
    if (content!.isEmpty == false) {
      return false;
    } else if (title!.isEmpty == false) {
      return false;
    }
    return true;
  }

  MSXMaintenanceTips({this.content, this.title});

  MSXMaintenanceTips.fromJson(Map<String, dynamic> json) {
    content = json['content'];
    title = json['title'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['content'] = content;
    data['title'] = title;
    return data;
  }
}

///风险提示-数据类
class MSXTradeRiskWaringItem {
  String? content; //展示内容
  String? link; //跳转连接
  int? tipsType; //提示类型 1.弱 2.强 3.超强
  int? marketId;

  MSXTradeRiskWaringItem({this.content, this.link, this.tipsType});

  MSXTradeRiskWaringItem.fromJson(Map<String, dynamic> json) {
    content = json['content'];
    link = json['link'];
    tipsType = json['tipsType'];
    marketId = json['marketId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['content'] = content;
    data['link'] = link;
    data['tipsType'] = tipsType;
    return data;
  }
}

///杠杆的资产市场
class MSXMarginCoinAmountBean {
  MSXMarginCoinBean? base;
  MSXMarginCoinBean? quote;
  String? symbol;

  MSXMarginCoinAmountBean({this.base, this.quote, this.symbol});

  MSXMarginCoinAmountBean.fromJson(Map<String, dynamic> json) {
    base = json['base'] != null ? MSXMarginCoinBean?.fromJson(json['base']) : null;
    quote =
        json['quote'] != null ? MSXMarginCoinBean?.fromJson(json['quote']) : null;
    symbol = json['symbol'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['base'] = base!.toJson();
    data['quote'] = quote!.toJson();
    data['symbol'] = symbol;
    return data;
  }
}

//杠杆的资产市场数据bean类
class MSXMarginCoinBean {
  String? availableAmount; //可用
  String? currency; //币种
  int? currencyId; //币种id
  String? frozenAmount; //冻结
  String? loanAmount; //借款数量
  String? totalAmount; //总数量
  String? interestAmount;//利息
  String? capitalAmount; //本金数量

  int? accuracy; //精度
  String? coinLogo; //币种图标
  String? coinFullName; //币种全称

  int? coinPrecision; //币种精度

  String? convertAmount; //折合价

  MSXMarginCoinBean(
      {this.availableAmount,
      this.currency,
      this.currencyId,
      this.frozenAmount,
      this.loanAmount,
      this.totalAmount,
      this.interestAmount,
      this.capitalAmount,
      this.accuracy,
      this.coinLogo,
      this.coinFullName,
      this.coinPrecision,
      this.convertAmount});

  MSXMarginCoinBean.fromJson(Map<String, dynamic> json) {
    availableAmount = json['availableAmount'];
    currencyId = json['currencyId'];
    currency = json['currency'];
    frozenAmount = json['frozenAmount'];
    loanAmount = json['loanAmount'];
    totalAmount = json['totalAmount'];
    interestAmount = json['interestAmount'];
    capitalAmount = json['capitalAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['availableAmount'] = availableAmount;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['frozenAmount'] = frozenAmount;
    data['loanAmount'] = loanAmount;
    data['totalAmount'] = totalAmount;
    data['interestAmount'] = interestAmount;
    data['capitalAmount'] = capitalAmount;
    return data;
  }
}

//现货订单的数据类
/*class MSXOpenOrderResp {
  String? symbol; //交易对
  String? orderId; //订单号
  String? side; //订单方向[BUY,SELL]
  String? type; //订单类型[LIMIT,MARKET]
  String? price; //价格
  String? origQty; //数量
  String? origQuoteQty; //金额
  String? executedQty; //已执行数量
  String? tradeQuote; //成交金额
  String? tradeBase; //成交数量
  String? fee; //手续费
  String? feeCurrency; //手续费单位
  String? avgPrice; //成交均价
  String? state; //订单状态[ NEW,PARTIALLY_FILLED,FILLED,CANCELED,REJECTED,EXPIRED]
  int? time; //订单时间
  int? updatedTime; //订单更新时间

  MSXOpenOrderResp({this.symbol,
    this.state,
    this.price,
    this.time,
    this.avgPrice,
    this.executedQty,
    this.fee,
    this.feeCurrency,
    this.orderId,
    this.origQty,
    this.origQuoteQty,
    this.side,
    this.tradeBase,
    this.tradeQuote,
    this.type,
    this.updatedTime});

  MSXOpenOrderResp.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    state = json['state'];
    price = json['price'];
    time = json['time'];
    avgPrice = json['avgPrice'];
    executedQty = json['executedQty'];
    fee = json['fee'];
    feeCurrency = json['feeCurrency'];
    orderId = json['orderId'];
    origQty = json['origQty'];
    origQuoteQty = json['origQuoteQty'];
    side = json['side'];
    tradeBase = json['tradeBase'];
    tradeQuote = json['tradeQuote'];
    type = json['type'];
    updatedTime = json['updatedTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['state'] = state;
    data['price'] = price;
    data['time'] = time;
    data['avgPrice'] = avgPrice;
    data['executedQty'] = executedQty;
    data['fee'] = fee;
    data['feeCurrency'] = feeCurrency;
    data['orderId'] = orderId;
    data['origQty'] = origQty;
    data['origQuoteQty'] = origQuoteQty;
    data['side'] = side;
    data['tradeBase'] = tradeBase;
    data['tradeQuote'] = tradeQuote;
    data['type'] = type;
    data['updatedTime'] = updatedTime;
    return data;
  }
}*/

//杠杆账户数据
class MSXOverviewLeverAccountModel {
  String? marketName;
  String? liquidationPrice;
  MSXCoinVO? buyCoin;
  MSXCoinVO? sellCoin;

  MSXOverviewLeverAccountModel(
      {this.marketName, this.liquidationPrice, this.buyCoin, this.sellCoin});

  MSXOverviewLeverAccountModel.fromJson(Map<String, dynamic> json) {
    marketName = json['marketName'];
    liquidationPrice = json['liquidationPrice'];
    buyCoin =
        json['buyCoin'] != null ? MSXCoinVO?.fromJson(json['buyCoin']) : null;
    sellCoin =
        json['sellCoin'] != null ? MSXCoinVO?.fromJson(json['sellCoin']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['marketName'] = marketName;
    data['liquidationPrice'] = liquidationPrice;
    data['buyCoin'] = buyCoin!.toJson();
    data['sellCoin'] = sellCoin!.toJson();

    return data;
  }
}

class MSXCoinVO {
  String? coinName;
  String? tradeAmount;
  String? tradeFreezeAmount;
  String? hasLoanAmount;
  String? canLoanAmount;

  MSXCoinVO({this.coinName,
        this.tradeAmount,
        this.tradeFreezeAmount,
        this.hasLoanAmount,
        this.canLoanAmount});


  MSXCoinVO.fromJson(Map<String, dynamic> json) {
    coinName = json['coinName'];
    tradeAmount = json['tradeAmount'];
    tradeFreezeAmount = json['tradeFreezeAmount'];
    hasLoanAmount = json['hasLoanAmount'];
    canLoanAmount = json['canLoanAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['coinName'] = coinName;
    data['tradeAmount'] = tradeAmount;
    data['tradeFreezeAmount'] = tradeFreezeAmount;
    data['hasLoanAmount'] = hasLoanAmount;
    data['canLoanAmount'] = canLoanAmount;
    return data;
  }
}

class MSXScreenData {
  MSXSpotMarketConfig? hasSelectSymbol; //已选择的市场
  MSXSpotTradeSide? side; //方向
  // MSXOrderType? orderType; //订单类型
  // MSXOrderStatus? orderStatus; //订单状态
  DateTime? startTime;
  DateTime? endTime;

  MSXScreenData(
      {this.hasSelectSymbol,
      this.side,
      // this.orderType,
      // this.orderStatus,
      this.startTime,
      this.endTime});
}

class MSXSpotHistoryOrderModel {
  bool? hasNext;
  bool? hasPrev;
  List<MSXSpotOrderInfo>? items;

  MSXSpotHistoryOrderModel({this.hasNext, this.hasPrev, this.items});

  MSXSpotHistoryOrderModel.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXSpotOrderInfo>[];
      json['items'].forEach((v) {
        items!.add(MSXSpotOrderInfo.fromJson(v));
      });
    }
  }
}

class MSXSpotDealHistoryModel {
  bool? hasNext;
  bool? hasPrev;
  List<MSXSpotDealHistoryItemModel>? items;

  MSXSpotDealHistoryModel({this.hasNext, this.hasPrev, this.items});

  MSXSpotDealHistoryModel.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXSpotDealHistoryItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXSpotDealHistoryItemModel.fromJson(v));
      });
    }
  }
}

class MSXSpotDealHistoryItemModel {
  String? symbol; //交易对
  String? orderSide; //订单方向
  String? orderId; //订单号
  String? tradeId; //成交ID，用于分页
  int? time; //成交时间
  String? baseCurrency; //标的币种 (卖方币)
  String? quoteCurrency; //报价币种 (买方币）
  String? price; //成交价格
  String? quantity; //成交数量
  String? feeCurrency; //手续费资产类型
  String? fee; //手续费资产金额
  String? quoteQty; //成交金额
  MSXTakerMaker? takerMaker;
  String? nftId;
  String? symbolType;
  String? displayName; // 股票默认显示名称
  List<MSXSpotDealHistoryFeeModel>? deductServices;

  MSXSpotDealHistoryItemModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    orderSide = json['orderSide'];
    orderId = json['orderId'];
    tradeId = json['tradeId'];
    time = json['time'];
    baseCurrency = json['baseCurrency'];
    quoteCurrency = json['quoteCurrency'];
    price = json['price'];
    quantity = json['quantity'];
    feeCurrency = json['feeCurrency'];
    fee = json['fee'];
    quoteQty = json['quoteQty'];
    takerMaker = MSXTakerMaker.fromString(json['takerMaker']);
    nftId = json['nftId'];
    symbolType = json['symbolType'];
    displayName = json['displayName'];
    if (json['deductServices'] != null) {
      deductServices = <MSXSpotDealHistoryFeeModel>[];
      json['deductServices'].forEach((v) {
        deductServices!.add(MSXSpotDealHistoryFeeModel.fromJson(v));
      });
    }
  }
}

class MSXSpotDealHistoryFeeModel{
  String? feeCurrency; //手续费资产类型
  String? fee; //手续费资产金额
  MSXSpotDealHistoryFeeModel.fromJson(Map<String, dynamic> json) {
    feeCurrency = json['feeCurrency'];
    fee = json['fee'];
  }
}

class MSXBorrowModel {
  bool? hasNext;
  bool? hasPrev;
  List<MSXBorrowItemModel>? items;

  MSXBorrowModel({this.hasNext, this.hasPrev, this.items});

  MSXBorrowModel.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXBorrowItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXBorrowItemModel.fromJson(v));
      });
    }
  }
}

class MSXBorrowItemModel {
  String? id;
  num? symbolId;
  String? amount;
  String? currency;
  int? createTime;
  num? currencyId;
  String? symbol;
  String? status;
  String? interestAmount;
  String? type;
  String? dailyInterestRate;

  MSXBorrowItemModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    symbolId = json['symbolId'];
    amount = json['amount'];
    currency = json['currency'];
    createTime = json['createTime'];
    currencyId = json['currencyId'];
    symbol = json['symbol'];
    status = json['status'];
    interestAmount = json['interestAmount'];
    type = json['type'];
    dailyInterestRate = json['dailyInterestRate'];
  }
}

class MSXReferenceNoticeModel{
  int? noticeStatus;

  MSXReferenceNoticeModel.fromJson(Map<String, dynamic> json) {
    noticeStatus = json['noticeStatus'];
  }
}

class MSXTradeDeductionFeeModel{
  bool? deductEnable;
  String? discountRate;

  MSXTradeDeductionFeeModel.fromJson(Map<String, dynamic> json) {
    deductEnable = json['deductEnable'];
    // 接口可能返回数字或字符串，统一转成字符串供折扣标签解析
    discountRate = json['discountRate']?.toString();
  }

  /// 接口返回的是费率小数（如 0.1），UI 展示为百分数（如 10）。
  double? get discountPercent {
    final value = double.tryParse(discountRate ?? '');
    if (value == null || value <= 0) return null;
    return value <= 1 ? value * 100 : value;
  }
}
