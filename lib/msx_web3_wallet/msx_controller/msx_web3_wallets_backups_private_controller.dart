import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3WalletsBackupsPrivateController extends MSXBaseController{
  final isPasswordValid = true.obs;
  final pwdText = "".obs;


  Future<bool> getPrivateKey(String psw) async{
    MSXLoading.show();
    try{
      await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((value){
        pwdText.value = value;
      });
      checkPasswordValid();
      MSXLoading.dismiss();
      return true;
    }catch(e){

    }
    checkPasswordValid();
    MSXLoading.dismiss();
    return false;

  }

  void checkPasswordValid() {
    isPasswordValid.value = pwdText.value.trim().isEmpty;
  }
}