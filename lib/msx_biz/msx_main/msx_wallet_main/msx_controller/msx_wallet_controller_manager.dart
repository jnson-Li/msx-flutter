import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_fund_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_overview_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';

class MSXWalletControllerManager {
  static lazyController() {
    Get.lazyPut(() => MSXWalletOverviewController());
    Get.lazyPut(() => MSXWalletSpotController());
    Get.lazyPut(() => MSXWalletContractController());
    Get.lazyPut(() => MSXWalletStockController());
    Get.lazyPut(() => MSXWalletFinancialController());
    Get.lazyPut(() => MSXWalletChainController());
    Get.lazyPut(() => MSXWalletFundController());
  }

  ///切换tab刷新隐藏资产状态同步
  static refreshPageState(int index) {
    try {
      switch (MSXWalletTabHelper.tabAt(index)) {
        case MSXWalletMainTab.overview:
          Get.find<MSXWalletOverviewController>().gettingStatus();
          Get.find<MSXWalletOverviewController>().getProfitLossStats();
          break;
        case MSXWalletMainTab.spot:
          Get.find<MSXWalletSpotController>().gettingStatus();
          break;
        case MSXWalletMainTab.contract:
          Get.find<MSXWalletContractController>().gettingStatus();
          break;
        case MSXWalletMainTab.stock:
          Get.find<MSXWalletStockController>().gettingStatus();
          break;
        case MSXWalletMainTab.financial:
          Get.find<MSXWalletFinancialController>().gettingStatus();
          break;
        case MSXWalletMainTab.onChain:
          Get.find<MSXWalletChainController>().gettingStatus();
          break;
        case MSXWalletMainTab.funds:
          Get.find<MSXWalletFundController>().gettingStatus();
          break;
        default:
          break;
      }
    } catch (_) {}
  }

  static exitLoginRefreshState() {
    try {
      Get.find<MSXWalletSpotController>().isWaitingLoad.value = true;
      Get.find<MSXWalletContractController>().isWaitingLoad.value = true;
      Get.find<MSXWalletStockController>().isWaitingLoad.value = true;
      Get.find<MSXWalletFinancialController>().isWaitingLoad.value = true;
      Get.find<MSXWalletChainController>().isWaitingLoad.value = true;
      Get.find<MSXWalletFundController>().isWaitingLoad.value = true;
    } catch (_) {}
  }
}
