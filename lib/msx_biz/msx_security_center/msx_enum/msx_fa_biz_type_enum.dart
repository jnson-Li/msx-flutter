import 'package:dartx/dartx.dart';

/// 2fa 验证业务类型
enum MSXFaBizType {
  /// 注册
  register('register'),

  /// 登录
  login('0'),

  /// 绑定谷歌验证器
  bindGa('1'),

  /// 解绑谷歌验证器
  unbindGa('2'),

  /// 绑定手机
  bindMobile('3'),

  /// 更改手机
  changeMobile('4'),

  /// 绑定邮箱
  bindEmail('5'),

  /// 更改邮箱
  changeEmail('6'),

  /// 更改登录密码
  changePassword('11'),

  /// 更改安全密码
  changeSecurityPassword('12'),

  /// 忘记密码
  forgetPassword('13'),

  /// 老用户忘记密码
  oldUserChangePassword('15'),

  /// 忘记安全密码
  forgetSecurityPassword('14'),

  /// 重置邮箱
  resetEmail('31'),

  /// 重置手机
  resetMobile('32'),

  ///更改ga
  // changeGa('67'),
  // changeGa('33'),
  /// 重置谷歌
  resetGa('33'),

  /// 重置邮箱、手机
  resetEmailMobile('34'),

  /// 重置谷歌、邮箱
  resetGaEmail('35'),

  /// 重置谷歌、手机
  resetGaMobile('36'),

  /// 重置谷歌、手机、邮箱
  resetGaMobileEmail('37'),

  /// 重置邮箱
  notLoginResetEmail('41'),

  /// 重置手机
  notLoginResetMobile('42'),

  /// 重置谷歌
  notLoginResetGa('43'),

  /// 重置邮箱、手机
  notLoginResetEmailMobile('44'),

  /// 重置谷歌、邮箱
  notLoginResetGaEmail('45'),

  /// 重置谷歌、手机
  notLoginResetGaMobile('46'),

  /// 重置谷歌、手机、邮箱
  notLoginResetGaMobileEmail('47'),

  /// 初级实名认证
  realAuth('55'),

  /// 高级实名认证
  advanceAuth('56'),

  /// 绑定子账户谷歌验证器
  bindSubAccountGa('64'),

  /// 解绑子账户谷歌
  unbindSubAccountGa('65'),

  /// 提现
  withdraw('101'),

  /// 保存提币地址
  saveWithdrawAddress('102'),

  /// 打开快捷提币
  innerFastWithdraw('103'),

  /// 保存白名单地址
  innerSaveWhiteListAddress('104'),

  /// OTC商家发布广告
  otcPublishAd('111'),

  /// OTC保存支付方式
  otcSavePayMethod('112'),

  /// 旧红包超额，保留代码用于通用安全认证路由解析。
  redPackLimit('125'),

  /// 旧红包发送，保留代码用于通用安全认证路由解析。
  redPack('126'),

  /// 启用安全验证项
  enableUserFa('127'),

  /// 禁用安全验证项
  disableUserFa('128'),

  /// 创建通行密钥
  createPasskeys('129'),

  /// 删除通行密钥
  delPasskeys('130'),

  /// 关闭账号
  closeAccount('132'),

  ///解绑手机号
  unBindMobile('66'),

  ///更改子账号ga
  changeSubAccountGa('68'),

  ///jupay
  settingJuPayPwd('140'),

  ///jucard卡信息
  jucardInfo('142'),

  ///jucard充值
  jucardRecharge('141'),

  ///卡注销
  jucardCancel('143'),

  /// 绑定三方登录账户
  bindThirdAccount('66'),

  /// 解绑三方登录账户
  unbindThirdAccount('67'),

  ///保险库
  safetyWalletAsset('144'),

  /// XCard 业务安全验证（查看卡隐私信息、充卡、冻卡、全球速汇）
  xcard('21'),

  /// 首次设置防钓鱼码（后端业务码固定为 '21'，路由与流程判断通过 fromRouteParams / isAntiPhishingFlow 与 xcard 区分）
  setAntiPhishingCode('21'),

  /// 修改/查看防钓鱼码
  updateAntiPhishingCode('22'),

  other('');

  final String value;

  const MSXFaBizType(this.value);

  static MSXFaBizType? fromString(dynamic value) =>
      MSXFaBizType.values.firstOrNullWhere((element) => element.value == value);

  /// 是否为防钓鱼码相关 2FA 流程（严格按枚举身份判断，不与同 value 的 xcard 混淆）
  bool get isAntiPhishingFlow =>
      this == MSXFaBizType.setAntiPhishingCode ||
      this == MSXFaBizType.updateAntiPhishingCode;

