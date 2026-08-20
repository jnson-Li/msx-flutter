import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';

import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXResetPasswordController extends MSXBaseController {
  final buttonEnable = false.obs;

  RxString storePsw = "".obs;
  RxString oldPsw = "".obs;
  RxString pwdText = "".obs;
  RxString pwdAgainText = "".obs;

  final isPasswordValid = false.obs;

  @override
  void onInit() {
    super.onInit();
  }

  void setOldPsw(String value) {
    oldPsw.value = value;
  }

  //重置密码
  Future<bool> toSetPsw() async {
    MSXLoading.show();
    try {
      await MSXWeb3AccountService.ins.changePassword(oldPwd: oldPsw.value, newPwd: pwdText.value);
      if (MSXWeb3AccountService.ins.getBiometricIndex() == 1) {
        await MSXWeb3AccountService.ins.savePwd(pwdText.value);
      }
      MSXLoading.dismiss();
      return true;
    } catch (e) {
      return false;
    } finally {
      MSXLoading.dismiss();
    }
  }

  // 验证密码
  void validatePassword(String value) {
    pwdText.value = value;
    _checkPasswordValid();
  }

  void validateConfirmPassword(String value) {
    pwdAgainText.value = value;
    _checkPasswordValid();
  }

  void _checkPasswordValid() {
    buttonEnable.value = oldPsw.value.isNotEmpty &&
        pwdText.value.isNotEmpty &&
        pwdText.value == pwdAgainText.value &&
        pwdText.value.trim().length >= 8 &&
        MSXJCRegexp.loginPassword.regexp.hasMatch(pwdText.value);
  }
}
