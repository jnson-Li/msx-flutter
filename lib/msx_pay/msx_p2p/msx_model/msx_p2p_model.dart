import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';

///OTC市场配置
class MSXP2pMarketConfigModel {
  String? c2cUserIds;
  int? coinDecimal;
  String? currency;
  String? id;
  int? isAcceptFloatPrice;
  String? market;
  String? maxAmount;
  String? maxTradeAmount;
  String? minAmount;
  String? minTradeAmount;
  int? moneyDecimal;
  int? priceDecimal;
  String? symbol;
  String? makerBuyFee;
  String? makerSellFee;
  String? takerBuyFee;
  String? takerSellFee;
  bool? merchantEnabled;
  String? colorCode;

  MSXP2pMarketConfigModel(
      {this.symbol,
      this.c2cUserIds,
      this.coinDecimal,
      this.currency,
      this.id,
      this.isAcceptFloatPrice,
      this.makerBuyFee,
      this.makerSellFee,
      this.market,
      this.maxAmount,
      this.maxTradeAmount,
      this.merchantEnabled,
      this.minAmount,
      this.minTradeAmount,
      this.moneyDecimal,
      this.priceDecimal,
      this.takerBuyFee,
      this.takerSellFee});

  MSXP2pMarketConfigModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    c2cUserIds = json['c2cUserIds'];
    coinDecimal = json['coinDecimal'];
    currency = json['currency'];
    id = json['id'];
    isAcceptFloatPrice = json['isAcceptFloatPrice'];
    makerBuyFee = json['makerBuyFee'];
    makerSellFee = json['makerSellFee'];
    market = json['market'];
    maxAmount = json['maxAmount'];
    maxTradeAmount = json['maxTradeAmount'];
    merchantEnabled = json['merchantEnabled'];
    minAmount = json['minAmount'];
    minTradeAmount = json['minTradeAmount'];
    moneyDecimal = json['moneyDecimal'];
    priceDecimal = json['priceDecimal'];
    takerBuyFee = json['takerBuyFee'];
    takerSellFee = json['takerSellFee'];
  }
}

///OTC订单详情
class MSXP2pOrderDetailModel {
  String? id;
  String? symbol;
  int? types; // 0 -卖，1-买  ---针对商家
  String? amount;
  String? money;
  String? price;
  String? buyUserId;
  String? sellUserId;
  int? receiptTime;
  int? createTime;
  int? endTime;
  int? repayTime;
  String? makeUserId;
  MSXP2pOrderStatus? status;
  String? type; //类型：1-jc;2-uuex
  String? takerFee; //吃单手续费
  String? makerFee; //挂单手续费
  int? appealLimitTime; //申诉限制时间
  int? confirmLimitTime; //确认限制时间
  int? receiptLimitTime; //接单限制时间
  int? repayLimitTime; //支付限制时间
  List<MSXP2pPayMethodModel>? pays;
  MSXP2pUserModel? user;
  MSXAdModel? ad;

  MSXP2pOrderDetailModel(
      {this.id,
      this.symbol,
      this.ad,
      this.amount,
      this.appealLimitTime,
      this.buyUserId,
      this.confirmLimitTime,
      this.createTime,
      this.endTime,
      this.makerFee,
      this.money,
      this.pays,
      this.price,
      this.receiptLimitTime,
      this.receiptTime,
      this.repayLimitTime,
      this.repayTime,
      this.sellUserId,
      this.status,
      this.takerFee,
      this.type,
      this.types,
      this.user,
      this.makeUserId,
      });

  MSXP2pOrderDetailModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    symbol = json['symbol'];
    ad = MSXAdModel.fromJson(json['ad']);
    amount = json['amount'];
    appealLimitTime = json['appealLimitTime'];
    buyUserId = json['buyUserId'];
    confirmLimitTime = json['confirmLimitTime'];
    createTime = json['createTime'];
    endTime = json['endTime'];
    makerFee = json['makerFee'];
    money = json['money'];
    makeUserId=json['makeUserId'];
    final paysJson = json['pays'];
    if (paysJson is List) {
      pays = paysJson
          .mapNotNull((element) => MSXP2pPayMethodModel.fromJson(element))
          .toList();
    }
    price = json['price'];
    receiptLimitTime = json['receiptLimitTime'];
    receiptTime = json['receiptTime'];
    repayLimitTime = json['repayLimitTime'];
    repayTime = json['repayTime'];
    sellUserId = json['sellUserId'];
    status = MSXP2pOrderStatus.fromInt(json['status'].toInt());
    takerFee = json['takerFee'];
    type = json['type'];
    types = json['types'];
    user = MSXP2pUserModel.fromJson(json['user']);
  }
}

