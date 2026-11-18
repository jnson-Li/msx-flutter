import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_list_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_total_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_model/msx_asset_position_list_model.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXWalletChainController extends MSXBaseGetxController {
  RxList<MSXAsset?> coinAmountList = <MSXAsset?>[].obs;

  RxList<MSXCurrencyConfig?> coinConfigList = <MSXCurrencyConfig?>[].obs;

  /// 等待加载数据
  RxBool isWaitingLoad = false.obs;

  RxString imagePath = MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes.obs;

  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  RxBool showAssetTab = true.obs;

  ///链上持仓列表
  RxList<XCMAssetPositionListModel> onChainPositionList =
      <XCMAssetPositionListModel>[].obs;

  /// 链上持仓资产列表
  RxList<MSXWalletOnchainListModel> onChainAssetList =
      <MSXWalletOnchainListModel>[].obs;

  final MSXWalletRepository _repository = MSXWalletRepository();

  Rx<MSXWalletBalanceModel> blanceModel = MSXWalletBalanceModel().obs;

  @override
  void onInit() {
    super.onInit();
    getTotalAsset();
    _getAssetList();
    _getPositionList();
    gettingStatus();
    refreshController.loadNoData();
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
        blanceModel.value.isShowAsset.value = true;
        changeAssetStatus(blanceModel.value.isShowAsset.value);
      } else {
        blanceModel.value.isShowAsset.value = value;
      }
      update();
    });
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    // 偏好未写入时按默认「显示资产」处理，避免强制解包空值抛出异常。
    blanceModel.value.isShowAsset.value =
        await MSXWalletPrefs.getAssetIsEyes() ?? true;
    refreshController.refreshCompleted();
  }

  //获取资产
  void _getAssetList() {
    _repository.getOnChainTotalList().then((value) {
      onChainAssetList.value = value ?? [];
      update();
    });
  }

  /// 刷新
  void onRefresh() {
    _getAssetList();
    _getPositionList();
    getTotalAsset();
    getCoinConvertRateList();
  }

  //获取资产
  void getTotalAsset() async {
    MSXWalletOnChainTotalModel? onChainTotalModel =
        await MSXWalletRepository().getOnChainTotalAmount();
    _setTotalAssets(
        onChainTotalModel?.valueInUsd ?? "0", onChainTotalModel?.valueInBtc);
  }

  //获取资产
  void _setTotalAssets(String? totalAssets, String? tototalAssetsBtc) async {
    if (totalAssets != null) {
      String? convertAmount = MSXWalletRepository().calculatePricingCurrency(
          "usdt", totalAssets.removeGroupingSeparator() ?? '0.00');

      if (blanceModel.value.coinCovert.value.toLowerCase() == 'btc') {
        blanceModel.value.totalAssetsAmount.value = tototalAssetsBtc
                ?.removeGroupingSeparator()
                ?.toTotalAssetDecimalString() ??
            "0.00";
      } else {
        blanceModel.value.totalAssetsAmount.value = totalAssets
                .removeGroupingSeparator()
                ?.toTotalAssetDecimalString() ??
            "0.00";
      }
      blanceModel.value.totalAssetsConvertAmount.value =
          convertAmount ?? "0.00";
    } else {
      blanceModel.value.totalAssetsAmount.value = getUSDTZeroAssetText();
    }
    isWaitingLoad.value = false;
    update();
  }

  /// 退出登录时清空上一个账号的链上资产和持仓。
  ///
  /// 页面只靠 [isWaitingLoad] 控制整体加载态，重新登录后总资产先返回就会放开加载态，
  /// 如果列表不清空，会在新数据返回前短暂展示上一个账号的数据。
  void clearData() {
    isWaitingLoad.value = true;
    onChainAssetList.clear();
    onChainPositionList.clear();
    blanceModel.value.totalAssetsAmount.value = getUSDTZeroAssetText();
    blanceModel.value.totalAssetsConvertAmount.value = "0.00";
    update();
  }

  //获取持仓
  void _getPositionList() {
    _repository.getOnChainAssetPositionList().then((value) {
      onChainPositionList.value = value ?? [];
      update();
    });
  }
}
