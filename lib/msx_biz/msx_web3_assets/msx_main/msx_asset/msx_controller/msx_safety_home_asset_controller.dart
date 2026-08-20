import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_auto_invest_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_web3_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_web3_home_assets_model.dart';


enum MSXAccountType{
  notOpen,
  disable,
  guarding,
  other,
}

class MSXSafetyHomeAssetController extends MSXBaseController{

  final RxString walletAddress = "--".obs;

  final RxBool visView = true.obs;

  final accountType = MSXAccountType.other.obs;


  final RxString currentAccountAssets = "--".obs;

  final Rx<MSXLoadState> loadState = MSXLoadState.empty.obs;

  final RxList<WalletEntity> walletsList = <WalletEntity>[].obs;


  final RxList<MSXSafetyCoinListData> assetsList = <MSXSafetyCoinListData>[].obs;//现货的
  final RxList<MSXSafetyCoinListData> vaultHomeAssetList = <MSXSafetyCoinListData>[].obs;//展示的ui

  final Rx<SafetyWalletInfo?> walletSafetyInfo = Rx(null);
  final RxBool enableVault = false.obs;

  final RxBool openSwitch = false.obs;

  final Rx<MSXSafetyHomeData?> safeHomeData = Rx(null);

  final Rx<bool?> enableSafety = Rx<bool?>(null);
  final Rx<bool?> bindSafety = Rx<bool?>(null);

  var autoInvestType = MSXAutoInvestType.other.obs;

  void updateAutoDepositType(MSXAutoInvestType newType) {
    autoInvestType.value = newType;
  }

  void updateAccountType(MSXAccountType newType) {
    accountType.value = newType;
  }

  @override
  void onInit(){
    super.onInit();
    getAllData();

  }

  //获取所有
  Future getAllData() async{
    await getSafetyStatus();
    getCoinList();
  }

  ///获取钱包
  Future<WalletEntity?> getWalletList() async{
    walletsList.value = await MSXWeb3AccountService.ins.getWalletList();
    for(var item in walletsList){
      if(item.address == walletAddress.value){
        return item;
      }
    }
    return null;
  }

  //获取保险库信息
  Future getSafetyStatus() async {
    try{
      MSXLoading.show();
      final result = await MSXSafetyWalletManger.instance.getSafetyWalletInfo();

      walletSafetyInfo.value = result;

      if (walletSafetyInfo.value == null) {
        updateAccountType(MSXAccountType.notOpen);
        updateAutoDepositType(MSXAutoInvestType.other);
        enableSafety.value = null;
        bindSafety.value = null;
      } else {

        enableSafety.value = walletSafetyInfo.value!.openStatus == 1;
        bindSafety.value = walletSafetyInfo.value!.bindStatus == 1;

        walletAddress.value = walletSafetyInfo.value!.address;
        enableVault.value = walletSafetyInfo.value!.openStatus == 1;
        if (walletSafetyInfo.value!.openStatus == 0) {
          updateAccountType(MSXAccountType.notOpen);
        }else if(walletSafetyInfo.value!.openStatus == 1){
          updateAccountType(MSXAccountType.guarding);
        }else{
          updateAccountType(MSXAccountType.disable);
        }
      }

      if(walletSafetyInfo.value!.autoTransfer == 0){
        updateAutoDepositType(MSXAutoInvestType.active);
      }else if(walletSafetyInfo.value!.autoTransfer == 1){
        updateAutoDepositType(MSXAutoInvestType.openAll);
      }else if(walletSafetyInfo.value!.autoTransfer == 2){
        updateAutoDepositType(MSXAutoInvestType.partiallyOn);
      }else{
        updateAutoDepositType(MSXAutoInvestType.other);
      }

      // var spotResult = await MSXSafetyWalletSpotRepository().getSafetyWalletInfo();
      // if(spotResult == null){
      //   enableSafety.value = null;
      //   bindSafety.value = null;
      // }else{
      //   enableSafety.value = spotResult.openStatus == 1;
      //   bindSafety.value = spotResult.bindStatus == 1;
      // }

    }catch(e){
    }finally{
      MSXLoading.dismiss();
    }

  }


