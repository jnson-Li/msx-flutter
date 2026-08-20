
class MSXC2cMsgModel {
  MSXC2cMsgModel({
      this.pageCount, 
      this.totalCount, 
      this.items,});

  MSXC2cMsgModel.fromJson(dynamic json) {
    pageCount = json['pageCount'];
    totalCount = json['totalCount'];
    if (json['items'] != null) {
      items = [];
      json['items'].forEach((v) {
        items?.add(MSXC2cMsgItem.fromJson(v));
      });
    }
  }
  int? pageCount;
  String? totalCount;
  List<MSXC2cMsgItem>? items;
  MSXC2cMsgModel copyWith({  int? pageCount,
  String? totalCount,
  List<MSXC2cMsgItem>? items,
}) => MSXC2cMsgModel(  pageCount: pageCount ?? this.pageCount,
  totalCount: totalCount ?? this.totalCount,
  items: items ?? this.items,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['pageCount'] = pageCount;
    map['totalCount'] = totalCount;
    if (items != null) {
      map['items'] = items?.map((v) => v.toJson()).toList();
    }
    return map;
  }

}
class MSXC2cMsgItem {
  MSXC2cMsgItem({
      this.orderType,
      this.symbol, 
      this.preStatus, 
      this.otcMarketId, 
      this.buyUserId, 
      this.receiptTime, 
      this.sellUserId, 
      this.price, 
      this.id, 
      this.unReadCount, 
      this.channelId, 
      this.makeUserId, 
      this.amount, 
      this.repayTime, 
      this.ad, 
      this.message, 
      this.adId, 
      this.money, 
      this.cancelTime, 
      this.createTime, 
      this.buyUserName, 
      this.endTime, 
      this.user, 
      this.sellUserName, 
      this.status,});

  MSXC2cMsgItem.fromJson(dynamic json) {
    orderType=json['orderType'];
    symbol = json['symbol'];
    preStatus = json['preStatus'];
    otcMarketId = json['otcMarketId'];
    buyUserId = json['buyUserId'];
    receiptTime = json['receiptTime'];
    sellUserId = json['sellUserId'];
    price = json['price'];
    id = json['id'];
    unReadCount = json['unReadCount'];
    channelId = json['channelId'];
    makeUserId = json['makeUserId'];
    amount = json['amount'];
    repayTime = json['repayTime'];
    ad = json['ad'] != null ? MSXAd.fromJson(json['ad']) : null;
    message = json['message'] != null ? MSXMessage.fromJson(json['message']) : null;
    adId = json['adId'];
    money = json['money'];
    cancelTime = json['cancelTime'];
    createTime = json['createTime'];
    buyUserName = json['buyUserName'];
    endTime = json['endTime'];
    user = json['user'] != null ? MSXUser.fromJson(json['user']) : null;
    sellUserName = json['sellUserName'];
    status = json['status'];
  }
  String? orderType;
  String? symbol;
  int? preStatus;
  String? otcMarketId;
  String? buyUserId;
  int? receiptTime;
  String? sellUserId;
  String? price;
  String? id;
  String? unReadCount;
  String? channelId;
  String? makeUserId;
  String? amount;
  int? repayTime;
  MSXAd? ad;
  MSXMessage? message;
  String? adId;
  String? money;
  int? cancelTime;
  int? createTime;
  String? buyUserName;
  int? endTime;
  MSXUser? user;
  String? sellUserName;
  int? status;
MSXC2cMsgItem copyWith({  String? symbol,
  int? preStatus,
  String? otcMarketId,
  String? buyUserId,
  int? receiptTime,
  String? sellUserId,
  String? price,
  String? id,
  String? unReadCount,
  String? channelId,
  String? makeUserId,
  String? amount,
  int? repayTime,
  MSXAd? ad,
  MSXMessage? message,
  String? adId,
  String? money,
  int? cancelTime,
  int? createTime,
  String? buyUserName,
  int? endTime,
  MSXUser? user,
  String? sellUserName,
  int? status,
}) => MSXC2cMsgItem(
  orderType: orderType??this.orderType,
  symbol: symbol ?? this.symbol,
  preStatus: preStatus ?? this.preStatus,
  otcMarketId: otcMarketId ?? this.otcMarketId,
  buyUserId: buyUserId ?? this.buyUserId,
  receiptTime: receiptTime ?? this.receiptTime,
  sellUserId: sellUserId ?? this.sellUserId,
  price: price ?? this.price,
  id: id ?? this.id,
  unReadCount: unReadCount ?? this.unReadCount,
  channelId: channelId ?? this.channelId,
  makeUserId: makeUserId ?? this.makeUserId,
  amount: amount ?? this.amount,
  repayTime: repayTime ?? this.repayTime,
  ad: ad ?? this.ad,
  message: message ?? this.message,
  adId: adId ?? this.adId,
  money: money ?? this.money,
  cancelTime: cancelTime ?? this.cancelTime,
  createTime: createTime ?? this.createTime,
  buyUserName: buyUserName ?? this.buyUserName,
  endTime: endTime ?? this.endTime,
  user: user ?? this.user,
  sellUserName: sellUserName ?? this.sellUserName,
  status: status ?? this.status,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['orderType']=orderType;
    map['symbol'] = symbol;
    map['preStatus'] = preStatus;
    map['otcMarketId'] = otcMarketId;
    map['buyUserId'] = buyUserId;
    map['receiptTime'] = receiptTime;
    map['sellUserId'] = sellUserId;
    map['price'] = price;
    map['id'] = id;
    map['unReadCount'] = unReadCount;
    map['channelId'] = channelId;
    map['makeUserId'] = makeUserId;
    map['amount'] = amount;
    map['repayTime'] = repayTime;
    if (ad != null) {
      map['ad'] = ad?.toJson();
    }
    if (message != null) {
      map['message'] = message?.toJson();
    }
    map['adId'] = adId;
    map['money'] = money;
    map['cancelTime'] = cancelTime;
    map['createTime'] = createTime;
    map['buyUserName'] = buyUserName;
    map['endTime'] = endTime;
    if (user != null) {
      map['user'] = user?.toJson();
    }
    map['sellUserName'] = sellUserName;
    map['status'] = status;
    return map;
  }

}

