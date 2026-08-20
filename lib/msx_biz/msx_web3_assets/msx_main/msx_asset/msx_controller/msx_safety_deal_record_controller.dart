import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_home_asset_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_web3_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_deposit_record_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_withdraw_list_model.dart';

class MSXSafetyDealRecordController extends MSXBaseController {
  final RxList<String> tabList = <String>[].obs;

  final RxList<SafetyDepositRecordList> listDeposit =
      <SafetyDepositRecordList>[].obs;

  final RxList<SafetyWithdrawListItemModel> listWithdrawal =
      <SafetyWithdrawListItemModel>[].obs;

  final RxInt mySubTabIndex = 0.obs;



  var depositLoadState = MSXLoadState2.success.obs;
  var isDepositLoading = false.obs;//锁

  var withdrawLoadState = MSXLoadState2.success.obs;
  var isWithLoading = false.obs;

  var depositHasMore = true.obs;
  var withdrawHasMore = true.obs;
  var depositPage = 1;
  var withdrawPage = 1;

  final RxBool visView = true.obs;

  final RxString currentAccountAssets = "--".obs;

  final RxString currentAmount = "--".obs;

  final RxString walletAddress = "--".obs;

  final pageSize = 20;

  Future getDepositData({
    bool isLoading = false,
    bool isRefresh = false,
    bool isLoadMore = false,
  }) async {
    if (isDepositLoading.value) return;

    try {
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
        "address":Get.find<MSXSafetyHomeAssetController>().walletAddress.value
      };
      var res = await MSXSafetyWalletSpotRepository().getDepositRecordData(map);

      if(res!=null && res.items!=null){

        if (isRefresh) {
          listDeposit.value = res.items!;

        } else if (isLoadMore) {
          listDeposit.addAll(res.items!);

        } else {
          listDeposit.value = res.items!;
        }

        // 判断是否还有更多数据
        depositHasMore.value = listDeposit.length < (res.totalCount??0);
        depositLoadState.value = MSXLoadState2.success;
      }else{
        depositLoadState.value = MSXLoadState2.error;
      }

    } catch (e) {
      depositLoadState.value = MSXLoadState2.error;
    }finally{
      isDepositLoading.value = false;
      if(isLoading){
        MSXLoading.dismiss();
      }
    }
  }

  Future getWithdrawalData({
    bool isLoading = false,
    bool isRefresh = false,
    bool isLoadMore = false,
  }) async {
    if (isWithLoading.value) return;
    try {
      isWithLoading.value = true;
      if (isLoading){
        MSXLoading.show();
        withdrawLoadState.value = MSXLoadState2.loading;
      }

      if (isRefresh) {
        withdrawPage = 1;
        withdrawHasMore.value = true;
      } else if (isLoadMore) {
        if (!withdrawHasMore.value) {
          return;
        }
        withdrawPage++;
      }

      var params = {
        "from_address":Get.find<MSXSafetyHomeAssetController>().walletAddress.value,
        "page":withdrawPage,
        "page_size":pageSize
      };
      var result = await MSXWeb3VaultWalletRepository().getVaultWithdrawListData(params);

      if(result!=null){
        if(result.list!=null && result.list!.isNotEmpty){
          if (isRefresh) {
            listWithdrawal.value = result.list!;
          } else if (isLoadMore) {

            listWithdrawal.addAll(result.list!);
          } else {

            listWithdrawal.value = result.list!;
          }

          // 判断是否还有更多数据
          withdrawHasMore.value = listWithdrawal.length < (result.total??0);
          withdrawLoadState.value = MSXLoadState2.success;
        }else{
          withdrawLoadState.value = MSXLoadState2.empty;
        }
      }else{
        withdrawLoadState.value = MSXLoadState2.error;
      }

    } catch (e) {
      withdrawLoadState.value = MSXLoadState2.error;
    }finally{
      isWithLoading.value = false;
      if(isLoading){
        MSXLoading.dismiss();
      }
    }
  }
}
