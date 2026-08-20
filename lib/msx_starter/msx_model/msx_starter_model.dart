//服务器时间
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_model.dart';
import 'package:msx/msx_common/msx_int_extension.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';

class MSXServiceTime {
  int? serverTime;

  MSXServiceTime({this.serverTime});

  MSXServiceTime.fromJson(Map<String, dynamic> json) {
    serverTime = json['serverTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['serverTime'] = serverTime;
    return data;
  }
}

//jcStarter列表数据类
class MSXStarterIeoList {
  /// 历史最高涨幅 已经乘100 直接显示
  num? allTimeHigh;

  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 当前时间
  int? currentTime;

  // 数量小数位
  int? decimalOfNumber;

  // 结束时间
  int? endTime;

  /// 是否为首发
  bool? firstIssue;
  int? id;

  // 项目名称
  String? name;

  /// 新手专享
  bool? noviceExclusive;

  // 项目简述
  String? overview;

  // 参与人数
  int? participantNum;

  // 图片路径
  String? posterImg;

  // 单价
  num? price;

  // 实际进度
  num? rate;

  // 已售/募集总额
  num? sold;

  // 开始时间
  int? startTime;

  // 预申购开始时间
  int? subscribeStartTime;

  // 出售数量
  num? totals;

  /// jc专享
  bool? jcExclusive;

  MSXStarterIeoList({
    this.allTimeHigh,
    this.configFormName,
    this.currencyPay,
    this.currencyReceive,
    this.currentTime,
    this.decimalOfNumber,
    this.endTime,
    this.firstIssue,
    this.id,
    this.name,
    this.noviceExclusive,
    this.overview,
    this.participantNum,
    this.posterImg,
    this.price,
    this.rate,
    this.sold,
    this.startTime,
    this.subscribeStartTime,
    this.totals,
    this.jcExclusive,
  });

  MSXStarterIeoList.fromJson(Map<String, dynamic> json) {
    allTimeHigh = json['allTimeHigh'];
    configFormName = MSXLaunchpadProductType.fromString(json['configFormName']);
    currencyPay = json['currencyPay'];
    currencyReceive = json['currencyReceive'];
    currentTime = json['currentTime'];
    decimalOfNumber = json['decimalOfNumber'];
    endTime = json['endTime'];
    firstIssue = json['firstIssue'];
    id = json['id'];
    name = json['name'];
    noviceExclusive = json['noviceExclusive'];
    overview = json['overview'];
    participantNum = json['participantNum'];
    posterImg = json['posterImg'];
    price = tryParseToNum(json['price']);
    rate = json['rate'];
    sold = json['sold'];
    startTime = json['startTime'];
    subscribeStartTime = json['subscribeStartTime'];
    totals = json['totals'];
    jcExclusive = json['jcExclusive'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['allTimeHigh'] = allTimeHigh;
    data['configFormName'] = configFormName?.value;
    data['currencyPay'] = currencyPay;
    data['currencyReceive'] = currencyReceive;
    data['currentTime'] = currentTime;
    data['decimalOfNumber'] = decimalOfNumber;
    data['endTime'] = endTime;
    data['firstIssue'] = firstIssue;
    data['id'] = id;
    data['name'] = name;
    data['noviceExclusive'] = noviceExclusive;
    data['overview'] = overview;
    data['participantNum'] = participantNum;
    data['posterImg'] = posterImg;
    data['price'] = price;
    data['rate'] = rate;
    data['sold'] = sold;
    data['startTime'] = startTime;
    data['subscribeStartTime'] = subscribeStartTime;
    data['totals'] = totals;
    data['jcExclusive'] = jcExclusive;
    return data;
  }
}

//jc-starter详情页面
class MSXIeoConfigDetail {
  // admin设置的完成进度
  num? adminAmount;

  // 认购类型 1:抢购，2:申购
  num? applyType;

  /// 资产限制
  List<MSXAssetLimit>? assetLimits;

