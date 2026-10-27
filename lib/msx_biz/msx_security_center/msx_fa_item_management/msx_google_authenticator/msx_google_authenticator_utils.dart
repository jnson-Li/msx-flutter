import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';

/// 谷歌认证器验证码必须是完整的 6 位数字，避免半截或非法字符触发提交。
bool isGoogleAuthenticatorCodeValid(String? value) {
  return value != null && RegExp(r'^\d{6}$').hasMatch(value);
}

enum MSXGoogleAuthenticatorOperation {
  bind,
  bindSubAccount,
  update,
  updateSubAccount,
}

/// 将安全验证业务类型转换为认证器接口操作，避免绑定和更换请求混用。
MSXGoogleAuthenticatorOperation googleAuthenticatorOperationFor(
    MSXFaBizType faBizType) {
  if (faBizType == MSXFaBizType.bindGa) {
    return MSXGoogleAuthenticatorOperation.bind;
  }
  if (faBizType == MSXFaBizType.bindSubAccountGa) {
    return MSXGoogleAuthenticatorOperation.bindSubAccount;
  }
  if (faBizType == MSXFaBizType.changeSubAccountGa) {
    return MSXGoogleAuthenticatorOperation.updateSubAccount;
  }
  return MSXGoogleAuthenticatorOperation.update;
}
