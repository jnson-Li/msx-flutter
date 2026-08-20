import 'package:msx/msx_common/msx_toast.dart';
import 'package:get/get.dart';

import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXSetupPasswordController extends MSXBaseController {
  final pwdText = ''.obs;
  final pwdAgainText = ''.obs;
  final isPasswordValid = false.obs;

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
    isPasswordValid.value = pwdText.value.isNotEmpty &&
        pwdText.value == pwdAgainText.value &&
        pwdText.value.trim().length >= 8 &&
        MSXJCRegexp.loginPassword.regexp.hasMatch(pwdText.value);
  }


  Future<bool> createWallet(bool isImport) async{
    MSXLoading.show();
    try{
      await MSXWeb3AccountService.ins.addUser(!isImport, pwdText.value);
      MSXLoading.dismiss();
      return true;
    }catch(e){
      XCMToast.error("${e.toString()}");
    }
    return false;


  }

}