  /// 路由反序列化：优先按精确枚举名还原，区分同后端业务码（如 '21'）的不同场景；
  /// 无枚举名时回退按 value 解析以兼容外部字符串入口。
  static MSXFaBizType? fromRouteParams({String? name, dynamic value}) {
    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      final byName = MSXFaBizType.values
          .firstOrNullWhere((element) => element.name == trimmedName);
      if (byName != null) {
        return byName;
      }
    }
    return fromString(value);
  }

  /// 注册、绑定、更改、重置*手机/邮箱*时，新账号发送验证码的 codeType
  String? get codeType {
    switch (this) {
      case MSXFaBizType.register:
        return '101';
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
        return 'USER_2004';
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
        return 'USER_2006';
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.notLoginResetEmail:
        return 'USER_2015';
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.notLoginResetMobile:
        return 'USER_2016';
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.notLoginResetEmailMobile:
        return 'USER_2018';
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.notLoginResetGaMobile:
        return 'USER_2019';
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.notLoginResetGaEmail:
        return 'USER_2020';
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        return 'USER_2021';
      case MSXFaBizType.unBindMobile:
        return 'USER_2039';
      case MSXFaBizType.changeSubAccountGa:
        return 'USER_2041';
      case MSXFaBizType.bindThirdAccount:
        return 'USER_2041';
      case MSXFaBizType.unbindThirdAccount:
        return 'USER_2042';
      case MSXFaBizType.setAntiPhishingCode:
        return 'USER_2011';
      case MSXFaBizType.updateAntiPhishingCode:
        return 'USER_2012';
      case MSXFaBizType.login:
      case MSXFaBizType.bindGa:
      case MSXFaBizType.unbindGa:
      case MSXFaBizType.changePassword:
      case MSXFaBizType.changeSecurityPassword:
      case MSXFaBizType.forgetPassword:
      case MSXFaBizType.oldUserChangePassword:
      case MSXFaBizType.forgetSecurityPassword:
      case MSXFaBizType.resetGa:
      case MSXFaBizType.notLoginResetGa:
      case MSXFaBizType.realAuth:
      case MSXFaBizType.advanceAuth:
      case MSXFaBizType.bindSubAccountGa:
      case MSXFaBizType.unbindSubAccountGa:
      case MSXFaBizType.withdraw:
      case MSXFaBizType.saveWithdrawAddress:
      case MSXFaBizType.innerFastWithdraw:
      case MSXFaBizType.innerSaveWhiteListAddress:
      case MSXFaBizType.otcPublishAd:
      case MSXFaBizType.otcSavePayMethod:
      case MSXFaBizType.redPackLimit:
      case MSXFaBizType.redPack:
      case MSXFaBizType.enableUserFa:
      case MSXFaBizType.disableUserFa:
      case MSXFaBizType.createPasskeys:
      case MSXFaBizType.delPasskeys:
      case MSXFaBizType.closeAccount:
      case MSXFaBizType.settingJuPayPwd:
      case MSXFaBizType.jucardInfo:
      case MSXFaBizType.jucardRecharge:
      case MSXFaBizType.jucardCancel:
      case MSXFaBizType.safetyWalletAsset:
      case MSXFaBizType.xcard:
      case MSXFaBizType.other:
        break;
    }
    return null;
  }

  /// 是否是重置
  bool get isReset {
    switch (this) {
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.resetGa:
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetEmail:
      case MSXFaBizType.notLoginResetMobile:
      case MSXFaBizType.notLoginResetGa:
      case MSXFaBizType.notLoginResetEmailMobile:
      case MSXFaBizType.notLoginResetGaEmail:
      case MSXFaBizType.notLoginResetGaMobile:
      case MSXFaBizType.notLoginResetGaMobileEmail:
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
      case MSXFaBizType.changePassword:
      case MSXFaBizType.changeSubAccountGa:
      case MSXFaBizType.bindSubAccountGa:
        return true;
      default:
        return false;
    }
  }

  /// 是否是重置安全项流程（验证页仅承载可用验证项校验，不承载新账号表单）
  ///
  /// 与 [isReset] 的区别：bind*/change* 等常规业务虽也算"重置语义"，
  /// 但会展示业务警示条与专属表单，不属于重置流程页形态。
  bool get isResetFlow {
    switch (this) {
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.resetGa:
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetEmail:
      case MSXFaBizType.notLoginResetMobile:
      case MSXFaBizType.notLoginResetGa:
      case MSXFaBizType.notLoginResetEmailMobile:
      case MSXFaBizType.notLoginResetGaEmail:
      case MSXFaBizType.notLoginResetGaMobile:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        return true;
      default:
        return false;
    }
  }
}
