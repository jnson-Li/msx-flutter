import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_web3_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/auto_deposit_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_single_switch_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_web3_home_assets_model.dart';

enum MSXAutoInvestType{
  openAll('open_all'),
  partiallyOn('partially_on'),
  active('active'),
  other('other');

  const MSXAutoInvestType(this.value);
  final String value;
}

class MSXSafetyAutoInvestController extends MSXBaseController{

  var autoInvestType = MSXAutoInvestType.active.obs;

  final RxBool openAll = false.obs;

  final RxBool visLearnMoreView = true.obs;

  final RxBool hasShowCard = true.obs;

  var isDepositLoading = false.obs;//锁
  var depositLoadState = MSXLoadState2.success.obs;
  var depositHasMore = true.obs;

  final RxList<AutoDepositList> listDeposit =
      <AutoDepositList>[].obs;

  final RxString walletAddress = "".obs;

  final RxInt safetyWalletId = 0.obs;

  var depositPage = 1;
  final pageSize = 20;

  void changeAutoInvestType(MSXAutoInvestType newType) {
    autoInvestType.value = newType;
  }


  //列表数据
  Future getListAutoDepositList({
    required int safetyWalletId,
    bool isLoading = false,
    bool isRefresh = false,
    bool isLoadMore = false,
  }) async{

    if (isDepositLoading.value) return;

    try{
      isDepositLoading.value = true;
      if (isLoading){
        MSXLoading.show();
        depositLoadState.value = MSXLoadState2.loading;
      }

      if (isRefresh) {
        depositPage = 1;
        depositHasMore.value = true;
      } else if (isLoadMore) {
        if (!depositHasMore.value) {
          return;
        }
        depositPage++;
      }

      var map={
        "page":depositPage,
        "size":pageSize,
        "safetyWalletId":safetyWalletId
      };

      var res = await MSXSafetyWalletSpotRepository().getAutoDepositList(params: map);

      if(res!=null && res.items!=null){

        if (isRefresh) {
          listDeposit.value = res.items!;

        } else if (isLoadMore) {
          listDeposit.addAll(res.items!);

        } else {
          listDeposit.value = res.items!;
        }
        for(var item in listDeposit){

        }

        try{
          var web3ResList = await getWeb3CoinList();

          for (var depositItem in listDeposit) {
            try {
              final matchedWeb3Item = web3ResList.firstWhere(
                      (web3Item) =>  web3Item.contract_address?.toLowerCase() == depositItem.contract?.toLowerCase()
              );
              depositItem.icon = matchedWeb3Item.icon;
            } catch (_) {
            }
          }

        }catch(_){

        }

        // 判断是否还有更多数据
        depositHasMore.value = listDeposit.length < (res.totalCount??0);
        depositLoadState.value = MSXLoadState2.success;
      }else{
        depositLoadState.value = MSXLoadState2.error;
      }

    }catch(e){
      depositLoadState.value = MSXLoadState2.error;
    }finally{
      isDepositLoading.value = false;
      if(isLoading){
        MSXLoading.dismiss();
      }
    }
  }

  //输入框提交
  Future<bool> setEditItem({required int id,required String amount,required int time}) async{
    try{
      MSXLoading.show();
      var map={
        "minTransferAmount":amount,
        "fundIdleTime":time,
        "id":id
      };
      var res = await MSXSafetyWalletSpotRepository().setCoinInput(params: map);
      return res;
    }catch(e){
      return false;
    }finally{
      MSXLoading.dismiss();
    }
  }


  //按钮提交
  //0开启了 1 关闭了 2 接口失败
  Future<int> setSwitch({required bool isOpen,required bool isSingleCoin,int? currencyId}) async{
    try{
      MSXLoading.show();

      var map={
        "scope": isSingleCoin == true ? "SINGLE" : "ALL",
        "enable":isOpen,
        "safetyWalletId":safetyWalletId.value,
        if(isSingleCoin == true) "currencyId":currencyId
      };

      var res = await MSXSafetyWalletSpotRepository().setCoinSwitch(params: map);
      if(res!=null){
        if(res.result!=null){

          if(res.result!){

            openAll.value = res.autoTransfer == 1 || res.autoTransfer == 2;
            if (res.autoTransfer == 0) {
              changeAutoInvestType(MSXAutoInvestType.active);
            } else if (res.autoTransfer == 1) {
              changeAutoInvestType(MSXAutoInvestType.openAll);
            } else if (res.autoTransfer == 2) {
              changeAutoInvestType(MSXAutoInvestType.partiallyOn);
            } else {
              changeAutoInvestType(MSXAutoInvestType.other);
            }
            if(!isSingleCoin){
              getListAutoDepositList(safetyWalletId: safetyWalletId.value,isLoading: true);
            }

            return 0;
          }else{
            return 1;
          }

        }else{
          return 2;
        }

      }else{
        return 2;
      }
    }catch(e){
      return 2;

    }finally{
      MSXLoading.dismiss();
    }
  }



  Future getSafetyStatus() async {
    try{
      MSXLoading.show();
      final result = await MSXSafetyWalletManger.instance.getSafetyWalletInfo();


      if (result == null) {
        changeAutoInvestType(MSXAutoInvestType.other);
      } else {
        walletAddress.value = result.address;
        openAll.value = result.autoTransfer == 1 || result.autoTransfer == 2;
        if (result.autoTransfer == 0) {
          changeAutoInvestType(MSXAutoInvestType.active);
        } else if (result.autoTransfer == 1) {
          changeAutoInvestType(MSXAutoInvestType.openAll);
        } else if (result.autoTransfer == 2) {
          changeAutoInvestType(MSXAutoInvestType.partiallyOn);
        } else {
          changeAutoInvestType(MSXAutoInvestType.other);
        }
      }

    }catch(e){

    } finally{
      MSXLoading.dismiss();
    }

  }


  Future<List<SafetyWeb3HomeListData>> getWeb3CoinList() async{

    try{
      if(walletAddress.value.isNotEmpty){
        var map = {
          "address" : walletAddress.value,
        };

        var web3Result = await MSXWeb3VaultWalletRepository().getVaultHomeData(map);

        if(web3Result!=null && web3Result.list!=null){
          return web3Result.list!;
        }

      }
      return [];
    }catch(e){
      return [];
    }



  }

}