class MSXAdModel {
  String? market;
  MSXP2pUserModel? user;

  MSXAdModel({this.market, this.user});

  MSXAdModel.fromJson(Map<String, dynamic> json) {
    market = json['market'];
    user = MSXP2pUserModel.fromJson(json['user']);
  }
}

class MSXP2pUserModel {
  MSXSimpleModel? simple;

  MSXP2pUserModel({this.simple});

  MSXP2pUserModel.fromJson(Map<String, dynamic> json) {
    simple = MSXSimpleModel.fromJson(json['simple']);
  }
}

class MSXSimpleModel {
  String? realName;
  String? nickName;
  String? userId;
  String? userName;
  String? mobile;
  int? followStatus;
  int? userType;

  MSXSimpleModel(
      {this.mobile, this.nickName, this.realName, this.userId, this.userName,this.followStatus,this.userType});

  MSXSimpleModel.fromJson(Map<String, dynamic> json) {
    realName = json['realName'];
    nickName = json['nickName'];
    userId = json['userId']?.toString();
    mobile = json['mobile'];
    userName = json['userName'];
    followStatus=json['followStatus'];
    userType=json['userType'];
  }
}

class MSXP2pPayMethodModel {
  String? icon;
  String? id;
  int? payId;
  String? payName;
  String? realName;
  int? status;
  String? userId;
  List<MSXColumnModel>? columns;
  bool? select;

  MSXP2pPayMethodModel.fromJson(Map<String, dynamic> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    icon = json['icon'];
    payId = json['payId'];
    payName = json['payName'];
    realName = json['realName'];
    status = json['status'];
    userId =
        (json['userId'] is int) ? json['userId'].toString() : json['userId'];
    final columnsJson = json['columns'];
    if (columnsJson is List) {
      columns = columnsJson
          .mapNotNull((element) => MSXColumnModel.fromJson(element))
          .toList();
    }
  }
}

class MSXColumnModel {
  String? columnId;
  String? columnValue;
  String? id;
  int? type;
  String? columnName;
  int? isMust;
  int? sort;

  MSXColumnModel(
      {this.id,
      this.columnId,
      this.columnName,
      this.columnValue,
      this.isMust,
      this.type,
      this.sort});

  MSXColumnModel.fromJson(Map<String, dynamic> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    columnId = (json['columnId'] is int)
        ? json['columnId'].toString()
        : json['columnId'];
    columnName = json['columnName'];
    columnValue = json['columnValue'];
    isMust = json['isMust'];
    try {
      type = json['type'];
      sort = json['sort'];
    } catch (e) {
      logger.e('$e');
    }
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['id'] = id;
    data['columnId'] = columnId;
    data['columnName'] = columnName;
    data['columnValue'] = columnValue;
    data['isMust'] = isMust;
    data['type'] = type;
    data['sort'] = sort;
    return data;
  }
}

class MSXPublicKeyModel {
  String? passwdId;
  String? publicKey;

  MSXPublicKeyModel({this.passwdId, this.publicKey});

  MSXPublicKeyModel.fromJson(Map<String, dynamic> json) {
    passwdId = json['passwdId'];
    publicKey = json['publicKey'];
  }
}

class MSXAppealTypeModel {
  List<MSXAppealTypeDataModel>? uuex;
  List<MSXAppealTypeDataModel>? jc;

  MSXAppealTypeModel({this.uuex, this.jc});

  MSXAppealTypeModel.fromJson(Map<String, dynamic> json) {
    var uuexJson = json['uuex'];
    if (uuexJson is Map) {
      List<MSXAppealTypeDataModel> uuexTemp = [];
      uuexJson.forEach((key, value) {
        uuexTemp.add(MSXAppealTypeDataModel(type: key, content: value));
      });
      uuex = uuexTemp;
    }
    var jcJson = json['jc'];
    if (jcJson is Map) {
      List<MSXAppealTypeDataModel> jcTemp = [];
      jcJson.forEach((key, value) {
        jcTemp.add(MSXAppealTypeDataModel(type: key, content: value));
      });
      jc = jcTemp;
    }
  }
}

class MSXAppealTypeDataModel {
  String? type;
  String? content;

  MSXAppealTypeDataModel({this.type, this.content});
}

class MSXAppealDetailModel {
  MSXAppealModel? appeal;

  MSXAppealDetailModel({this.appeal});

