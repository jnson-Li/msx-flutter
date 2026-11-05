import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';

class MSXWalletFundController extends GetxController {
  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;

  ///资产
  Rx<MSXFundAssets?> mFunds=Rx<MSXFundAssets?>(null);

  /// 0 未申请 1 申请中 2 申请被拒绝 3卡片申请成功
  RxInt applyState = 0.obs;
  ///头布局对应的实体类
  Rx<MSXWalletBalanceModel> balanceModel =MSXWalletBalanceModel().obs;
  ///jucard详情
  Rx<MSXCardDetail?> mMSXCardDetail=Rx<MSXCardDetail?>(null);
  RxList<MSXCurrencyConfig?> coinConfigList =RxList<MSXCurrencyConfig>([]);
  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    _getAllCoinData();
  }



  ///资金账户
  void requestFounds() {
    MSXPayRepository().requestAccountBalance().then((value) {
      refreshController.refreshCompleted();
      isWaitingLoad.value = false;
      mFunds.value = value;
      if(value!=null&&value.totalUsdtAmount!=null)
      balanceModel.value.totalAssetsAmount.value=value.totalUsdtAmount??'0.0';
      _setTotalAssets(value?.totalUsdtAmount??'0.0',value?.totalBtcAmount??'0.0');
      for (var element in mFunds.value?.assets ?? []) {
        doAsyncOperation(element);
      }
      update();
    }).onError((error, stackTree) {
      isWaitingLoad.value = false;
      refreshController.refreshCompleted();
      update();
    });
  }
  //获取折合汇率列表
  void getCoinConvertRateList() async {
    balanceModel.value.isShowAsset.value =
    (await MSXWalletPrefs.getAssetIsEyes())!;
  }

  //获取资产
  void _setTotalAssets(String? totalAssets, String? tototalAssetsBtc) async {
    if (totalAssets != null) {
      String? convertAmount = MSXWalletRepository().calculatePricingCurrency(
          "usdt", totalAssets.removeGroupingSeparator() ?? '0.00');

      if (balanceModel.value.coinCovert.value.toLowerCase() == 'btc') {
        balanceModel.value.totalAssetsAmount.value = tototalAssetsBtc
            ?.removeGroupingSeparator()
            ?.toTotalAssetDecimalString() ??
            "0.00";
      } else {
        balanceModel.value.totalAssetsAmount.value = totalAssets
            .removeGroupingSeparator()
            ?.toTotalAssetDecimalString() ??
            "0.00";
      }
      balanceModel.value.totalAssetsConvertAmount.value =
          convertAmount ?? "0.00";
    } else {
      balanceModel.value.totalAssetsAmount.value = getUSDTZeroAssetText();
    }
    isWaitingLoad.value = false;
    update();
  }


  void doAsyncOperation(MSXAssets? element) {
    MSXCurrencyConfig? coin = coinConfigList.firstWhereOrNull(
      (item) =>
          item?.currency?.toLowerCase() == element?.currency?.toLowerCase(),
    );
    if (coin != null) {
      element?.coinfullName = coin.fullName;
      element?.coinLogo = coin.logo;
    }
  }

  //全部配置币种
  void _getAllCoinData() {
    var currencyList = MSXCurrencyConfigRepository().getAllCurrencyConfig();
    if (currencyList != null && currencyList.isNotEmpty) {
      coinConfigList.value = currencyList;
    }
    requestFounds();
  }

  ///jucard信息
  void requestMSXCards() async {
    var state = await MSXCardRepository()
        .requestIsApplyMSXCard(MSXUserInfoManager().userId ?? '');
    applyState.value = state;

    ///state 3 卡片申请成功
    if (applyState.value == MSX_CARD_CARD_APPLY_SUCCESS) {
      MSXCardDetail? cardDetail = await MSXCardRepository()
          .requestMSXCardDetail(MSXUserInfoManager().userId ?? '');
      mMSXCardDetail.value = cardDetail;
      update();
    } else {
      mMSXCardDetail.value = null;
      update();
    }
  }


  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        balanceModel.value.isShowAsset.value = true;
        changeAssetStatus(balanceModel.value.isShowAsset.value);
      } else {
        balanceModel.value.isShowAsset.value = value;
      }
      update();
    });
  }


  void onRefresh() {
    requestFounds();
    requestMSXCards();
    getCoinConvertRateList();
  }
}
