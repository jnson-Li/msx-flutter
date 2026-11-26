import 'dart:core';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_score.dart';

class MSXUserInfoModel {
  String? token;

  /// 账户级别 1:主账户 2:子账户
  int? userAccountLevel;

  /// 子账户 ID
  int? accountId;

  /// 登录状态码 1：登录正常 2：需要Google登录验证 3：需要异地登录验证 4：需要2和3的验证 5：需要设置资金安全密码
  int? code;

  /// 用户ID
  int? userId;
  String? userIdStr;

  /// 用户名
  String? userName;
  String? headImgUrl;
  String? nickName;
  bool? isModifyImgOrNick;
  int? imgTimesRemaining;
  int? nickTimesRemaining;
  int? maxImgTimes; // 最大头像修改次数
  int? maxNickTimes; //最大昵称修改次数
  int? timezone;

  /// 上级推荐人ID
  String? recommendId;

  /// 邀请码
  String? recommendCode;

  /// vip级别(从1开始)
  int? userVipLevel;

  /// vip名称(从VIP0开始)
  String? userVipLevelName;

  // 用户认证信息
  /// 手机号码对应国家码
  String? countryCode;

  /// 手机号
  String? mobile;

  /// 是否手机认证： 0：否，1：是
  int? mobileAuth;

  /// 修改手机审核状态  0未提交，1审核中，2审核通过，3审核不通过
  int? mobileAuthStatus;
  String? mobileAuthTime;

  /// 失败原因
  String? mobileStatusMemo;

  /// 邮箱
  String? email;

  /// 是否邮箱认证： 0：否，1：是
  int? emailAuth;

  /// 修改email审核状态  0未提交，1审核中，2审核通过，3审核不通过
  int? emailAuthStatus;
  String? emailAuthTime;

  /// 失败原因
  String? emailStatusMemo;

  /// 是否开启GoogleAuth： 0：否，1：是
  int? googleAuth;

  /// 修改Google审核状态  0未提交，1审核中，2审核通过，3审核不通过
  int? googleAuthStatus;
  String? gaAuthTime;
  String? googleStatusMemo;

  /// 实名认证姓名，未认证时为空
  String? realName;
  int? kycAuthCountryId;

  /// 实名认证等级 0 未认证 2 实名认证通过  3 企业认证
  int? authLevel;

  /// 初级实名认证状态 0:未提交 1:审核失败 2:通过
  int? initialAuth;

  /// 高级实名认证状态 0:未提交 1:审核失败 2:通过
  int? realAuth;

  // 用户安全信息
  /// 注册时间
  String? regTime;
  int? regCountryId;

  /// 是否设置登录密码： 0：否，1：是
  String? loginPwd;

  /// 登录密码强度0-5
  int? loginPwdLevel;

  /// 是否设置资金密码： 0：否，1：是
  String? safePwd;

  /// 资金密码强度0-5
  int? safePwdLevel;

  /// 上次登录IP
  String? lastLoginIp;

  /// 上次登录时间
  String? lastLoginTime;
  int? lastLoginCountryId;

  /// 登录验证策略： 1.密码（默认） 2.密码+Google验证码 3.密码+异地登录验证 4. 密码+Google验证码+异地登录验证
  int? loginAuth;

  /// 合约状态：0-未开通；1-已开通
  int? futuresOpenStatus;

  String? openId;

  // 全币种token
  String? allCoinToken;

  // 全币种userID
  String? allCoinOpenCode;

  /// 是否绑定矿池
  int? miningOpenStatus;

  /// 账户类型 1: 沙盒账户 0: 非沙盒账户
  int? isSandBox;

  /// XCard 代理商资格展示状态：0-已确认无资格；1-有效资格；2-未确认、关闭或依赖故障。
  /// 仅用于入口展示，进入代理商中心前服务端签票时会再次核验资格。
  int? xcardAgentStatus;

  int? syncUserFlag;
  String? allCoinContractOpenStatus;
  String? antiFishingCode;
  String? signType;
  int? existSubAccount;
  String? organizationAppId;

