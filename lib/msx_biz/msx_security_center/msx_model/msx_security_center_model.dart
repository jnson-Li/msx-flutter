import 'msx_security_score.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

/// 加密公钥
class MSXPublicKeyModel {
  String? publicKey;
  String? passwdId;

  MSXPublicKeyModel({this.publicKey, this.passwdId});

  MSXPublicKeyModel.fromMap(Map<String, dynamic> data) {
    publicKey = data['publicKey'];
    passwdId = data['passwdId'];
  }
}


class MSXUidPublicKeyModel {
  String? key;

  MSXUidPublicKeyModel({this.key});

  MSXUidPublicKeyModel.fromMap(Map<String, dynamic> data) {
    key = data['key'];
  }
}

/// 2FA 验证
class MSXFaAuthItemsModel {
  String? email;
  String? mobile;
  String? accountName;
  String? countryCode;
  int? isAnswer;

  String? faCheckId;

  /// 验证项以及优先级集合
  List<MSXFaItemModel>? faItems;

  /// 是否开启通行密钥
  bool? passkeyEnable;

  /// true可用  代表不需要再进行2fa了
  bool? faLastEnable;

  /// 验证方式 1:单项验证 2:多项验证
  int? faType;

  /// 是否需要强制修改密码
  int? needForceUpdatePwd;

  MSXFaAuthItemsModel({
    this.email,
    this.mobile,
    this.accountName,
    this.countryCode,
    this.isAnswer,
    this.faCheckId,
    this.faItems,
    this.passkeyEnable,
    this.faLastEnable,
    this.faType,
    this.needForceUpdatePwd
  });

  MSXFaAuthItemsModel.fromMap(Map<String, dynamic> data) {
    email = data['email'];
    mobile = data['mobile'];
    accountName = data['accountName'];
    countryCode = data['countryCode'];
    isAnswer = data['isAnswer'];
    faCheckId = data['faCheckId'];
    final list = data['faItems'];
    if (list is List) {
      faItems = list.map((e) => MSXFaItemModel.fromMap(e)).toList();
    }
    passkeyEnable = data['passkeyEnable'];
    faLastEnable = data['faLastEnable'];
    faType = data['faType'];
    needForceUpdatePwd = data['needForceUpdatePwd'];
  }

