import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 安全中心主页分组
enum MSXSecurityCenterMainGroup implements Comparable<MSXSecurityCenterMainGroup> {
  /// 双重身份认证
  twoFA(0),

  /// 密码设置
  passwordSettings(1),

  /// 密码和登录管理
  passwordAndLoginManagement(2),

  /// 提币设置
  withdrawSettings(3),

  /// 账号管理
  accountManagement(4);

  final int value;

  const MSXSecurityCenterMainGroup(this.value);

  @override
  int compareTo(MSXSecurityCenterMainGroup other) => value.compareTo(other.value);

  /// 标题
  String title(BuildContext context) {
    switch (this) {
      case MSXSecurityCenterMainGroup.twoFA:
        return context.l10n().tfa_Identity_auth;
      case MSXSecurityCenterMainGroup.passwordSettings:
        return context.l10n().security_password_settings;
      case MSXSecurityCenterMainGroup.passwordAndLoginManagement:
        return context.l10n().tfa_pwd_manage;
      case MSXSecurityCenterMainGroup.withdrawSettings:
        return context.l10n().wallet_withdraw_setting;
      case MSXSecurityCenterMainGroup.accountManagement:
        return context.l10n().tfa_account_manage;
    }
  }
}

/// 安全中心主页设置项
enum MSXSecurityCenterMainItem {
  /// 谷歌身份验证器
  google,

  /// 邮箱
  email,

  /// 手机号
  mobile,

  /// 通行密钥
  passkeys,

  /// 登录密码
  loginPassword,

  /// 防钓鱼码
  antiPhishingCode,

  /// 关联账号
  linkedAccount,

  /// 面容ID解锁
  faceID,

  /// 指纹解锁
  touchID,

  /// 手势
  gesture,

  /// 快捷提币
  quickWithdraw,

  /// 关闭账号
  closeAccount;

  /// 标题
  String title(BuildContext context) {
    switch (this) {
      case MSXSecurityCenterMainItem.google:
        return context.l10n().tfa_google_auth;
      case MSXSecurityCenterMainItem.email:
        return context.l10n().wallet_withdraw_email;
      case MSXSecurityCenterMainItem.mobile:
        return context.l10n().wallet_withdraw_phone_number;
      case MSXSecurityCenterMainItem.passkeys:
        return context.l10n().setting_fido_title_center;
      case MSXSecurityCenterMainItem.linkedAccount:
        return context.l10n().account_linking;
      case MSXSecurityCenterMainItem.loginPassword:
        return context.l10n().user_login_pwd;
      case MSXSecurityCenterMainItem.antiPhishingCode:
        return context.l10n().anti_phishing_code;
      case MSXSecurityCenterMainItem.faceID:
        return context.l10n().face_id_unlock;
      case MSXSecurityCenterMainItem.touchID:
        return context.l10n().touch_id_unlock;
      case MSXSecurityCenterMainItem.gesture:
        return context.l10n().geature_unlock;
      case MSXSecurityCenterMainItem.quickWithdraw:
        return context.l10n().wallet_quick_withdrawals;
      case MSXSecurityCenterMainItem.closeAccount:
        return context.l10n().close_account;
    }
  }

  /// 分组
  MSXSecurityCenterMainGroup get group {
    switch (this) {
      case MSXSecurityCenterMainItem.google:
      case MSXSecurityCenterMainItem.email:
      case MSXSecurityCenterMainItem.mobile:
      case MSXSecurityCenterMainItem.loginPassword:
      case MSXSecurityCenterMainItem.passkeys:
        return MSXSecurityCenterMainGroup.twoFA;
      case MSXSecurityCenterMainItem.antiPhishingCode:
        return MSXSecurityCenterMainGroup.passwordSettings;
      case MSXSecurityCenterMainItem.linkedAccount:
      case MSXSecurityCenterMainItem.faceID:
      case MSXSecurityCenterMainItem.touchID:
      case MSXSecurityCenterMainItem.gesture:
        return MSXSecurityCenterMainGroup.passwordAndLoginManagement;
      case MSXSecurityCenterMainItem.quickWithdraw:
        return MSXSecurityCenterMainGroup.withdrawSettings;
      case MSXSecurityCenterMainItem.closeAccount:
        return MSXSecurityCenterMainGroup.accountManagement;
    }
  }
}

/// 2FA类型
enum MSXSecurityFaType {
  /// 谷歌验证
  ga('GA'),

  /// 邮箱
  email('EMAIL'),

  /// 手机
  // mobile('MOBILE'),

  /// 通行密钥
  passkey('PASSKEY');

  final String value;

  const MSXSecurityFaType(this.value);