/// merchant : {"passAvgTime":"0","tradeCount":0,"winAppealCount":0,"beAppealCount":0,"loseAppealCount":0,"tradeRate":0.0,"appealCount":0}
/// simple : {"realName":"wlj","nickName":"w*************@163.com","mobile":"18401431742","userType":1,"userName":"wanglijian1214@163.com","userId":"13634446348"}

class MSXUser {
  MSXUser({
      this.merchant,
      this.simple,});

  MSXUser.fromJson(dynamic json) {
    merchant = json['merchant'] != null ? MSXMerchant.fromJson(json['merchant']) : null;
    simple = json['simple'] != null ? MSXSimple.fromJson(json['simple']) : null;
  }
  MSXMerchant? merchant;
  MSXSimple? simple;
MSXUser copyWith({  MSXMerchant? merchant,
  MSXSimple? simple,
}) => MSXUser(  merchant: merchant ?? this.merchant,
  simple: simple ?? this.simple,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (merchant != null) {
      map['merchant'] = merchant?.toJson();
    }
    if (simple != null) {
      map['simple'] = simple?.toJson();
    }
    return map;
  }

}

/// realName : "wlj"
/// nickName : "w*************@163.com"
/// mobile : "18401431742"
/// userType : 1
/// userName : "wanglijian1214@163.com"
/// userId : "13634446348"

class MSXSimple {
  MSXSimple({
      this.realName,
      this.nickName,
      this.mobile,
      this.userType,
      this.userName,
      this.userId,});

  MSXSimple.fromJson(dynamic json) {
    realName = json['realName'];
    nickName = json['nickName'];
    mobile = json['mobile'];
    userType = json['userType'];
    userName = json['userName'];
    userId = json['userId'];
  }
  String? realName;
  String? nickName;
  String? mobile;
  int? userType;
  String? userName;
  String? userId;
MSXSimple copyWith({  String? realName,
  String? nickName,
  String? mobile,
  int? userType,
  String? userName,
  String? userId,
}) => MSXSimple(  realName: realName ?? this.realName,
  nickName: nickName ?? this.nickName,
  mobile: mobile ?? this.mobile,
  userType: userType ?? this.userType,
  userName: userName ?? this.userName,
  userId: userId ?? this.userId,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['realName'] = realName;
    map['nickName'] = nickName;
    map['mobile'] = mobile;
    map['userType'] = userType;
    map['userName'] = userName;
    map['userId'] = userId;
    return map;
  }

}