  // 是否显示认购条件 / 认购条件开关
  bool? conditionSwitch;

  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 项目详情
  String? content;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 当前时间
  int? currentTime;

  // 数量小数位
  int? decimalOfNumber;

  // 项目介绍
  String? description;

  // 结束时间
  int? endTime;

  // facebook网址
  String? facebook;

  // 是否为首发
  bool? firstIssue;

  int? id;

  /// 锁仓考察结束时间
  int? investigateEndTime;

  /// 锁仓考察开始时间
  int? investigateStartTime;

  // 不可参与ip国家
  List<int>? ipCountryIds;

  // 是否admin隐藏进度
  int? isAdmin;

  // 发行总量
  num? issueVolume;

  // 是否锁仓
  bool? lockSwitch;

  // 最小认购金额
  num? minMoney;

  // 项目名称
  String? name;

  // 是否为新用户
  bool? newUser;

  /// 新手专享
  bool? noviceExclusive;

  // 项目简述
  String? overview;

  // 认购条件
  List<MSXPartConditionItem>? partConditionItem;

  // 参与人数
  int? participantNum;

  /// 参与规则
  String? participantRule;

  // 图片路径
  String? posterImg;

  // 单价
  num? price;

  // 如果quotaType是1则为固定的额度，2则不用填 最高认购金额
  num? quota;

  // 额度类型：1、固定额度 2、不限额度
  int? quotaType;

  // 实际进度
  num? rate;

  // 剩余数量
  num? remaining;

  // 已售
  num? sold;

  // 开始时间
  int? startTime;

  // 预申购开始时间
  int? subscribeStartTime;

  // 代币币种
  String? token;

  // 出售数量/奖励数量
  num? totals;

  // twitter网址
  String? twitter;

  // 解锁周期
  List<MSXUnlock>? unlocks;

  // 主页网址
  String? website;

  // 白皮书网址
  String? whitepaper;

  /// jc专享
  bool? jcExclusive;

  MSXIeoConfigDetail({
    this.adminAmount,
    this.applyType,
    this.assetLimits,
    this.conditionSwitch,
    this.configFormName,
    this.content,
    this.currencyPay,
    this.currencyReceive,
    this.currentTime,
    this.decimalOfNumber,
    this.description,
    this.endTime,
    this.facebook,
    this.firstIssue,
    this.id,
    this.investigateEndTime,
    this.investigateStartTime,
    this.ipCountryIds,
    this.isAdmin,
    this.issueVolume,
    this.lockSwitch,
    this.minMoney,
    this.name,
    this.newUser,
    this.noviceExclusive,
    this.overview,
    this.partConditionItem,
    this.participantNum,
    this.participantRule,
    this.posterImg,
    this.price,
    this.quota,
    this.quotaType,
    this.rate,
    this.remaining,
    this.sold,
    this.startTime,
    this.subscribeStartTime,
    this.token,
    this.totals,
    this.twitter,
    this.unlocks,
    this.website,
    this.whitepaper,
    this.jcExclusive,
  });

