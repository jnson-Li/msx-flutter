import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';

import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';

/// 认证信息
class MSXEnterpriseAuthInfo {
  /// 是否企业认证
  bool? isEnterpriseAuth;

  /// 是否个人认证
  bool? isPersonalAuth;

  MSXEnterpriseAuthInfo.fromJson(Map<String, dynamic> json) {
    isEnterpriseAuth = json['isEnterpriseAuth'];
    isPersonalAuth = json['isPersonalAuth'];
  }
}

/// 企业认证结果
class MSXEnterpriseApplyResult {
  /// 企业名称
  String? enterpriseName;

  /// 原因
  String? reason;

  /// 企业认证结果 -1：未认证 0：待审核 1：已通过 2：未通过
  MSXEnterpriseApplyStatus? status;

  MSXEnterpriseApplyResult.fromJson(Map<String, dynamic> json) {
    enterpriseName = json['enterpriseName'];
    reason = json['reason'];
    status = MSXEnterpriseApplyStatus.fromString(json['status']);
  }
}

/// 实名认证详情
class MSXRealAuthInfoVO {
  /// 是否kyc的黑名单 0否 1是
  int? isKycBlack;

  /// 是否jumio认证已经限制 0否 1是
  int? isJumioKycLimit;

  /// jumio解封时间
  int? jumioKycLimitTime;

  /// 国家是否走jc，1是，0否 3未知
  int? isJc;

  MSXCountry? country;

  MSXUserAuthInfoVo? userAuthInfoVo;

  MSXRealAuthInfoVO.fromJson(Map<String, dynamic> json) {
    isKycBlack = json['isKycBlack'];
    isJumioKycLimit = json['isJumioKycLimit'];
    jumioKycLimitTime = json['jumioKycLimitTime'];
    isJc = json['isJc'];
    final countryJson = json['country'];
    if (countryJson != null) {
      country = MSXCountry.fromMap(countryJson);
    }
    final userAuthInfoJson = json['userAuthInfoVo'];
    if (userAuthInfoJson != null) {
      userAuthInfoVo = MSXUserAuthInfoVo.fromJson(userAuthInfoJson, country?.name);
    }
  }
}

// 用户认证信息
class MSXUserAuthInfoVo {
  /// 身份证姓名
  String? realName;

  /// 证件类型 1：身份证，2：护照，3：驾驶照，4：其他
  MSXAuthCardType? cardType;

  /// 出生日期 时间戳格式
  int? birthday;

  /// 国家id
  String? countryId;

  /// 国家区域代码
  String? countryCode;

  /// 证件号
  String? cardId;

  /// 初级认证状态 （0 未提交，1审核中，2审核通过，3审核不通过）默认0
  //@Deprecated('不再使用初级认证状态')
  //int? status;

  /// 认证状态 高级实名状态（0未提交，1审核中，2审核通过，3审核不通过(可以再次提交),4审核不通过（不能再次提交））
  MSXUserAuthStatus? advanceAuthStatus;

  /// 高级认证所需的视频验证码
  //@Deprecated('无效数据')
  //int? verifyCode;

  /// 认证失败原因
  String? failReason;

  /// 国家/地区名
  String? countryName;

  /// 用户kyc认证方式: 1人工实名认证,2嗲用的jumio, 3 sumsub
  int? type;

  /// 用户kyc认证方式: 是否可以升级sumsub认证 false否 true 是
  bool? upgradeSumsub;

  MSXUserAuthInfoVo.fromJson(Map<String, dynamic> json, String? countryName) {
    realName = json['realName'];
    cardType = MSXAuthCardType.fromString(json['cardType']);
    birthday = json['birthday'];
    countryId = json['countryId'];
    countryCode = json['countryCode'];
    cardId = json['cardId'];
    advanceAuthStatus = MSXUserAuthStatus.fromString(json['advanceAuthStatus']);
    failReason = json['failReason'];
    type = json['type'];
    upgradeSumsub = json['upgradeSumsub'];
    this.countryName = MSXCountry.formatCountryName(countryName, code: countryCode);
  }
}

// 实名认证提交数据结构
class MSXKycAuthInfoDTO {
  /// 身份证姓名
  String realName;

  /// 证件类型 1：身份证，2：护照，3：驾驶照，4：其他
  String cardType;

  /// 国家id
  String countryId;

  /// 国家区域代码
  String countryCode;

  /// 身份证号
  String cardId;

  /// 认证视频
  String videoUrl;

  /// 身份证正面照
  String frontImg;

  /// 身份证反面照
  String backImg;

  /// fa 认证
  String faResultId;

  /// verifyCode
  String verifyCode;

  MSXKycAuthInfoDTO({
    required this.realName,
    required this.cardType,
    required this.countryId,
    required this.countryCode,
    required this.cardId,
    required this.videoUrl,
    required this.frontImg,
    required this.backImg,
    required this.faResultId,
    required this.verifyCode,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['realName'] = realName;
    data['cardType'] = cardType;
    data['countryId'] = countryId;
    data['countryCode'] = countryCode;
    data['cardId'] = cardId;
    data['videoUrl'] = videoUrl;
    data['frontImg'] = frontImg;
    data['backImg'] = backImg;
    data['faResultId'] = faResultId;
    data['verifyCode'] = verifyCode;
    return data;
  }
}

// 认证方式
class MSXKycTypeInfoVO {
  /// 认证方式 1-人工,2jumio(已经弃用),3-sumsub
  MSXKycType? type;

  MSXKycTypeInfoVO.fromJson(Map<String, dynamic> json) {
    type = MSXKycType.fromString(json['type']);
  }
}

// 认证前准备数据
class MSXKycAccessInfoVO {
  /// sumsub认证token
  String? token;

  /// alph3 国家简称
  String? countryNameAlph3;

  /// verifyCode,视频认证数字
  int? verifyCode;

  /// 企业签 走 web 认证
  String? verifyUrl;

  MSXKycAccessInfoVO.fromJson(Map<String, dynamic> json) {
    token = json['token'];
    countryNameAlph3 = json['countryNameAlph3'];
    verifyCode = json['verifyCode'];
    verifyUrl = json['verifyUrl'];
  }
}

/// 提币限额配置
class MSXWithdrawLimitConfigModel {
  int? id;
  MSXAuthLevel? grade;
  num? limitAmount;
  int? tenantId;
  String? createdTime;
  String? updatedTime;

  MSXWithdrawLimitConfigModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    grade = MSXAuthLevel.fromString(json['grade']);
    limitAmount = json['limitAmount'];
    tenantId = json['tenantId'];
    createdTime = json['createdTime'].toString();
    updatedTime = json['updatedTime'].toString();
  }
}

/// 实名认证提币限额配置
class MSXKycWithdrawLimitConfigModel {
  /// 实名认证等级(0:没认证，1:初级认证，2：高级认证，3:企业认证)
  MSXAuthLevel? authLevel;

  /// 加密货币提现限额
  num? currencyWithdrawalLimit;

  /// 法币提现限额
  num? fiatWithdrawalLimit;

  MSXKycWithdrawLimitConfigModel({
    this.authLevel,
    this.currencyWithdrawalLimit,
    this.fiatWithdrawalLimit,
  });
}
