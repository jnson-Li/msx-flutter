import 'package:msx/msx_common/msx_common_export.dart';

enum MSXJCRegexp {
  /// 手机
  phone,

  /// 邮箱
  email,

  /// 登录密码
  loginPassword,

  /// 验证码
  code;

  /// 正则表达式
  RegExp get regexp {
    switch (this) {
      case MSXJCRegexp.phone:
        return RegExp(r'^[0-9]{5,11}$');
      case MSXJCRegexp.email:
        return RegExp(r'^([a-zA-Z0-9_.-])+@([a-z0-9A-Z]+(-[a-z0-9A-Z]+)*\.)+[a-zA-Z]{2,}$');
      case MSXJCRegexp.loginPassword:
        return RegExp(r'^(?!.*\s)(?!^[\u4e00-\u9fa5]+$)(?=.*[0-9].*)(?=.*[A-Z].*).{8,1000}$');
      case MSXJCRegexp.code:
        return RegExp(r'^[0-9]*$');
    }
  }

  String? regexpWarning(BuildContext context) {
    switch (this) {
      case MSXJCRegexp.phone:
        return context.l10n().tfa_input_right_phone;
      case MSXJCRegexp.email:
        return context.l10n().tfa_input_right_email;
      case MSXJCRegexp.loginPassword:
        return context.l10n().tfa_pwd_error_content;
      case MSXJCRegexp.code:
        return null;
    }
  }
}