  MSXIeoConfigDetail.fromJson(Map<String, dynamic> json) {
    adminAmount = json['adminAmount'];
    applyType = json['applyType'];
    final assetLimitsList = json['assetLimits'];
    if (assetLimitsList is List) {
      assetLimits = assetLimitsList.map((e) => MSXAssetLimit.fromJson(e)).toList();
    }
    conditionSwitch = json['conditionSwitch'];
    configFormName = MSXLaunchpadProductType.fromString(json['configFormName']);
    content = json['content'];
    currencyPay = json['currencyPay'];
    currencyReceive = json['currencyReceive'];
    currentTime = json['currentTime'];
    decimalOfNumber = json['decimalOfNumber'];
    description = json['description'];
    endTime = json['endTime'];
    facebook = json['facebook'];
    firstIssue = json['firstIssue'];
    id = json['id'];
    investigateEndTime = json['investigateEndTime'];
    investigateStartTime = json['investigateStartTime'];
    ipCountryIds = json['ipCountryIds']?.cast<int>();
    isAdmin = json['isAdmin'];
    issueVolume = json['issueVolume'];
    lockSwitch = json['lockSwitch'];
    minMoney = json['minMoney'];
    name = json['name'];
    newUser = json['newUser'];
    noviceExclusive = json['noviceExclusive'];
    overview = json['overview'];
    final partConditionItemList = json['partConditionItem'];
    if (partConditionItemList is List) {
      partConditionItem = partConditionItemList
          .map((e) => MSXPartConditionItem.fromJson(e))
          .toList();
    }
    participantNum = json['participantNum'];
    participantRule = json['participantRule'];
    posterImg = json['posterImg'];
    price = json['price'];
    quota = json['quota'];
    quotaType = json['quotaType'];
    rate = json['rate'];
    remaining = json['remaining'];
    sold = json['sold'];
    startTime = json['startTime'];
    subscribeStartTime = json['subscribeStartTime'];
    token = json['token'];
    totals = json['totals'];
    twitter = json['twitter'];
    final unlocksList = json['unlocks'];
    if (unlocksList is List) {
      unlocks = unlocksList.map((e) => MSXUnlock.fromJson(e)).toList();
    }
    website = json['website'];
    whitepaper = json['whitepaper'];
    jcExclusive = json['jcExclusive'];
  }

  Map<String, dynamic> toJson() {
    return {
      'adminAmount': adminAmount,
      'applyType': applyType,
      'assetLimits': assetLimits?.map((e) => e.toJson()).toList(),
      'conditionSwitch': conditionSwitch,
      'configFormName': configFormName?.value,
      'content': content,
      'currencyPay': currencyPay,
      'currencyReceive': currencyReceive,
      'currentTime': currentTime,
      'decimalOfNumber': decimalOfNumber,
      'description': description,
      'endTime': endTime,
      'facebook': facebook,
      'id': id,
      'investigateEndTime': investigateEndTime,
      'investigateStartTime': investigateStartTime,
      'ipCountryIds': ipCountryIds,
      'isAdmin': isAdmin,
      'issueVolume': issueVolume,
      'lockSwitch': lockSwitch,
      'minMoney': minMoney,
      'name': name,
      'newUser': newUser,
      'noviceExclusive': noviceExclusive,
      'overview': overview,
      'partConditionItem': partConditionItem?.map((e) => e.toJson()).toList(),
      'participantNum': participantNum,
      'participantRule': participantRule,
      'posterImg': posterImg,
      'price': price,
      'quota': quota,
      'quotaType': quotaType,
      'rate': rate,
      'remaining': remaining,
      'sold': sold,
      'startTime': startTime,
      'subscribeStartTime': subscribeStartTime,
      'token': token,
      'totals': totals,
      'twitter': twitter,
      'unlocks': unlocks?.map((e) => e.toJson()).toList(),
      'website': website,
      'whitepaper': whitepaper,
      'jcExclusive': jcExclusive,
    };
  }
}

// 国家化名称
class MSXInternationalizedName {
  // 语言
  String? language;

  // 名称
  String? name;

  MSXInternationalizedName({
    this.language,
    this.name,
  });

  MSXInternationalizedName.fromJson(Map<String, dynamic> json) {
    language = json['language'];
    name = json['name'];
  }

  Map<String, dynamic> toJson() {
    return {
      'language': language,
      'name': name,
    };
  }

  MSXJCCustomTagsItem toJCCustomTagsItem() {
    return MSXJCCustomTagsItem(
      language: language,
      name: name,
    );
  }
}

//认购条件
class MSXPartConditionItem {
  // String? assetsNumber;
  // String? assetsCurrency;
  num? key;

  /// KYC_COUNTRY: kyc限制、ASSET_LIMIT： 资产限制
  String? name;
  String? value;

  List<MSXAssetLimitModel>? assetLimits;

  MSXPartConditionItem({
    this.key,
    this.name,
    this.value,
    this.assetLimits,
  });

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'name': name,
      'value': value,
      'assetLimits': assetLimits?.map((e) => e.toJson()).toList(),
    };
  }

