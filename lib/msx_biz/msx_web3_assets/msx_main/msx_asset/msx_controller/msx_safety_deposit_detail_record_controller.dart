import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';

class MSXSafetyDepositDetailRecordController extends GetxController {
  String? id;
  Rxn<MSXWalletsBillWithdrawDetailModel> withdrawDetail =
      Rxn<MSXWalletsBillWithdrawDetailModel>();


  @override
  void onReady() {
    super.onReady();
    getWithdrawData(withdrawId: id ?? '');
  }


  @override
  void onClose() {
    super.onClose();
  }

  Future getWithdrawData({String withdrawId = ""}) async {
    try {
      withdrawDetail.value =
          await MSXWalletRepository().getWithdrawDetail(withdrawId, true);
    } catch (e, stackTrace) {
    }
  }
}