  List<MSXFaAuthItem> faAuthItems() {
    var list = <MSXFaAuthItem>[];
    final items = faItems;
    if (items != null) {
      for (var item in items) {
        switch (item.validateItemType) {
          case MSXValidateItemType.email:
            list.add(MSXFaAuthItem(
              validateItemType: MSXValidateItemType.email,
              account: email,
              codeType: item.codeType,
            ));
            break;
          case MSXValidateItemType.mobile:
            list.add(MSXFaAuthItem(
              validateItemType: MSXValidateItemType.mobile,
              account: mobile,
              countryCode: countryCode,
              codeType: item.codeType,
            ));
            break;
          case MSXValidateItemType.ga:
            list.add(MSXFaAuthItem(
              validateItemType: MSXValidateItemType.ga,
              codeType: item.codeType,
            ));
            break;
          default:
            break;
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['email'] = email;
    data['mobile'] = mobile;
    data['accountName'] = accountName;
    data['countryCode'] = countryCode;
    data['isAnswer'] = isAnswer;
    data['faCheckId'] = faCheckId;
    data['faItems'] = faItems?.map((e) => e.toJson()).toList();
    data['passkeyEnable'] = passkeyEnable;
    data['faLastEnable'] = faLastEnable;
    data['faType'] = faType;
    data['needForceUpdatePwd'] = needForceUpdatePwd;
    return data;
  }
}

/// 2FA 验证项
class MSXFaItemModel {
  /// 优先级 从大到小
  int? priority;

  /// 验证项 0邮箱 1手机 2ga
  MSXValidateItemType? validateItemType;

  /// 验证码 codeType
  String? codeType;

  /// 验证项验证状态（手动设置）
  bool? status = false;

  MSXFaItemModel(
      {this.priority, this.validateItemType, this.codeType, this.status});

  MSXFaItemModel.fromMap(Map<String, dynamic> data) {
    priority = data['priority'];
    validateItemType = MSXValidateItemType.fromInt(data['validateItemType']);
    codeType = data['msgType'] ?? data['codeType'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['validateItemType'] = validateItemType?.value;
    data['priority'] = priority;
    data['codeType'] = codeType;
    return data;
  }
}

/// 2FA 验证项 用于‘MSXSecurityFaItemCheckPage’
class MSXFaAuthItem {
  /// 验证项 0邮箱 1手机 2ga
  MSXValidateItemType? validateItemType;

  /// 账号
  String? account;

  /// 国家编码
  String? countryCode;

  /// 验证码
  String? codeType;

  MSXFaAuthItem({
    this.validateItemType,
    this.account,
    this.countryCode,
    this.codeType,
  });

  MSXFaAuthItem.fromJson(Map<String, dynamic> json) {
    validateItemType = MSXValidateItemType.fromInt(json['validateItemType']);
    account = json['account'];
    countryCode = json['countryCode'];
    codeType = json['codeType'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['validateItemType'] = validateItemType?.value;
    data['account'] = account;
    data['countryCode'] = countryCode;
    data['codeType'] = codeType;
    return data;
  }
}

/// 2FA 配置
class MSXFaUserConfig {
  /// fa 类型
  MSXSecurityFaType? type;

  /// 是否绑定 0否,1是
  int? bind;

  /// 是否启用 0否,1是
  int? enable;

  MSXFaUserConfig({
    this.type,
    this.bind,
    this.enable,
  });

  MSXFaUserConfig.fromMap(Map<String, dynamic> data) {
    type = MSXSecurityFaType.fromString(data['type']);
    bind = data['bind'];
    enable = data['enable'];
  }

  MSXSecurityFaStatus get status {
    if (bind == null) {
      return MSXSecurityFaStatus.unknown;
    }
    if (bind == 1) {
      return MSXSecurityFaStatus.enabled;
    } else {
      return MSXSecurityFaStatus.notConnected;
    }
  }
}

/// 用户 2FA 配置信息
class MSXUserFaConfigs {
  /// 谷歌
  MSXFaUserConfig ga = MSXFaUserConfig(type: MSXSecurityFaType.ga);

  /// 邮箱
  MSXFaUserConfig email = MSXFaUserConfig(type: MSXSecurityFaType.email);

  /// 手机
  // MSXFaUserConfig mobile = MSXFaUserConfig(type: MSXSecurityFaType.mobile);

  /// 通行密钥
  MSXFaUserConfig passkey = MSXFaUserConfig(type: MSXSecurityFaType.passkey);

  MSXUserFaConfigs();

  MSXUserFaConfigs.fromList(List<MSXFaUserConfig> list) {
    for (var config in list) {
      switch (config.type) {
        case MSXSecurityFaType.ga:
          ga = config;
          break;
        case MSXSecurityFaType.email:
          email = config;
          break;
        // case MSXSecurityFaType.mobile:
        //   mobile = config;
        //   break;
        case MSXSecurityFaType.passkey:
          passkey = config;
          break;
        case null:
          break;
      }
    }
  }

  MSXSecurityFaLevel get level {
    if (MSXUserInfoManager().isSubAccount()) {
      if (ga.bind == 1) {
        return MSXSecurityFaLevel.high;
      } else {
        return MSXSecurityFaLevel.low;
      }
    } else {
      int level = 0;
      if (ga.bind == 1) {
        level++;
      }
      if (email.bind == 1) {
        level++;
      }
      switch (level) {
        case 2:
          return MSXSecurityFaLevel.middle;
        case 3:
          return MSXSecurityFaLevel.high;
        default:
          return MSXSecurityFaLevel.low;
      }
    }
  }

  /// 主账号、子账号均按六项计分，设备不支持时通行密钥计零分。
  int levelNum({
    bool hasLoginPwd = false,
    int? authLevel,
    bool passkeySupported = false,
    bool? antiPhishing,
  }) {
    final user = MSXUserInfoManager().getUserInfo();
    return securityScore(
      google: ga.bind == 1,
      email: (email.bind ?? user?.emailAuth) == 1,
      password: hasLoginPwd && user?.isCreatLoginPwd == true,
      verified: authLevel == 2 || authLevel == 3,
      passkeySupported: passkeySupported,
      passkeyBound: passkey.bind == 1,
      antiPhishing: antiPhishing ?? user?.hasAntiPhishingCode == true,
    );
  }

  MSXFaUserConfig getConfig(MSXSecurityFaType type) {
    switch (type) {
      case MSXSecurityFaType.ga:
        return ga;
      case MSXSecurityFaType.email:
        return email;
      // case MSXSecurityFaType.mobile:
      //   return mobile;
      case MSXSecurityFaType.passkey:
        return passkey;
    }
  }
}

class MSXSendCodeDTO {
  /// 注册渠道
  String regChannel;

  /// 验证码业务类型 101: 注册, USER_2001: 登录
  String codeType;

  /// 0 非语音验证码 1语音验证码 2邮箱验证码
  int msgType;

  /// 滑块验证
  String? puzzleValidateString;

  /// 国家代码
  String? countryCode;

  /// 验证码接收地址
  String? receiveAddress;

  String? faCheckId;

  /// 新增withdrawDto，用于添加提现白名单地址、提现，将所添加的信息一同发送至邮箱
  MSXWithdrawDto? withdrawDto;

  MSXSendCodeDTO({
    required this.codeType,
    this.regChannel = 'vex',
    this.msgType = 0,
    this.puzzleValidateString,
    this.countryCode,
    this.receiveAddress,
    this.faCheckId,
    this.withdrawDto,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['codeType'] = codeType;
    data['regChannel'] = regChannel;
    data['msgType'] = msgType;
    data['puzzleValidateString'] = puzzleValidateString;
    data['countryCode'] = countryCode;
    data['receiveAddress'] = receiveAddress;
    data['faCheckId'] = faCheckId;
    if(withdrawDto != null){
      data['withdrawDto'] = withdrawDto;
    }
    return data;
  }
}

/// 其他类型参数不需要修改，只需要增加提现参数
/// 提币的时候传递amount、 address、memo, memo没有就不需要传递
/// 添加白名单时传递address和memo，如果没有memo,就不需要传
class MSXWithdrawDto {
  /// 数量和币种信息拼接到一起 例：10 USDT (中间需要空格隔开)
  String? amount;
  String? address;
  String? memo;
  String? countryCode;
  MSXWithdrawDto({
    this.amount,
    this.address,
    this.memo,
    this.countryCode
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['amount'] = amount;
    data['address'] = address;
    data['memo'] = memo;
    if (countryCode != null) {
      data['countryCode'] = countryCode;
    }
    return data;
  }

  MSXWithdrawDto.fromMap(Map<String, dynamic> data) {
    amount = data['amount'];
    address = data['address'];
    memo = data['memo'];
    countryCode = data['countryCode'];
  }
}

class MSXSecurityLevelModel {
  /// user id
  int? userId;

  /// 安全等级
  int? level;

  /// 是否绑定手机
  int? isAuthMobile;

  /// 手机
  String? mobile;

  /// 是否绑定邮箱
  int? isAuthEmail;

  /// 邮箱
  String? email;

  /// 是否绑定谷歌
  int? isAuthGoogle;

  MSXSecurityLevelModel({
    this.userId,
    this.level,
    this.isAuthMobile,
    this.mobile,
    this.isAuthEmail,
    this.email,
    this.isAuthGoogle,
  });

  MSXSecurityLevelModel.fromJson(Map<String, dynamic> json) {
    userId = json['userId'];
    level = json['level'];
    isAuthMobile = json['isAuthMobile'];
    mobile = json['mobile'];
    isAuthEmail = json['isAuthEmail'];
    email = json['email'];
    isAuthGoogle = json['isAuthGoogle'];
  }
}

/// 问题回答model
class MSXResetAnswerModel {
  /// 问题顺序 从1开始
  int webNum;

  /// 实际问题顺序 从1开始
  int finalNum;

  /// 选项 从1开始
  int? option;

  MSXResetAnswerModel({
    required this.webNum,
    required this.finalNum,
    this.option,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['webNum'] = webNum;
    data['finalNum'] = finalNum;
    data['option'] = option;
    return data;
  }
}

// region 通行密钥

/// 登录前检测是否有通行密钥 请求体
class MSXPasskeysPreCheckDTO {
  MSXLoginType loginType;
  String user;
  String? countryCode;
  String? passwdId;

  MSXPasskeysPreCheckDTO({
    required this.loginType,
    required this.user,
    this.countryCode,
    this.passwdId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['loginType'] = loginType.value;
    data['user'] = user;
    if (countryCode != null) {
      data['countryCode'] = countryCode;
    }
    data['passwdId'] = passwdId;
    return data;
  }
}

/// 登录前检测是否有通行密钥 返回体
class MSXPasskeysPreCheckVO {
  String? faCheckId;

  /// 是否开启通行密钥
  bool? passkeyEnable;

  MSXPasskeysPreCheckVO.fromJson(Map<String, dynamic> json) {
    faCheckId = json['faCheckId'];
    passkeyEnable = json['passkeyEnable'];
  }
}

/// 通行密钥开始验证 请求体
class MSXPasskeysAuthorizeBeginDTO {
  String faBizType;
  String faCheckId;

  MSXPasskeysAuthorizeBeginDTO({
    required this.faBizType,
    required this.faCheckId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['faBizType'] = faBizType;
    data['faCheckId'] = faCheckId;
    return data;
  }
}

/// 通行密钥开始验证 返回体
class MSXPasskeysAuthorizeBeginVO {
  String? requestId;
  String? authOptions;

  MSXPasskeysAuthorizeBeginVO.fromJson(Map<String, dynamic> json) {
    requestId = json['requestId'];
    authOptions = json['authOptions'];
  }
}

/// 通行密钥验证完成 请求体
class MSXPasskeysAuthorizeFinishDTO {
  String faBizType;
  String faCheckId;
  String requestId;
  String credential;

  MSXPasskeysAuthorizeFinishDTO({
    required this.faBizType,
    required this.faCheckId,
    required this.requestId,
    required this.credential,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['faBizType'] = faBizType;
    data['faCheckId'] = faCheckId;
    data['requestId'] = requestId;
    data['credential'] = credential;
    return data;
  }
}

/// 通行密钥验证完成 返回体
class MSXPasskeysAuthorizeFinishVO {
  String? faResultId;

  MSXPasskeysAuthorizeFinishVO.fromJson(Map<String, dynamic> json) {
    faResultId = json['faResultId'];
  }
}

/// 通行密钥开始注册 返回体
class MSXPasskeysRegistrationBeginVO {
  String? requestId;
  String? authOptions;

  MSXPasskeysRegistrationBeginVO.fromJson(Map<String, dynamic> json) {
    requestId = json['requestId'];
    authOptions = json['authOptions'];
  }
}

/// 通行密钥注册完成 请求体
class MSXPasskeysRegistrationFinishDTO {
  String requestId;
  String credential;

  MSXPasskeysRegistrationFinishDTO({
    required this.requestId,
    required this.credential,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['requestId'] = requestId;
    data['credential'] = credential;
    return data;
  }
}

/// 通行密钥注册完成 返回体
class MSXPasskeysRegistrationFinishVO {
  int? id;

  MSXPasskeysRegistrationFinishVO.fromJson(Map<String, dynamic> json) {
    id = json['id'];
  }
}

/// 通行密钥
class MSXPasskeysVO {
  int? id;
  String? displayName;
  String? clientType;
  String? clientCode;
  bool? currentDevice;
  int? createdTime;
  int? lastUseTime;
  MSXAuthenticatorAttachment? authenticatorAttachment;

  MSXPasskeysVO({
    this.id,
    this.displayName,
    this.clientType,
    this.clientCode,
    this.currentDevice,
    this.createdTime,
    this.lastUseTime,
    this.authenticatorAttachment,
  });

  MSXPasskeysVO.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    displayName = json['displayName'];
    clientType = json['clientType'];
    clientCode = json['clientCode'];
    currentDevice = json['currentDevice'];
    createdTime = json['createdTime'];
    lastUseTime = json['lastUseTime'];
    authenticatorAttachment =
        MSXAuthenticatorAttachment.fromString(json['authenticatorAttachment']);
  }
}

// endregion

// region FIXME: 临时 实名认证

/// 认证证件类型
enum MSXAuthCardType {
  /// 1：身份证
  idCard(1),

  /// 2：护照
  passport(2),

  /// 3：驾驶照
  drivingLicense(3),

  /// 4：其他
  others(4);

  final int value;

  const MSXAuthCardType(this.value);

  static MSXAuthCardType? fromString(dynamic value) =>
      MSXAuthCardType.values.firstOrNullWhere((element) => element.value == value);

  // 标题
  String title(BuildContext context) {
    switch (this) {
      case MSXAuthCardType.idCard:
        return context.l10n().kyc_id_card;
      case MSXAuthCardType.passport:
        return context.l10n().kyc_passport_name;
      case MSXAuthCardType.drivingLicense:
        return context.l10n().kyc_driving_license_name;
      case MSXAuthCardType.others:
        return context.l10n().kyc_other_name;
    }
  }
}

/// 个人认证状态
enum MSXUserAuthStatus {
  /// 0未提交
  notSubmit(0),

  /// 1审核中
  inReview(1),

  /// 2审核通过
  approved(2),

  /// 3审核不通过(可以再次提交)
  unapprovedAndRetry(3),

  /// 4审核不通过（不能再次提交）
  unapprovedAndEnd(4);

  final int value;

  const MSXUserAuthStatus(this.value);

  static MSXUserAuthStatus? fromString(dynamic value) => MSXUserAuthStatus.values
      .firstOrNullWhere((element) => element.value == value);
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

  MSXUserAuthInfoVo.fromJson(Map<String, dynamic> json) {
    realName = json['realName'];
    cardType = MSXAuthCardType.fromString(json['cardType']);
    birthday = json['birthday'];
    countryId = json['countryId'];
    countryCode = json['countryCode'];
    cardId = json['cardId'];
    advanceAuthStatus = MSXUserAuthStatus.fromString(json['advanceAuthStatus']);
    failReason = json['failReason'];
    countryName = json['countryName'];
  }
}

class MSXFaEnableStatus {
  MSXValidateItemType? type; //GA,EMAIL,MOBILE
  bool? bind; //是否绑定，0:否，1:是
  bool? enable; //是否启用，0:否，1:是

  MSXFaEnableStatus.fromJson(Map<String, dynamic> json) {
    var typeJson = json['type'];
    type = typeJson == 'GA'
        ? MSXValidateItemType.ga
        : typeJson == 'EMAIL'
            ? MSXValidateItemType.email
            : typeJson == 'MOBILE'
                ? MSXValidateItemType.mobile
                : MSXValidateItemType.passKey;
    bind = json['bind'] == 0 ? false : true;
    enable = json['enable'] == 0 ? false : true;
  }
}
// endregion
