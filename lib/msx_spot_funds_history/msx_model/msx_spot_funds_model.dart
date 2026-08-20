import 'package:msx/msx_common/msx_int_extension.dart';

import 'package:msx/msx_common/msx_common_enum.dart';

class MSXFundingHistoryPagingItem {
  String? id;
  String? currency;
  String? price;
  int? time;
  String? bottomRightText;
  int? status;
  String? side;
  String? remark;
  String? timeMS;
  String? productType;
  String? type;

  MSXFundingHistoryPagingItem({
    this.id,
    this.currency,
    this.price,
    this.time,
    this.bottomRightText,
    this.status,
    this.side,
    this.remark,
    this.timeMS,
    this.productType,
    this.type,
  });
}

class MSXTimeSelectData {
  DateTime? startTime;
  DateTime? endTime;

  MSXTimeSelectData({this.startTime, this.endTime});
}

class MSXFundsSelectData {
  String? selectSymbolCurrency;
  MSXFundsHistorySide? side; //方向
  DateTime? startTime;
  DateTime? endTime;

  MSXFundsSelectData({this.side, this.startTime, this.endTime});
}

class MSXDepositHistoryModel {
  List<MSXDepositHistoryListItem>? items;
  int? totalCount;
  int? pageCount;

  MSXDepositHistoryModel({this.items, this.totalCount, this.pageCount});

  MSXDepositHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXDepositHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXDepositHistoryListItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    return data;
  }
}

class MSXDepositHistoryListItem {
  String? id;
  int? type;
  String? currency;
  String? chain;
  String? address;
  String? blockLink;
  String? completeBlockLink;
  String? transactionId;
  String? tradeLink;
  String? completeTradeLink;
  String? memo;
  int? status;
  String? amount;
  int? confirmations;
  int? maxConfirmations;
  int? createdTimes;
  int? confirmTimes;
  int? updatedTimes;

  MSXDepositHistoryListItem(
      {this.id,
      this.type,
      this.currency,
      this.chain,
      this.address,
      this.blockLink,
      this.completeBlockLink,
      this.transactionId,
      this.tradeLink,
      this.completeTradeLink,
      this.memo,
      this.status,
      this.amount,
      this.confirmations,
      this.maxConfirmations,
      this.createdTimes,
      this.confirmTimes,
      this.updatedTimes});

  MSXDepositHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    type = json['type'];
    currency = json['currency'];
    chain = json['chain'];
    address = json['address'];
    blockLink = json['blockLink'];
    completeBlockLink = json['completeBlockLink'];
    transactionId = json['transactionId'];
    tradeLink = json['tradeLink'];
    completeTradeLink = json['completeTradeLink'];
    memo = json['memo'];
    status = json['status'];
    amount = json['amount'];
    confirmations = json['confirmations'];
    maxConfirmations = json['maxConfirmations'];
    createdTimes = json['createdTimes'];
    confirmTimes = json['confirmTimes'];
    updatedTimes = json['updatedTimes'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['type'] = type;
    data['currency'] = currency;
    data['chain'] = chain;
    data['address'] = address;
    data['blockLink'] = blockLink;
    data['completeBlockLink'] = completeBlockLink;
    data['transactionId'] = transactionId;
    data['tradeLink'] = tradeLink;
    data['completeTradeLink'] = completeTradeLink;
    data['memo'] = memo;
    data['status'] = status;
    data['amount'] = amount;
    data['confirmations'] = confirmations;
    data['maxConfirmations'] = maxConfirmations;
    data['createdTimes'] = createdTimes;
    data['confirmTimes'] = confirmTimes;
    data['updatedTimes'] = updatedTimes;
    return data;
  }
}

class MSXWithdrawHistoryModel {
  List<MSXWithdrawHistoryListItem>? items;
  int? totalCount;
  int? pageCount;

  MSXWithdrawHistoryModel({this.items, this.totalCount, this.pageCount});

  MSXWithdrawHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXWithdrawHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXWithdrawHistoryListItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    return data;
  }
}

class MSXWithdrawHistoryListItem {
  String? id;
  String? address;
  String? amount;
  String? blockUrl; //区块查询url
  String? chain;
  int? chainId;
  int? confirmTimes;
  int? updatedTimes;
  int? confirmations; //充值确认数
  int? createdTimes;
  String? currency;
  int? currencyId;
  String? memo;
  int? status;
  String? transactionId; //交易hash
  int? type; //类型 0 区块 1内部转账

  MSXWithdrawHistoryListItem(
      {this.id,
      this.address,
      this.amount,
      this.blockUrl,
      this.chain,
      this.chainId,
      this.confirmTimes,
      this.updatedTimes,
      this.confirmations,
      this.createdTimes,
      this.currency,
      this.currencyId,
      this.memo,
      this.status,
      this.transactionId,
      this.type});

  MSXWithdrawHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    address = json['address'];
    amount = json['amount'];
    blockUrl = json['blockUrl'];
    chain = json['chain'];
    chainId = json['chainId'];
    confirmTimes = json['confirmTimes'];
    updatedTimes = json['updatedTimes'];
    confirmations = json['confirmations'];
    createdTimes = json['createdTimes'];
    currency = json['currency'];
    currencyId = json['currencyId'];
    memo = json['memo'];
    status = json['status'];
    transactionId = json['transactionId'];
    type = json['type'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['address'] = address;
    data['amount'] = amount;
    data['blockUrl'] = blockUrl;
    data['chain'] = chain;
    data['chainId'] = chainId;
    data['confirmTimes'] = confirmTimes;
    data['updatedTimes'] = updatedTimes;
    data['confirmations'] = confirmations;
    data['createdTimes'] = createdTimes;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['memo'] = memo;
    data['status'] = status;
    data['transactionId'] = transactionId;
    data['type'] = type;
    return data;
  }
}

class MSXTransferHistoryModel {
  List<MSXTransferHistoryListItem>? items;
  bool? hasPrev;
  bool? hasNext;

  MSXTransferHistoryModel({this.items, this.hasPrev, this.hasNext});

  MSXTransferHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXTransferHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXTransferHistoryListItem.fromJson(v));
      });
    }
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    return data;
  }
}

class MSXTransferHistoryListItem {
  String? id;
  String? bizId;
  String? userId;
  String? accountId;
  String? toAccountId;
  int? billType;
  String? bizType;
  String? toBizType;
  int? currencyId;
  String? currency;
  String? amount;
  String? symbol;
  int? state;
  int? updatedTime;
  int? createdTime;

  MSXTransferHistoryListItem(
      {this.id,
      this.bizId,
      this.userId,
      this.accountId,
      this.toAccountId,
      this.billType,
      this.bizType,
      this.toBizType,
      this.currencyId,
      this.currency,
      this.amount,
      this.symbol,
      this.state,
      this.updatedTime,
      this.createdTime});

  MSXTransferHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    bizId = json['bizId'];
    userId = json['userId'];
    accountId = json['accountId'];
    toAccountId = json['toAccountId'];
    billType = json['billType'];
    bizType = json['bizType'];
    toBizType = json['toBizType'];
    currencyId = json['currencyId'];
    currency = json['currency'];
    amount = json['amount'];
    symbol = json['symbol'];
    state = json['state'];
    updatedTime = json['updatedTime'];
    createdTime = json['createdTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['bizId'] = bizId;
    data['userId'] = userId;
    data['accountId'] = accountId;
    data['toAccountId'] = toAccountId;
    data['billType'] = billType;
    data['bizType'] = bizType;
    data['toBizType'] = toBizType;
    data['currencyId'] = currencyId;
    data['currency'] = currency;
    data['amount'] = amount;
    data['symbol'] = symbol;
    data['state'] = state;
    data['updatedTime'] = updatedTime;
    data['createdTime'] = createdTime;
    return data;
  }
}