  MSXAppealDetailModel.fromJson(Map<String, dynamic> json) {
    appeal = MSXAppealModel.fromJson(json['appeal']);
  }
}

class MSXAppealModel {
  MSXAppealInfoModel? appealInfo;
  List<MSXAppealproofsModel>? appealproofs;

  MSXAppealModel({this.appealInfo, this.appealproofs});

  MSXAppealModel.fromJson(Map<String, dynamic> json) {
    appealInfo = MSXAppealInfoModel.fromJson(json['appealInfo']);
    var appealproofsJson = json['appealproofs'];
    if (appealproofsJson != null) {
      appealproofs = <MSXAppealproofsModel>[];
      appealproofsJson.forEach((v) {
        appealproofs!.add(MSXAppealproofsModel.fromJson(v));
      });
    }
  }
}

class MSXAppealInfoModel {
  int? createTime;
  String? id;
  String? message;
  int? appealReason;

  MSXAppealInfoModel({this.createTime, this.id, this.message, this.appealReason});

  MSXAppealInfoModel.fromJson(Map<String, dynamic> json) {
    createTime = json['createTime'];
    id = json['id'];
    message = json['message'];
    appealReason = json['appealReason'];
  }
}

class MSXAppealproofsModel {
  String? images;
  int? createTime;
  String? message;

  MSXAppealproofsModel({this.images, this.createTime, this.message});

  MSXAppealproofsModel.fromJson(Map<String, dynamic> json) {
    images = json['images'];
    createTime = json['createTime'];
    message = json['message'];
  }
}

class MSXP2pMessageModel {
  List<MSXP2pMessageItem>? items;
  int? totalCount;