  factory MSXPartConditionItem.fromJson(Map<String, dynamic> map) {
    List<MSXAssetLimitModel>? assetLimits;
    final assetLimitsList = map['assetLimits'];
    if (assetLimitsList is List) {
      assetLimits =
          assetLimitsList.map((e) => MSXAssetLimitModel.fromJson(e)).toList();
    }
    return MSXPartConditionItem(
      key: num.tryParse('${map['key']}'),
      name: map['name'],
      value: map['value'],
      assetLimits: assetLimits,
    );
  }
}

/// 资产限制
class MSXAssetLimitModel {
  List<MSXTripleEx>? currencyAmounts;

  // 且/或
  bool? and;

  num? subscribeQuantity;

  MSXAssetLimitModel({
    this.currencyAmounts,
    this.and,
    this.subscribeQuantity,
  });

  MSXAssetLimitModel.fromJson(Map<String, dynamic> json) {
    final list = json['currencyAmounts'];
    if (list is List) {
      currencyAmounts = list.map((e) => MSXTripleEx.fromJson(e)).toList();
    }
    and = json['and'];
    subscribeQuantity = json['subscribeQuantity'];
  }

  Map<String, dynamic> toJson() {
    return {
      'subscribeQuantity': subscribeQuantity,
      'and': and,
      'currencyAmounts': currencyAmounts?.map((e) => e.toJson()).toList(),
    };
  }
}

// 解锁周期
class MSXUnlock {
  // 百分比
  num? unlockPercent;

  // 解锁日期
  int? unlockTime;

  // 已解锁
  bool? unlocked;

  MSXUnlock({
    this.unlockPercent,
    this.unlockTime,
    this.unlocked,
  });

  MSXUnlock.fromJson(Map<String, dynamic> json) {
    unlockPercent = json['unlockPercent'];
    unlockTime = json['unlockTime'];
    unlocked = json['unlocked'];
  }

  Map<String, dynamic> toJson() {
    return {
      'unlockPercent': unlockPercent,
      'unlockTime': unlockTime,
      'unlocked': unlocked,
    };
  }
}

//购买记录列表
class MSXIeoRecordList {
  int? totalCount;
  int? pageCount;
  List<MSXIeoRecordItemModel?>? items;

  MSXIeoRecordList({this.totalCount, this.pageCount, this.items});

