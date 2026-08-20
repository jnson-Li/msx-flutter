import 'package:dartx/dartx.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

/// 所有支付方式列表
class MSXAllPaymentMethodModel {
  String? icon;
  int? id;
  int? isDelete;
  String? payName;
  String? supportCountry;
  int? status;

  List<MSXColumnModel>? columns;
  String? supportCurrency;

  MSXAllPaymentMethodModel(
      {this.icon,
      this.id,
      this.isDelete,
      this.payName,
      this.supportCountry,
      this.status,
      this.columns,
      this.supportCurrency});

  MSXAllPaymentMethodModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    icon = json['icon'];
    isDelete = json['isDelete'];
    payName = json['payName'];
    supportCountry = json['supportCountry'];
    status = json['status'];
    final columnsJson = json['columns'];
    supportCurrency = json['supportCurrency'];
    if (columnsJson is List) {
      columns = columnsJson
          .mapNotNull((element) => MSXColumnModel.fromJson(element))
          .toList();
    }
  }
}

/// 进入编辑、添加支付方式页面的数据
class MSXEditAddPayoutMethodsModel {
  /// 编辑支付方式的ID
  String? editId;
  String? icon;
  String? payId;
  String? payName;
  int? status;
  List<MSXColumnModel>? columns;

  MSXEditAddPayoutMethodsModel(
      {this.editId,
      this.icon,
      this.payId,
      this.payName,
      this.status,
      this.columns});
}

/// 编辑、保存请求参数
class MSXEditAddPayoutMethodsRequest {
  List<MSXColumnModel>? columns;
  String? id;
  String? payId;
  String? payName;
  int? status;
  String? faResultId;

  MSXEditAddPayoutMethodsRequest({
    this.columns,
    this.id,
    this.payId,
    this.payName,
    this.status,
    this.faResultId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['payId'] = payId;
    data['payName'] = payName;
    data['status'] = status;
    data['faResultId'] = faResultId;
    data['columns'] = columns?.map((e) => e.toJson()).toList();
    return data;
  }
}

class MSXBusinessCenterModel {
  MSXMerchant? merchant;
  MSXSimple? simple;

  MSXBusinessCenterModel({this.merchant, this.simple});

  MSXBusinessCenterModel.fromJson(Map<String, dynamic> json) {
    merchant =
        json['merchant'] != null ? MSXMerchant?.fromJson(json['merchant']) : null;
    simple = json['simple'] != null ? MSXSimple?.fromJson(json['simple']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['merchant'] = merchant!.toJson();
    data['simple'] = simple!.toJson();
    return data;
  }
}

class MSXMerchant {
  int? tradeCount;
  String? passAvgTime;
  int? winAppealCount;
  int? beAppealCount;
  int? loseAppealCount;
  double? tradeRate;
  int? appealCount;

  MSXMerchant(
      {this.tradeCount,
      this.passAvgTime,
      this.winAppealCount,
      this.beAppealCount,
      this.loseAppealCount,
      this.tradeRate,
      this.appealCount});

  MSXMerchant.fromJson(Map<String, dynamic> json) {
    tradeCount = json['tradeCount'];
    passAvgTime = json['passAvgTime'];
    winAppealCount = json['winAppealCount'];
    beAppealCount = json['beAppealCount'];
    loseAppealCount = json['loseAppealCount'];
    tradeRate = json['tradeRate'];
    appealCount = json['appealCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['tradeCount'] = tradeCount;
    data['passAvgTime'] = passAvgTime;
    data['winAppealCount'] = winAppealCount;
    data['beAppealCount'] = beAppealCount;
    data['loseAppealCount'] = loseAppealCount;
    data['tradeRate'] = tradeRate;
    data['appealCount'] = appealCount;
    return data;
  }
}

class MSXSimple {
  int? isLock;
  int? createTime;
  String? nickName;
  int? whiteListType;
  int? updateTime;
  int? userType;
  String? userId;
  int? followStatus;

  MSXSimple(
      {this.isLock,
      this.createTime,
      this.nickName,
      this.whiteListType,
      this.updateTime,
      this.userType,
      this.userId,
      this.followStatus,
      });

  MSXSimple.fromJson(Map<String, dynamic> json) {
    isLock = json['isLock'];
    createTime = json['createTime'];
    nickName = json['nickName'];
    whiteListType = json['whiteListType'];
    updateTime = json['updateTime'];
    userType = json['userType'];
    userId = json['userId'];
    followStatus=json['followStatus'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['isLock'] = isLock;
    data['createTime'] = createTime;
    data['nickName'] = nickName;
    data['whiteListType'] = whiteListType;
    data['updateTime'] = updateTime;
    data['userType'] = userType;
    data['userId'] = userId;
    data['followStatus']=followStatus;
    return data;
  }
}

class MSXBondsConfigResp {
  int? number;
  String? name;
  String? email;

  MSXBondsConfigResp({this.number, this.name, this.email});

  MSXBondsConfigResp.fromJson(Map<String, dynamic> json) {
    number = json['number'];
    name = json['name'];
    email = json['email'];
  }
}

class MSXMerchantUserInfoResp {
  String? realName;
  int? isKycPass;
  String? countryName;
  List<String?>? avaCurrencyList;
  String? countryId;
  int? isEnoughCurrency;
  int? userMerchantStatus;
  String? unPassMsg;

  /// vip等级
  int? vipLevel;

  /// 电话
  String? mobile;

  String? email;

  /// telegram
  String? telegram;

  /// 商家保证金
  String? bondNumber;

  /// 等级
  MSXBusinessLevelType? get levelType {
    return MSXBusinessLevelType.fromLevel(vipLevel);
  }

  MSXMerchantUserInfoResp(
      {this.realName,
      this.isKycPass,
      this.countryName,
      this.avaCurrencyList,
      this.countryId,
      this.isEnoughCurrency,
      this.userMerchantStatus,
      this.unPassMsg,
      this.vipLevel,
      this.telegram,
      this.email,
      this.mobile,
      this.bondNumber});

  MSXMerchantUserInfoResp.fromJson(Map<String, dynamic> json) {
    realName = json['realName'];
    isKycPass = json['isKycPass'];
    countryName = json['countryName'];
    countryId = json['countryId'];
    isEnoughCurrency = json['isEnoughCurrency'];
    userMerchantStatus = json['userMerchantStatus'];
    unPassMsg = json['unPassMsg'];
    vipLevel = json['vipLevel'];
    telegram = json['telegram'];
    email = json['email'];
    mobile = json['mobile'];
    bondNumber = json['bondNumber'];

    final avaCurrency = json['avaCurrencyList'];
    if (avaCurrency is List) {
      avaCurrencyList =
          avaCurrency.mapNotNull((element) => element as String).toList();
    }
  }
}