class MSXExchangeJCHistoryModel {
  List<MSXExchangeJCHistoryListItem>? items;
  int? totalCount;
  int? pageCount;

  MSXExchangeJCHistoryModel({this.items, this.totalCount, this.pageCount});

  MSXExchangeJCHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXExchangeJCHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXExchangeJCHistoryListItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    return data;
  }
}

class MSXExchangeJCHistoryListItem {
  String? createTime;
  String? fromAmount;
  String? toAmount;
  String? id;
  String? fromCoinName;
  int? userId;
  String? feeRate;
  String? toFee;
  int? fromCoinId;
  int? createTimes;

  MSXExchangeJCHistoryListItem(
      {this.createTime,
      this.fromAmount,
      this.toAmount,
      this.id,
      this.fromCoinName,
      this.userId,
      this.feeRate,
      this.toFee,
      this.fromCoinId,
      this.createTimes});

  MSXExchangeJCHistoryListItem.fromJson(Map<String, dynamic> json) {
    createTime = json['createTime'];
    fromAmount = json['fromAmount'];
    toAmount = json['toAmount'];
    id = json['id'];
    fromCoinName = json['fromCoinName'];
    userId = json['userId'];
    feeRate = json['feeRate'];
    toFee = json['toFee'];
    fromCoinId = json['fromCoinId'];
    createTimes = json['createTimes'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createTime'] = createTime;
    data['fromAmount'] = fromAmount;
    data['toAmount'] = toAmount;
    data['id'] = id;
    data['fromCoinName'] = fromCoinName;
    data['userId'] = userId;
    data['feeRate'] = feeRate;
    data['toFee'] = toFee;
    data['fromCoinId'] = fromCoinId;
    data['createTimes'] = createTimes;
    return data;
  }
}

class MSXBillsHistoryModel {
  List<MSXBillsHistoryListItem>? items;
  bool? hasPrev;
  bool? hasNext;

  MSXBillsHistoryModel({this.items, this.hasPrev, this.hasNext});

  MSXBillsHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXBillsHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXBillsHistoryListItem.fromJson(v));
      });
    }
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    return data;
  }
}

class MSXBillsHistoryListItem {
  String? id;
  String? currency;
  String? amount;
  String? afterAmount;
  String? from;
  String? to;
  String? side;
  String? type;
  String? remark;
  int? timestamp;
  String? bizId;

  MSXBillsHistoryListItem({
    this.id,
    this.currency,
    this.amount,
    this.afterAmount,
    this.from,
    this.to,
    this.side,
    this.type,
    this.remark,
    this.timestamp,
    this.bizId,
  });

  MSXBillsHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    currency = json['currency'];
    amount = json['amount'];
    afterAmount = json['afterAmount'];
    from = json['from'];
    to = json['to'];
    side = json['side'];
    type = json['type'];
    remark = json['remark'];
    timestamp = json['timestamp'];
    bizId = json['bizId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['currency'] = currency;
    data['amount'] = amount;
    data['afterAmount'] = afterAmount;
    data['from'] = from;
    data['to'] = to;
    data['side'] = side;
    data['type'] = type;
    data['remark'] = remark;
    data['timestamp'] = timestamp;
    data['bizId'] = bizId;
    return data;
  }
}

class MSXThirdPartyPaymentsConfigModel {
  bool? limit;

  MSXThirdPartyPaymentsConfigModel({this.limit});

  MSXThirdPartyPaymentsConfigModel.fromJson(Map<String, dynamic> json) {
    limit = json['limit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['limit'] = limit;
    return data;
  }
}

class MSXOverTransactionsListModel {
  List<MSXOverTransactionsListItem>? orders;
  int? appealTrans;

  MSXOverTransactionsListModel({this.orders, this.appealTrans});

