import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3ContainerController extends MSXBaseController {
  RxBool hasWallet = false.obs;



  Future<bool> checkWalletExists() async {
    try {
      var result = await MSXWeb3AccountService.ins.hasUser();
      hasWallet.value = result;
      return result;
    } catch (e) {
      return false;
    }
  }
}