  MSXIeoRecordList.fromJson(Map<String, dynamic> json) {
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
    if (json['items'] != null) {
      items = <MSXIeoRecordItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXIeoRecordItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXIeoOrderListResp {
  bool? hasNext;
  bool? hasPrev;
  List<MSXIeoRecordItemModel>? items;

  MSXIeoOrderListResp({this.hasNext, this.hasPrev, this.items});

  MSXIeoOrderListResp.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXIeoRecordItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXIeoRecordItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items != null ? items!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

// jc-starter购买记录
class MSXIeoRecordItemModel {
  /// 时间
  int? addTime;

  /// 购买数量
  double? amount;

  /// 质押币种
  String? currency;

  /// 质押币种ID
  int? currencyId;

  /// 冻结数量
  num? frozenAmount;
  int? id;

  /// 收益币种
  String? interestCurrency;

  /// 收益币种ID
  int? interestCurrencyId;

  /// 购买金额
  double? money;

  /// 购买价格
  double? price;

  /// 项目名称
  String? productName;

  /// 实际金额
  double? realMoney;

  /// 奖励数量
  num? rewardAmount;

  /// 奖励发放时
  int? rewardTime;

  String? financeProductType;

  /// 状态(0、未发放，1、已取消，2、已发放 3已赎回)  状态( 1、结算中，2、已发放)
  int? status;

  MSXIeoRecordItemModel({
    this.addTime,
    this.amount,
    this.currency,
    this.currencyId,
    this.frozenAmount,
    this.id,
    this.interestCurrency,
    this.interestCurrencyId,
    this.money,
    this.price,
    this.productName,
    this.realMoney,
    this.rewardAmount,
    this.rewardTime,
    this.financeProductType,
    this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'addTime': addTime,
      'amount': amount,
      'money': money,
      'price': price,
      'realMoney': realMoney,
      'status': status,
      'rewardAmount': rewardAmount,
      'frozenAmount': frozenAmount,
    };
  }

  factory MSXIeoRecordItemModel.fromJson(Map<String, dynamic> map) {
    return MSXIeoRecordItemModel(
      addTime: int.tryParse('${map['addTime']}'),
      amount: double.tryParse('${map['amount']}'),
      currency: map['currency'],
      currencyId: map['currencyId'],
      frozenAmount: num.tryParse('${map['frozenAmount']}'),
      id: int.tryParse('${map['id']}'),
      interestCurrency: map['interestCurrency'],
      interestCurrencyId: map['interestCurrencyId'],
      money: double.tryParse('${map['money']}'),
      price: double.tryParse('${map['price']}'),
      productName: map['productName'],
      realMoney: double.tryParse('${map['realMoney']}'),
      rewardAmount: num.tryParse('${map['rewardAmount']}'),
      rewardTime: int.tryParse('${map['rewardTime']}'),
      financeProductType: map['financeProductType'],
      status: int.tryParse('${map['status']}'),
    );
  }
}

/// 资产记录
class MSXIeoBillsListResp {
  bool? hasNext;
  bool? hasPrev;
  List<MSXIeoBillsItemModel>? items;

  MSXIeoBillsListResp({this.hasNext, this.hasPrev, this.items});

  MSXIeoBillsListResp.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXIeoBillsItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXIeoBillsItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items != null ? items!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

class MSXIeoBillsItemModel {
  /// 数量
  num? amount;

  /// 币种名称
  String? currency;

  int? id;

  /// 产品id
  int? productId;

  /// 发生时间
  int? time;

  /// 类型
  String? type;

  MSXIeoBillsItemModel({
    this.amount,
    this.currency,
    this.id,
    this.productId,
    this.time,
    this.type,
  });

  factory MSXIeoBillsItemModel.fromJson(Map<String, dynamic> map) {
    return MSXIeoBillsItemModel(
      amount: tryParseToNum(map['amount']),
      currency: map['currency'],
      id: tryParseToInt(map['id']),
      productId: map['productId'],
      time: map['time'],
      type: map['type'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'currency': currency,
      'id': id,
      'productId': productId,
      'time': time,
      'type': type,
    };
  }
}

//认购额度
class MSXIeoConfigQuotaModel {
  ///额度
  num? quota;

  MSXIeoConfigQuotaModel({
    this.quota,
  });

  MSXIeoConfigQuotaModel.fromJson(Map<String, dynamic> json) {
    quota = json['quota'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['quota'] = quota;
    return data;
  }
}

//币种资产
class MSXSpotCoinAmountModel {
  List<MSXAsset>? assets;
  String? convert; //折算币种

  MSXSpotCoinAmountModel({this.assets});

  MSXSpotCoinAmountModel.fromJson(Map<String, dynamic> json) {
    if (json['assets'] != null) {
      assets = <MSXAsset>[];
      json['assets'].forEach((v) {
        assets!.add(MSXAsset.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['assets'] = assets?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXAsset {
  String? availableAmount; //可用数量金额
  String? currency; //币种
  num? currencyId; //币种
  String? frozenAmount; //冻结金额
  String? totalAmount; //总金额
  String? convertAmount; //折合金额
  String? logo; //资产的币种logo
  String? fullName; //
  MSXAsset({
    this.availableAmount,
    this.currency,
  });

  MSXAsset.fromJson(Map<String, dynamic> json) {
    availableAmount = json['availableAmount'];
    currencyId = json['currencyId'];
    currency = json['currency'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['availableAmount'] = availableAmount;
    data['currency'] = currency;
    return data;
  }
}