  static MSXSecurityFaType? fromString(dynamic value) => MSXSecurityFaType.values
      .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().ga_verify;
      case MSXSecurityFaType.email:
        return context.l10n().email_auth;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().phone_verify;
      case MSXSecurityFaType.passkey:
        return context.l10n().passkey_fido_title;
    }
  }

  /// 未绑定提示语
  String notBoundText(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().had_no_bind_ga;
      case MSXSecurityFaType.email:
        return context.l10n().had_no_bind_email;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().had_no_bind_phone;
      case MSXSecurityFaType.passkey:
        return context.l10n().passkey_list_empty;
    }
  }

  /// 已绑定提示语
  String boundText(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().had_bind_ga;
      case MSXSecurityFaType.email:
        return context.l10n().had_bind_email;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().had_bind_phone;
      case MSXSecurityFaType.passkey:
        return '';
    }
  }

  /// 绑定提示语
  String bindText(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().bind_enable_ga;
      case MSXSecurityFaType.email:
        return context.l10n().bind_enable_email;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().bind_enable_phone;
      case MSXSecurityFaType.passkey:
        return '';
    }
  }

  /// 更改提示语
  String changeText(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().change_ga;
      case MSXSecurityFaType.email:
        return context.l10n().change_email;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().change_phone;
      case MSXSecurityFaType.passkey:
        return '';
    }
  }

  /// 解除绑定提示语
  String unbindText(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().unbind_ga;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().unbind_phone;
      default:
        return '';
    }
  }

  /// 开启提示
  String enableTips(BuildContext context) {
    switch (this) {
      case MSXSecurityFaType.ga:
        return context.l10n().ga_tips;
      case MSXSecurityFaType.email:
        return context.l10n().email_tips;
      // case MSXSecurityFaType.mobile:
      //   return context.l10n().phone_tips;
      case MSXSecurityFaType.passkey:
        return '';
    }
  }

  /// 图片资源地址
  String get assetPath {
    switch (this) {
      case MSXSecurityFaType.ga:
        return MsximageAsset.assetSvgMsxSecurityFaGoogleLogo;
      case MSXSecurityFaType.email:
        return MsximageAsset.assetSvgMsxSecurityFaEmailLogo;
      case MSXSecurityFaType.passkey:
        return '';
    }
  }
}

/// 2FA 状态
enum MSXSecurityFaStatus {
  /// 未绑定
  notConnected,

  /// 已绑定，未启用
  // notEnabled,

  /// 已绑定，已启用
  enabled,

  /// 未知
  unknown;

  String title(BuildContext context) {
    switch (this) {
      case MSXSecurityFaStatus.notConnected:
        // case MSXSecurityFaStatus.notEnabled:
        return context.l10n().permission_rejected;
      case MSXSecurityFaStatus.enabled:
        return context.l10n().permission_allowed;
      case MSXSecurityFaStatus.unknown:
        return '';
    }
  }
}

/// 2FA 安全等级
enum MSXSecurityFaLevel {
  /// 低
  low,

  /// 中
  middle,

  /// 高
  high;

  String title(BuildContext context) {
    switch (this) {
      case MSXSecurityFaLevel.low:
        return context.l10n().tfa_low;
      case MSXSecurityFaLevel.middle:
        return context.l10n().tfa_middle;
      case MSXSecurityFaLevel.high:
        return context.l10n().tfa_high;
    }
  }

  /// 图标
  String asset(BuildContext context) {
    switch (this) {
      case MSXSecurityFaLevel.low:
        return context.assetNoDark(MsximageAsset.assetWebpMsxSecurityTwoFaLevelLow);
      case MSXSecurityFaLevel.middle:
        return context.assetNoDark(MsximageAsset.assetWebpMsxSecurityTwoFaLevelMiddle);
      case MSXSecurityFaLevel.high:
        return context.assetNoDark(MsximageAsset.assetWebpMsxSecurityTwoFaLevelHigh);
    }
  }
}

/// 验证项类型
enum MSXValidateItemType {
  /// 邮箱
  email(0),

  /// 手机
  mobile(1),

  /// 谷歌验证
  ga(2),

  /// 100:通行密钥
  passKey(100);

  final int value;

  const MSXValidateItemType(this.value);

  static MSXValidateItemType? fromInt(dynamic value) =>
      MSXValidateItemType.values.firstOrNullWhere(
          (element) => element.value.toString() == value.toString());

  String title(BuildContext context) {
    switch (this) {
      case MSXValidateItemType.email:
        return context.l10n().wallet_withdraw_email;
      case MSXValidateItemType.mobile:
        return context.l10n().wallet_withdraw_phone_number;
      case MSXValidateItemType.ga:
        return context.l10n().google_verify;
      case MSXValidateItemType.passKey:
        return context.l10n().passkey_fido_title;
    }
  }

  String asset(BuildContext context) {
    switch (this) {
      case MSXValidateItemType.email:
        return context.asset(MsximageAsset.assetSvgMsx2faEmailAuth, noDark: true);
      case MSXValidateItemType.mobile:
        return context.asset(MsximageAsset.assetSvgMsx2faPhoneAuth, noDark: true);
      case MSXValidateItemType.ga:
        return context.asset(MsximageAsset.assetSvgMsx2faGoogleAuth, noDark: true);
      case MSXValidateItemType.passKey:
        return context.asset(MsximageAsset.assetSvgMsx2faPasskeyIcon, noDark: true);
    }
  }
}

/// 输入框类型
enum MSXSecurityCenterInputType {
  /// 默认
  normal,

  /// 邮箱验证码
  emailCode,

  /// 手机验证码
  mobileCode,

  /// 谷歌验证码
  googleCode,

  /// 密码
  password,

  /// 邮箱
  email,

  /// 手机
  mobile,

  ///
  uid,
}

/// 登录类型
enum MSXLoginType {
  mobile('MOBILE'),
  email('EMAIL'),
  subAccount('ACCOUNT');

  final String value;

  const MSXLoginType(this.value);

  static MSXLoginType? fromString(dynamic value) =>
      MSXLoginType.values.firstOrNullWhere((element) => element.value == value);
}

/// 通行密钥跨设备类型
enum MSXAuthenticatorAttachment {
  platform('platform'),

  /// 跨设备
  crossPlatform('cross-platform');

  final String value;

  const MSXAuthenticatorAttachment(this.value);

  static MSXAuthenticatorAttachment? fromString(dynamic value) =>
      MSXAuthenticatorAttachment.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 手势解锁类型
enum MSXGesturePasswordType {
  /// 开启
  open,

  /// 关闭
  close,

  /// 校验
  auth;
}

