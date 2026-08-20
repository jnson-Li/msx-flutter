import 'package:msx/msx_web3_wallet/msx_util/msx_regexp.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3WalletsEntryController extends MSXBaseController {
  final pwdText = ''.obs;
  final isPasswordValid = false.obs;

  final isImport = false.obs;


  void checkPasswordValid() {
    isPasswordValid.value = pwdText.value.isNotEmpty && MSXJCRegexp.loginPassword.regexp.hasMatch(pwdText.value);
  }


  Future<bool> checkWalletExists() async {
    try {
      var result = await MSXWeb3AccountService.ins.hasUser();
      return result;
    } catch (e) {
      return false;
    }
  }
}