  MSXOverTransactionsListModel.fromJson(Map<String, dynamic> json) {
    if (json['orders'] != null) {
      orders = <MSXOverTransactionsListItem>[];
      json['orders'].forEach((v) {
        orders!.add(MSXOverTransactionsListItem.fromJson(v));
      });
    }
    appealTrans = json['appealTrans'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (orders != null) {
      data['orders'] = orders!.map((v) => v.toJson()).toList();
    }
    data['appealTrans'] = appealTrans;
    return data;
  }
}

class MSXOverTransactionsListItem {
  String? id;
  String? sellUserId;
  String? amount;
  String? money;
  String? symbol;
  int? createTime;
  int? status;
  MSXOverTransactionsADItem? ad;

  MSXOverTransactionsListItem(
      {this.id,
      this.sellUserId,
      this.createTime,
      this.amount,
      this.money,
      this.symbol,
      this.status,
      this.ad});

  MSXOverTransactionsListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    sellUserId = json['sellUserId'];
    createTime = json['createTime'];
    amount = json['amount'];
    money = json['money'];
    symbol = json['symbol'];
    status = json['status'];
    ad = MSXOverTransactionsADItem.fromJson(json['ad'] as Map<String, dynamic>);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['sellUserId'] = sellUserId;
    data['createTime'] = createTime;
    data['amount'] = amount;
    data['money'] = money;
    data['symbol'] = symbol;
    data['status'] = status;
    data['ad'] = ad;
    return data;
  }
}

class MSXOverTransactionsADItem {
  String? market;

  MSXOverTransactionsADItem({this.market});

  MSXOverTransactionsADItem.fromJson(Map<String, dynamic> json) {
    market = json['market'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['market'] = market;
    return data;
  }
}

class MSXFinanceHistoryModel {
  List<MSXFinanceHistoryListItem>? items;
  bool? hasPrev;
  bool? hasNext;

  MSXFinanceHistoryModel({this.items, this.hasPrev, this.hasNext});

  MSXFinanceHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXFinanceHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXFinanceHistoryListItem.fromJson(v));
      });
    }
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    return data;
  }
}

class MSXFinanceHistoryListItem {
  String? id;
  String? currency;
  String? amount;
  String? financeOrderType;
  String? productType;
  int? time;
  int? productId;
  String? remark;

  /// 类型
  String? type;

  MSXFinanceHistoryListItem({
    this.id,
    this.currency,
    this.time,
    this.amount,
    this.financeOrderType,
    this.productType,
    this.productId,
    this.remark,
    this.type,
  });

  MSXFinanceHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    currency = json['currency'];
    time = json['time'];
    amount = json['amount'];
    financeOrderType = json['financeOrderType'];
    productType = json['productType'];
    productId = tryParseToInt(json['productId']);
    remark = json['remark'];
    type = json['type'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['currency'] = currency;
    data['time'] = time;
    data['amount'] = amount;
    data['financeOrderType'] = financeOrderType;
    data['productType'] = productType;
    data['productId'] = productId;
    data['remark'] = remark;
    data['type'] = type;
    return data;
  }
}

class MSXThirdPartyChannelModel {
  int? channelId;
  int? process;
  String? channel;
  String? disclaimer;

  MSXThirdPartyChannelModel({
    this.channelId,
    this.channel,
    this.disclaimer,
    this.process,
  });

  MSXThirdPartyChannelModel.fromJson(Map<String, dynamic> json) {
    channelId = json['channelId'];
    channel = json['channel'];
    disclaimer = json['disclaimer'];
    process = json['process'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channelId'] = channelId;
    data['channel'] = channel;
    data['disclaimer'] = disclaimer;
    data['process'] = process;
    return data;
  }
}

class MSXThirdPartyChannelModelSelector {
  int? channelId;
  String? channel;

  MSXThirdPartyChannelModelSelector({
    this.channelId,
    this.channel,
  });

