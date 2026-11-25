import 'package:dartx/dartx.dart';

enum MSXSendCodeStatus {
  /// 初始状态
  ready,

  /// 倒计时
  countdown,

  /// 重试
  retry;
}

enum MSXSecurityCodeType {
  /// 0:邮箱
  register("101"),

  /// 1:手机
  login("USER_2001");

  final String value;

  const MSXSecurityCodeType(this.value);

  static MSXSecurityCodeType? fromString(dynamic value) => MSXSecurityCodeType.values
      .firstOrNullWhere(
        (element) => element.value == value,
      );
}

/// 发送验证码类型
enum MSXSecurityMsgType {
  /// 0 非语音验证码 1语音验证码 2邮箱验证码

  /// 0:非语音验证码
  sms(0),

  /// 1:语音验证码
  voice(1),

  /// 2:邮箱验证码
  emil(2);

  final int value;

  const MSXSecurityMsgType(this.value);

  static MSXSecurityMsgType? fromInt(dynamic value) => MSXSecurityMsgType.values
      .firstOrNullWhere((element) => element.value == value);
}