class MSXMerchant {
  MSXMerchant({
      this.passAvgTime,
      this.tradeCount,
      this.winAppealCount,
      this.beAppealCount,
      this.loseAppealCount,
      this.tradeRate,
      this.appealCount,});

  MSXMerchant.fromJson(dynamic json) {
    passAvgTime = json['passAvgTime'];
    tradeCount = json['tradeCount'];
    winAppealCount = json['winAppealCount'];
    beAppealCount = json['beAppealCount'];
    loseAppealCount = json['loseAppealCount'];
    tradeRate = json['tradeRate'];
    appealCount = json['appealCount'];
  }
  String? passAvgTime;
  int? tradeCount;
  int? winAppealCount;
  int? beAppealCount;
  int? loseAppealCount;
  double? tradeRate;
  int? appealCount;
MSXMerchant copyWith({  String? passAvgTime,
  int? tradeCount,
  int? winAppealCount,
  int? beAppealCount,
  int? loseAppealCount,
  double? tradeRate,
  int? appealCount,
}) => MSXMerchant(  passAvgTime: passAvgTime ?? this.passAvgTime,
  tradeCount: tradeCount ?? this.tradeCount,
  winAppealCount: winAppealCount ?? this.winAppealCount,
  beAppealCount: beAppealCount ?? this.beAppealCount,
  loseAppealCount: loseAppealCount ?? this.loseAppealCount,
  tradeRate: tradeRate ?? this.tradeRate,
  appealCount: appealCount ?? this.appealCount,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['passAvgTime'] = passAvgTime;
    map['tradeCount'] = tradeCount;
    map['winAppealCount'] = winAppealCount;
    map['beAppealCount'] = beAppealCount;
    map['loseAppealCount'] = loseAppealCount;
    map['tradeRate'] = tradeRate;
    map['appealCount'] = appealCount;
    return map;
  }

}

/// sendUserId : "0"
/// receiveUserId : "13634446348"
/// orderId : "117624"
/// createTime : 1747289277000
/// messageId : "428090"
/// state : 1
/// contentStr : "下单成功，请及时付款"
/// type : 1

class MSXMessage {
  MSXMessage({
      this.sendUserId,
      this.receiveUserId,
      this.orderId,
      this.createTime,
      this.messageId,
      this.state,
      this.contentStr,
      this.type,});

  MSXMessage.fromJson(dynamic json) {
    sendUserId = json['sendUserId'];
    receiveUserId = json['receiveUserId'];
    orderId = json['orderId'];
    createTime = json['createTime'];
    messageId = json['messageId'];
    state = json['state'];
    contentStr = json['contentStr'];
    type = json['type'];
  }
  String? sendUserId;
  String? receiveUserId;
  String? orderId;
  int? createTime;
  String? messageId;
  int? state;
  String? contentStr;
  int? type;
MSXMessage copyWith({  String? sendUserId,
  String? receiveUserId,
  String? orderId,
  int? createTime,
  String? messageId,
  int? state,
  String? contentStr,
  int? type,
}) => MSXMessage(  sendUserId: sendUserId ?? this.sendUserId,
  receiveUserId: receiveUserId ?? this.receiveUserId,
  orderId: orderId ?? this.orderId,
  createTime: createTime ?? this.createTime,
  messageId: messageId ?? this.messageId,
  state: state ?? this.state,
  contentStr: contentStr ?? this.contentStr,
  type: type ?? this.type,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['sendUserId'] = sendUserId;
    map['receiveUserId'] = receiveUserId;
    map['orderId'] = orderId;
    map['createTime'] = createTime;
    map['messageId'] = messageId;
    map['state'] = state;
    map['contentStr'] = contentStr;
    map['type'] = type;
    return map;
  }

}

class MSXAd {
  MSXAd({
      this.market,
      this.user,});

  MSXAd.fromJson(dynamic json) {
    market = json['market'];
    user = json['user'] != null ? MSXUser.fromJson(json['user']) : null;
  }
  String? market;
  MSXUser? user;
MSXAd copyWith({  String? market,
  MSXUser? user,
}) => MSXAd(  market: market ?? this.market,
  user: user ?? this.user,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['market'] = market;
    if (user != null) {
      map['user'] = user?.toJson();
    }
    return map;
  }

}

