import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWalletTabCoinController extends MSXBaseController {
  RxString chainId = "".obs;
  RxString address = "".obs;
  RxString userId = "".obs;
  RxInt account = 0.obs;
  @override
  void onInit() {
    super.onInit();
  }

  Future getWalletInfo() async {
    try {
      MSXWeb3AccountService.ins.getWallet().then((result) {
        userId.value = result.userId;
        account.value = result.account;
      });
    } catch (e) {
      userId.value = "";
    }
  }
}