  //启用保险库
  Future<bool?> toStartSafety() async {
    try {

      if(Platform.isIOS){
        var networkResult = await _checkNetworkForIOS();
        if(!networkResult){
          return null;
        }
      }

      MSXLoading.show();
      var result = await MSXSafetyWalletSpotRepository().toStartSafety();
      if (result != null) {
        enableVault.value = result.openStatus == 1;
        if(enableVault.value){
          await getSafetyStatus();
        }
      }
      return enableVault.value;
    } catch (e) {
      return false;
    } finally {
      MSXLoading.dismiss();
    }
  }

  //获取现货可用列表
  Future getCoinList() async{
    try{
      MSXLoading.show();
      var spotResult = await MSXSafetyWalletSpotRepository().getSafetyWalletCurrency();
      safeHomeData.value = MSXSafetyHomeData();
      safeHomeData.value?.spotList = spotResult;

      if(spotResult != null){

        var map = {
          "address" : walletAddress.value,
        };

        var web3Result = await MSXWeb3VaultWalletRepository().getVaultHomeData(map);

        if(web3Result!=null){

          safeHomeData.value?.totalBalance = web3Result.total_usdt_amount ?? "";

          vaultHomeAssetList.clear();
          currentAccountAssets.value = web3Result.total_usdt_amount??"--";

          if(web3Result.list!=null && web3Result.list!.isNotEmpty){
            for(var item in web3Result.list!){
              var data = new MSXSafetyCoinListData(
                icon: item.icon,
                currency: item.symbol,
                isMain: item.contract_address.equalsIgnoreCase("0xeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee") ,
                contract: item.contract_address,
                amount: item.amount,
                usdtPrice: item.usdt_price,
                usdtAmount: item.usdt_amount,
                decimal: item.token_decimal,
                  withdrawChainId:item.chain_id,
              );
              vaultHomeAssetList.add(data);
            }

            safeHomeData.value?.web3List = web3Result.list;

            Map<String, SafetyWalletCurrency> spotMap = {};
            for (var a in spotResult) {
                spotMap[a.contract.toLowerCase()] = a;
            }
            //过滤
            vaultHomeAssetList.value = vaultHomeAssetList.where(
                    (b) => b.contract != null && spotMap.containsKey(b.contract!.toLowerCase())
            ).map((b) {
              SafetyWalletCurrency correspondingA = spotMap[b.contract!.toLowerCase()]!;
              b.currencyId = correspondingA.currencyId;
              b.displayEnabled = correspondingA.displayEnabled;
              b.depositWithdrawEnabled = correspondingA.depositWithdrawEnabled;
              b.depositMinAmount = correspondingA.depositMinAmount;
              b.withdrawMinAmount = correspondingA.withdrawMinAmount;
              b.withdrawPrecision = correspondingA.withdrawPrecision;
              b.depositStatus = correspondingA.depositStatus;
              b.withdrawStatus = correspondingA.withdrawStatus;
              b.relationDepositStatus = correspondingA.relationDepositStatus;
              b.relationWithdrawStatus = correspondingA.relationWithdrawStatus;
              b.id = correspondingA.id;
              b.chain = correspondingA.chain;
              b.chainId = correspondingA.chainId;
              return b;
            }).toList();

            safeHomeData.value?.list =  vaultHomeAssetList;
          }
        }
      }

    }catch(e){
    }finally{
      MSXLoading.dismiss();
    }
  }

  //开启自动转存功能
  Future<bool> openAutoDepositFunction({required String faResId})async{
    try{
      MSXLoading.show();
      var map = {
        "safetyWalletId":walletSafetyInfo.value?.id ?? 0,
        "faResultId": faResId,
      };
      var result = await MSXSafetyWalletSpotRepository().openAutoDepositState(params: map);
      return result;
    }catch(e){
      return false;
    }finally{
      MSXLoading.dismiss();
    }
  }



  Future<bool> _checkNetworkForIOS() async {

    try {

      var connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        return true;
      }

      //ios 貌似connectivityResult有延迟，而且没准，所以在lookup一个
      final result = await InternetAddress.lookup('example.com')
          .timeout(Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}