  MSXThirdPartyChannelModelSelector.fromJson(Map<String, dynamic> json) {
    channelId = json['channelId'];
    channel = json['channel'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['channelId'] = channelId;
    data['channel'] = channel;
    return data;
  }
}

class MSXThirdPartyListModel {
  int? totalCount;
  List<MSXThirdPartyListItem>? items;

  MSXThirdPartyListModel({this.totalCount, this.items});

  MSXThirdPartyListModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXThirdPartyListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXThirdPartyListItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['totalCount'] = totalCount;
    return data;
  }
}

class MSXThirdPartyListItem {
  String? id;
  int? createdTime;
  String? fiat;
  String? crypto;
  String? orderType;
  String? status;
  double? fiatAmount;
  double? cryptoAmount;
  String? channel;

  MSXThirdPartyListItem(
      {this.id,
      this.fiat,
      this.fiatAmount,
      this.crypto,
      this.cryptoAmount,
      this.status,
      this.createdTime,
      this.orderType,
      this.channel});

  MSXThirdPartyListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    fiat = json['fiat'];
    fiatAmount = json['fiatAmount'];
    crypto = json['crypto'];
    cryptoAmount = json['cryptoAmount'];
    orderType = json['orderType'];
    status = json['status'];
    createdTime = json['createdTime'];
    channel=json['channel'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['fiat'] = fiat;
    data['fiatAmount'] = fiatAmount;
    data['crypto'] = crypto;
    data['cryptoAmount'] = cryptoAmount;
    data['orderType'] = orderType;
    data['status'] = status;
    data['createdTime'] = createdTime;
    data['channel']=channel;
    return data;
  }
}

class MSXFundingHistoryBuyCoinItem {
  String? id;
  String? dealType;
  String? coinName;
  String? time;
  String? amount;
  String? fiatUnit;
  String? count;
  String? cryptoUnit;
  String? status;
  String? symbol;
  int? type;
  String? channel;

  MSXFundingHistoryBuyCoinItem({
    this.id,
    this.dealType,
    this.coinName,
    this.time,
    this.amount,
    this.fiatUnit,
    this.count,
    this.cryptoUnit,
    this.status,
    this.symbol,
    this.type,
    this.channel
  });
}

class MSXSpotFundsHistoryTradeResp {
  bool? hasNext;
  bool? hasPrev;
  List<MSXSpotFundsHistoryTradeItemResp>? items;

  MSXSpotFundsHistoryTradeResp({this.hasNext, this.hasPrev, this.items});

  MSXSpotFundsHistoryTradeResp.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];

    if (json['items'] != null) {
      items = <MSXSpotFundsHistoryTradeItemResp>[];
      json['items'].forEach((v) {
        items!.add(MSXSpotFundsHistoryTradeItemResp.fromJson(v));
      });
    }
  }
}

class MSXSpotFundsHistoryTradeItemResp {
  String? symbol; //交易对
  String? orderSide; //订单方向
  String? orderId; //订单号
  String? tradeId; //用于分页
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

  MSXSpotFundsHistoryTradeItemResp.fromJson(Map<String, dynamic> json) {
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
  }
}

class MSXLendHistoryModel {
  List<MSXLendHistoryListItem>? items;
  bool? hasPrev;
  bool? hasNext;

  MSXLendHistoryModel({this.items, this.hasPrev, this.hasNext});

  MSXLendHistoryModel.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXLendHistoryListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXLendHistoryListItem.fromJson(v));
      });
    }
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
  }
}

class MSXLendHistoryListItem {
  String? amount;
  String? currency;
  String? financeOrderType;
  String? id;
  int? productId;
  String? productType;
  int? time;

  MSXLendHistoryListItem(
      {this.id,
        this.currency,
        this.time,
        this.amount,
        this.financeOrderType,
        this.productType,
        this.productId});

  MSXLendHistoryListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    currency = json['currency'];
    time = json['time'];
    amount = json['amount'];
    financeOrderType = json['financeOrderType'];
    productType = json['productType'];
    productId = json['productId'];
  }
}