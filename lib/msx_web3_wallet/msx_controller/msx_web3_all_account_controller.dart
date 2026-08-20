import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3AllAccountController extends MSXBaseController{

  final RxList<WalletEntity> walletList = <WalletEntity>[].obs;
  final RxString totalAsset = "".obs;
  final RxString uni = "".obs;
  final RxInt selectIndex = 0.obs;

  final RxString itemAssets = "".obs;

  @override
  void onInit() {
    super.onInit();
    getWalletList();
  }

  Future setSelectWallet({required num account,required String userId}) async {
    await MSXWeb3AccountService.ins.setSelectWalletInfo(account: account,userId: userId);
  }

  Future getWalletList({bool isCreate = false}) async{
    try{
      MSXLoading.show();

      await MSXWeb3AccountService.ins.getSelectWalletInfo();

      var list =  await MSXWeb3AccountService.ins.getWalletList();

      var selectWallet = MSXWeb3AccountService.ins.selectWallet;

      if(selectWallet==null){
        selectIndex.value = 0;
      }else{
        for(int i = 0;i<list.length;i++){
          if(list[i].account == selectWallet.account
              && list[i].userId == selectWallet.userId){
            selectIndex.value = i;
            break;
          }
        }
      }

      if(isCreate){
        await setSelectWallet(account: list[selectIndex.value].account,userId: list[selectIndex.value].userId);
      }
      walletList.value = list;
    }catch(e){
      XCMToast.error(e.toString());
    }finally{
      MSXLoading.dismiss();
    }
  }


}