  MSXUserInfoModel({
    this.token,
    this.userAccountLevel,
    this.accountId,
    this.code,
    this.userId,
    this.userIdStr,
    this.userName,
    this.headImgUrl,
    this.nickName,
    this.isModifyImgOrNick,
    this.imgTimesRemaining,
    this.nickTimesRemaining,
    this.maxImgTimes,
    this.maxNickTimes,
    this.timezone,
    this.recommendId,
    this.recommendCode,
    this.userVipLevel,
    this.userVipLevelName,
    this.countryCode,
    this.mobile,
    this.mobileAuth,
    this.mobileAuthStatus,
    this.mobileAuthTime,
    this.mobileStatusMemo,
    this.email,
    this.emailAuth,
    this.emailAuthStatus,
    this.emailAuthTime,
    this.emailStatusMemo,
    this.googleAuth,
    this.googleAuthStatus,
    this.gaAuthTime,
    this.googleStatusMemo,
    this.realName,
    this.kycAuthCountryId,
    this.authLevel,
    this.initialAuth,
    this.realAuth,
    this.regTime,
    this.regCountryId,
    this.loginPwd,
    this.loginPwdLevel,
    this.safePwd,
    this.safePwdLevel,
    this.lastLoginIp,
    this.lastLoginTime,
    this.lastLoginCountryId,
    this.loginAuth,
    this.futuresOpenStatus,
    this.openId,
    this.allCoinToken,
    this.allCoinOpenCode,
    this.miningOpenStatus,
    this.syncUserFlag,
    this.allCoinContractOpenStatus,
    this.antiFishingCode,
    this.signType,
    this.existSubAccount,
    this.organizationAppId,
    this.isSandBox,
    this.xcardAgentStatus,
  });

  MSXUserInfoModel.fromJson(Map<String, dynamic> json) {
    if (json['token'] != null) {
      token = json['token'];
    }
    userAccountLevel = json['userAccountLevel'];
    accountId = json['accountId'];
    code = json['code'];
    userId = json['userId'];
    userIdStr = json['userIdStr'];
    userName = json['userName'];
    headImgUrl = json['headImgUrl'];
    nickName = json['nickName'];
    isModifyImgOrNick = json['isModifyImgOrNick'];
    imgTimesRemaining = json['imgTimesRemaining'];
    nickTimesRemaining = json['nickTimesRemaining'];
    maxImgTimes = json['maxImgTimes'];
    maxNickTimes = json['maxNickTimes'];
    timezone = json['timezone'];
    recommendId = json['recommendId'];
    recommendCode = json['recommendCode'];
    userVipLevel = json['userVipLevel'];
    userVipLevelName = json['userVipLevelName'];
    countryCode = json['countryCode'];
    mobile = json['mobile'];
    mobileAuth = json['mobileAuth'];
    mobileAuthStatus = json['mobileAuthStatus'];
    mobileAuthTime = json['mobileAuthTime'];
    mobileStatusMemo = json['mobileStatusMemo'];
    email = json['email'];
    emailAuth = json['emailAuth'];
    emailAuthStatus = json['emailAuthStatus'];
    emailAuthTime = json['emailAuthTime'];
    emailStatusMemo = json['emailStatusMemo'];
    googleAuth = json['googleAuth'];
    googleAuthStatus = json['googleAuthStatus'];
    gaAuthTime = json['gaAuthTime'];
    googleStatusMemo = json['googleStatusMemo'];
    realName = json['realName'];
    kycAuthCountryId = json['kycAuthCountryId'];
    authLevel = json['authLevel'];
    initialAuth = json['initialAuth'];
    realAuth = json['realAuth'];
    regTime = json['regTime'];
    regCountryId = json['regCountryId'];
    loginPwd = json['loginPwd'];
    loginPwdLevel = json['loginPwdLevel'];
    safePwd = json['safePwd'];
    safePwdLevel = json['safePwdLevel'];
    lastLoginIp = json['lastLoginIp'];
    lastLoginTime = json['lastLoginTime'];
    lastLoginCountryId = json['lastLoginCountryId'];
    loginAuth = json['loginAuth'];
    futuresOpenStatus = json['futuresOpenStatus'];
    openId = json['openId'];
    allCoinToken = json['allCoinToken'];
    allCoinOpenCode = json['allCoinOpenCode'];
    miningOpenStatus = json['miningOpenStatus'];
    syncUserFlag = json['syncUserFlag'];
    allCoinContractOpenStatus = json['allCoinContractOpenStatus'];
    antiFishingCode = json['antiFishingCode'];
    signType = json['signType'];
    existSubAccount = json['existSubAccount'];
    organizationAppId = json['organizationAppId'];
    isSandBox = json['isSandBox'];
    xcardAgentStatus = parseXcardAgentStatus(json['xcardAgentStatus']);
  }