  MSXP2pMessageModel.fromJson(Map<String, dynamic> json) {
    var itemsJson = json['items'];
    if (itemsJson != null) {
      items = <MSXP2pMessageItem>[];
      itemsJson.forEach((v) {
        items!.add(MSXP2pMessageItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
  }
}

class MSXP2pMessageItem {
  String? contentStr;
  int? createTime;
  num? messageId;
  num? orderId;
  num? receiveUserId;
  num? sendUserId;
  int? type;
  String? videoThumb;

  // String? businessType;
  // int source = 0; // 0:来自历史消息，接口请求，直接显示系统语言，1:来自ws，返回的key，用key客户端自己翻译

  MSXP2pMessageItem.fromJson(Map<String, dynamic> json) {
    contentStr = json['contentStr'];
    createTime = json['createTime'];
    messageId = json['messageId'];
    orderId = json['orderId'];
    receiveUserId = json['receiveUserId'];
    sendUserId = json['sendUserId'];
    type = json['type'];
    if (type == 3) {
      VideoThumbnail.thumbnailFile(
              video: contentStr ?? '', imageFormat: ImageFormat.JPEG)
          .then((value) {
        videoThumb = value;
      });
    }
    // businessType = json['businessType'];
  }
}

class MSXCurrencyListModel {
  String? enName;
  String? cnName;
  String? symbol;
  bool? isUserDefault;

  MSXCurrencyListModel.fromJson(Map<String, dynamic> json) {
    enName = json['enName'];
    cnName = json['cnName'];
    symbol = json['symbol'];
  }
}

class MSXP2pUserInfoModel {
  MSXMerchantModel? merchant;
  MSXP2pSimpleModel? simple;

  MSXP2pUserInfoModel.fromJson(Map<String, dynamic> json) {
    merchant = MSXMerchantModel.fromJson(json['merchant']);
    simple = MSXP2pSimpleModel.fromJson(json['simple']);
  }
}

class MSXMerchantModel {
  int? tradeCount; //交易量
  int? winAppealCount; //胜诉量
  String? passAvgTime; //放行时间
  int? beAppealCount; //申诉量
  int? loseAppealCount; //败诉量
  int? appealCount; //申诉量
  num? tradeRate; //成交率
  /// vip等级
  int? vipLevel;

  /// 每日可收购额度
  String? dailyBuyAmount;

  /// 每日可出售额度
  String? dailySellAmount;

  /// 当日已购买额度
  String? buyAmount;

  /// 当日已出售额度
  String? sellAmount;

  /// 等级
  MSXBusinessLevelType? get levelType {
    return MSXBusinessLevelType.fromLevel(vipLevel);
  }

  MSXMerchantModel.fromJson(Map<String, dynamic> json) {
    tradeCount = json['tradeCount'];
    winAppealCount = json['winAppealCount'];
    passAvgTime = json['passAvgTime'];
    beAppealCount = json['beAppealCount'];
    loseAppealCount = json['loseAppealCount'];
    appealCount = json['appealCount'];
    tradeRate = json['tradeRate'];
    vipLevel = json['vipLevel'];
    dailyBuyAmount = json['dailyBuyAmount'];
    dailySellAmount = json['dailySellAmount'];
    buyAmount = json['buyAmount'];
    sellAmount = json['sellAmount'];
  }
}

class MSXP2pSimpleModel {
  String? nickName;
  String? userName;
  String? applyMemo;
  String? realName;
  int? createTime;
  int? userType; // 3是商家
  int? applyStatus; //8未提交   3 审核失败  1审核中 2审核成功
  /// vip等级
  int? vipLevel;

  /// 等级
  MSXBusinessLevelType? get levelType {
    return MSXBusinessLevelType.fromLevel(vipLevel);
  }

  MSXP2pSimpleModel.fromJson(Map<String, dynamic> json) {
    nickName = json['nickName'];
    userName = json['userName'];
    applyMemo = json['applyMemo'];
    realName = json['realName'];
    createTime = json['createTime'];
    userType = json['userType'];
    applyStatus = json['applyStatus'];
    vipLevel = json['vipLevel'];
  }

  //是否是商家
  bool isBusiness() {
    return userType == 3;
  }
}

class MSXAdvModel {
  /// 法币符号
  String? symbol;

  /// 交易类型 0、卖 1、买 //1:买，0：卖,貌似针对于商家
  int? types;

  /// 实际可以交易的数量(减去手续费)
  String? amount;

  /// 支付类型
  String? repayTypes;

  /// 最高最低价格
  num? limitPrice;

  /// 最大交易数量
  num? maxTradeAmount;

  /// 备注
  String? memo;
  String? userId;

  /// 市场
  String? market;

  /// 最小交易数量
  num? minTradeAmount;

  /// 价格
  num? price;

  /// 广告分享
  String? shareCode;

  /// 浮动价格设置
  num? floatRate;

  /// 调价幅度
  num? priceAdjustmentRange;
  String? id;
  MSXP2pUserInfoModel? user;
  int? status;

  /// 承兑商name
  String? acceptorName;

  /// 类型：1-jc;2-uuex
  String? type;

  /// 承兑商id
  String? acceptorId;
  int? floatModel;
  int? acceptModel;

  /// 最小交易金额
  String? minAmount;

  /// 最大交易金额
  String? maxAmount;

  /// 法币
  String? fiat;

  /// 是否允许下单
  bool? isEnabledOrder;

  /// 支付方式（仅payName，icon 有值）
  List<MSXP2pPayMethodModel>? pays;

  /// 下单限制原因
  MSXAdvertLimitInfo? advertLimitInfo;

  MSXAdvModel({
    this.symbol,
    this.types,
    this.amount,
    this.repayTypes,
    this.limitPrice,
    this.maxTradeAmount,
    this.memo,
    this.userId,
    this.market,
    this.minTradeAmount,
    this.price,
    this.shareCode,
    this.floatRate,
    this.priceAdjustmentRange,
    this.id,
    this.user,
    this.status,
    this.acceptorName,
    this.type,
    this.acceptorId,
    this.floatModel,
    this.acceptModel,
    this.minAmount,
    this.maxAmount,
    this.fiat,
    this.isEnabledOrder,
    this.pays,
    this.advertLimitInfo,
  });

  MSXAdvModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    types = json['types'];
    amount = json['amount'];
    repayTypes = json['repayTypes'];
    limitPrice = json['limitPrice'];
    maxTradeAmount = json['maxTradeAmount'];
    memo = json['memo'];
    userId = json['userId']?.toString();
    market = json['market'];
    minTradeAmount = json['minTradeAmount'];
    shareCode = json['shareCode'];
    price = json['price'];
    floatRate = json['floatRate'];
    priceAdjustmentRange = json['priceAdjustmentRange'];
    id = json['id']?.toString();
    if (json['user'] != null) {
      user = MSXP2pUserInfoModel.fromJson(json['user']);
    }
    status = json['status'];
    acceptorName = json['acceptorName'];
    type = json['type'];
    acceptorId = json['acceptorId'];
    floatModel = json['floatModel'];
    acceptModel = json['acceptModel'];
    minAmount = json['minAmount']; //最小交易金额
    maxAmount = json['maxAmount']; //最大交易金额
    fiat = json['fiat'];
    isEnabledOrder = json['isEnabledOrder'];
    var paysJson = json['pays'];
    if (paysJson is List) {
      pays = paysJson
          .mapNotNull((element) => MSXP2pPayMethodModel.fromJson(element))
          .toList();
    }
    final advertLimitJson = json['advertLimitInfo'];
    if (advertLimitJson != null) {
      advertLimitInfo = MSXAdvertLimitInfo.fromJson(advertLimitJson);
    }
  }
}

class MSXAdvertLimitInfo {
  String? limitValue;
  int? limitType;

  MSXAdvertLimitInfo.fromJson(Map<String, dynamic> json) {
    limitValue = json['limitValue'];
    limitType = json['limitType'];
  }
}

/// 下单提交数据结构
class MSXP2pEntrustDTO {
  /// 广告id
  String adId;

  /// 金额
  String amount;

  /// 购买类型：0-是按数量购买；1-是按金额购买
  String buyTypes;

  /// 类型：1-jc；2-uuex
  String type;

  /// 承兑商id
  String acceptorId;

  /// 承兑商名称
  String acceptorName;

  /// 交易对名称
  String market;

  /// 价格
  String price;

  /// 交易类型：0-卖；1-买
  String types;

  /// 支付方式id
  String payId;

  MSXP2pEntrustDTO({
    required this.adId,
    required this.amount,
    required this.buyTypes,
    required this.type,
    required this.acceptorId,
    required this.acceptorName,
    required this.market,
    required this.price,
    required this.types,
    required this.payId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['adId'] = adId;
    if (buyTypes == '0') {
      data['amount'] = amount;
    } else if (buyTypes == '1') {
      data['money'] = amount;
    }
    data['type'] = type;
    data['acceptorId'] = acceptorId;
    data['acceptorName'] = acceptorName;
    data['market'] = market;
    data['price'] = price;
    data['types'] = types;
    data['isNew'] = 1;
    data['payId'] = payId;
    return data;
  }
}

class MSXP2pTradeTypeModel {
  int? id;
  String? payName;
  String? icon;
  bool? select;

  MSXP2pTradeTypeModel({this.id, this.payName, this.icon, this.select});

  MSXP2pTradeTypeModel.fromJson(Map<String, dynamic> json,
      {MSXP2pTradeTypeModel? model}) {
    id = json['id'];
    payName = json['payName'];
    icon = json['icon'];
    select = model?.id == id ? model?.id != null : false;
  }
}

class MSXInputAdvInfo {
  String? id;
  MSXP2pMarketConfigModel? p2pMarketConfigModel; //当前市场配置
  MSXP2pSide? side; //交易方向
  // String? market; //交易市场,在当前市场配置里有
  String? amount; //购买/出售 数量
  String? fee; //挂单手续费
  String? feeRate; //挂单手续费率
  String? minTradeAmount; //单笔最小数量
  String? maxTradeAmount; //单笔最大数量
  MSXP2pPricingMethod? pricingMethod; //定价方式
  String? price; //购买/出售 价格
  MSXP2pFloatingMode? floatingMode; //浮动方式
  String? floatPrice; //浮动金额
  String? floatRate; //浮动比例
  String? hidePrice; //隐藏金额
  List<MSXP2pPayMethodModel>? payList; //收款方式
  String? memo; //备注

  MSXInputAdvInfo({
    this.id,
    this.p2pMarketConfigModel,
    this.side,
    // this.market,
    this.amount,
    this.fee,
    this.feeRate,
    this.minTradeAmount,
    this.maxTradeAmount,
    this.pricingMethod,
    this.price,
    this.floatingMode,
    this.floatPrice,
    this.floatRate,
    this.hidePrice,
    this.payList,
    this.memo,
  });
}

class MSXUpLoadFileChatModel {
  String? filePath;
  String? channelFileUrl;
  String? fileUrl;

  MSXUpLoadFileChatModel({this.filePath, this.channelFileUrl, this.fileUrl});

  MSXUpLoadFileChatModel.fromJson(Map<String, dynamic> json) {
    filePath = json['filePath'];
    channelFileUrl = json['channelFileUrl'];
    fileUrl = json['fileUrl'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['filePath'] = filePath;
    data['channelFileUrl'] = channelFileUrl;
    data['fileUrl'] = fileUrl;
    return data;
  }
}

class MSXC2cOrderStatus {
  int? id;
  String? name;

  MSXC2cOrderStatus({this.id, this.name});
}

class MSXC2cPriceStatus {
  int? id;
  String? name;

  MSXC2cPriceStatus({this.id, this.name});
}

class MSXMineItem {
  int? id;
  String? name;

  MSXMineItem(this.id, this.name);
}