  /// 兼容整数及数字字符串；缺失或非法值返回 null，按“未确认”处理，不展示代理商入口。
  static int? parseXcardAgentStatus(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['token'] = token;
    data['userAccountLevel'] = userAccountLevel;
    data['accountId'] = accountId;
    data['code'] = code;
    data['userId'] = userId;
    data['userIdStr'] = userIdStr;
    data['userName'] = userName;
    data['headImgUrl'] = headImgUrl;
    data['nickName'] = nickName;
    data['isModifyImgOrNick'] = isModifyImgOrNick;
    data['imgTimesRemaining'] = imgTimesRemaining;
    data['nickTimesRemaining'] = nickTimesRemaining;
    data['maxImgTimes'] = maxImgTimes;
    data['maxNickTimes'] = maxNickTimes;
    data['timezone'] = timezone;
    data['recommendId'] = recommendId;
    data['recommendCode'] = recommendCode;
    data['userVipLevel'] = userVipLevel;
    data['userVipLevelName'] = userVipLevelName;
    data['countryCode'] = countryCode;
    data['mobile'] = mobile;
    data['mobileAuth'] = mobileAuth;
    data['mobileAuthStatus'] = mobileAuthStatus;
    data['mobileAuthTime'] = mobileAuthTime;
    data['mobileStatusMemo'] = mobileStatusMemo;
    data['email'] = email;
    data['emailAuth'] = emailAuth;
    data['emailAuthStatus'] = emailAuthStatus;
    data['emailAuthTime'] = emailAuthTime;
    data['emailStatusMemo'] = emailStatusMemo;
    data['googleAuth'] = googleAuth;
    data['googleAuthStatus'] = googleAuthStatus;
    data['gaAuthTime'] = gaAuthTime;
    data['googleStatusMemo'] = googleStatusMemo;
    data['realName'] = realName;
    data['kycAuthCountryId'] = kycAuthCountryId;
    data['authLevel'] = authLevel;
    data['initialAuth'] = initialAuth;
    data['realAuth'] = realAuth;
    data['regTime'] = regTime;
    data['regCountryId'] = regCountryId;
    data['loginPwd'] = loginPwd;
    data['loginPwdLevel'] = loginPwdLevel;
    data['safePwd'] = safePwd;
    data['safePwdLevel'] = safePwdLevel;
    data['lastLoginIp'] = lastLoginIp;
    data['lastLoginTime'] = lastLoginTime;
    data['lastLoginCountryId'] = lastLoginCountryId;
    data['loginAuth'] = loginAuth;
    data['futuresOpenStatus'] = futuresOpenStatus;
    data['openId'] = openId;
    data['allCoinToken'] = allCoinToken;
    data['allCoinOpenCode'] = allCoinOpenCode;
    data['miningOpenStatus'] = miningOpenStatus;
    data['syncUserFlag'] = syncUserFlag;
    data['allCoinContractOpenStatus'] = allCoinContractOpenStatus;
    data['antiFishingCode'] = antiFishingCode;
    data['signType'] = signType;
    data['existSubAccount'] = existSubAccount;
    data['organizationAppId'] = organizationAppId;
    data['isSandBox'] = isSandBox;
    data['xcardAgentStatus'] = xcardAgentStatus;
    return data;
  }

  String? getUID() {
    return (userAccountLevel == 1 ? userId : accountId).toString();
  }

  //是否是子账户
  bool isSubAccount() {
    return userAccountLevel == 2;
  }

  //是否是主账户
  bool isMasterAccount() {
    return userAccountLevel == 1;
  }

  /// 是否具备有效 XCard 代理商资格（状态 1）；0、2 及缺失均不展示代理商入口。
  bool get hasXcardAgentQualification => xcardAgentStatus == 1;

  /// 是否是沙盒账户
  bool get isSandBoxAccount {
    return isSandBox == 1;
  }

  bool isNotAuth() {
    return authLevel != 2 && authLevel != 3;
  }

  /// 地址证明
  bool isNotAddressAuth() {
    return authLevel != 2 && authLevel != 3;
  }

  bool getHadModifyImgOrNick() {
    return isModifyImgOrNick == true;
  }

  /// 是否创建登录密码
  bool get isCreatLoginPwd {
    return loginPwd == '1';
  }

  /// 是否已设置防钓鱼码
  bool get hasAntiPhishingCode {
    return (antiFishingCode ?? '').trim().isNotEmpty;
  }

  /// 真实VIP等级
  int get realUserVipLevel {
    return (userVipLevel ?? 1) - 1;
  }

  /// 六项安全分数；设备能力和通行密钥绑定状态由展示状态统一提供。
  int securityLevel({bool passkeySupported = false, bool passkeyBound = false}) {
    return securityScore(
      google: googleAuth == 1,
      email: emailAuth == 1,
      password: isCreatLoginPwd,
      verified: !isNotAuth(),
      passkeySupported: passkeySupported,
      passkeyBound: passkeyBound,
      antiPhishing: hasAntiPhishingCode,
    );
  }
}
