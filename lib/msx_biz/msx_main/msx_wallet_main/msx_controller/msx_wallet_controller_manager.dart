import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_fund_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_pre_ipo_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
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
    Get.lazyPut(() => MSXWalletNewFundingController());
    Get.lazyPut(() => MSXWalletPreIpoController());
    Get.lazyPut(
      () => MSXWalletRwaController(MSXWalletRwaAccountType.spot),
      tag: MSXWalletRwaAccountType.spot.tag,
    );
    Get.lazyPut(
      () => MSXWalletRwaController(MSXWalletRwaAccountType.contract),
      tag: MSXWalletRwaAccountType.contract.tag,
    );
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
        case MSXWalletMainTab.rwaSpot:
          final rwaSpot = Get.find<MSXWalletRwaController>(
              tag: MSXWalletRwaAccountType.spot.tag);
          rwaSpot.gettingStatus();
          rwaSpot.loadBalance();
          break;
        case MSXWalletMainTab.rwaContract:
          final rwaContract = Get.find<MSXWalletRwaController>(
              tag: MSXWalletRwaAccountType.contract.tag);
          rwaContract.gettingStatus();
          rwaContract.loadBalance();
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
        case MSXWalletMainTab.newFunding:
          Get.find<MSXWalletNewFundingController>().gettingStatus();
          Get.find<MSXWalletNewFundingController>().loadBalance();
          break;
        case MSXWalletMainTab.preIpo:
          // 切到 Pre-IPO 时同步眼睛，并重新拉三个列表。
          Get.find<MSXWalletPreIpoController>().gettingStatus();
          Get.find<MSXWalletPreIpoController>().loadLists();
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
      if (Get.isRegistered<MSXWalletNewFundingController>()) {
        Get.find<MSXWalletNewFundingController>().clearBalance();
      }
      if (Get.isRegistered<MSXWalletPreIpoController>()) {
        Get.find<MSXWalletPreIpoController>().clearLists();
      }
      if (Get.isRegistered<MSXWalletRwaController>(
          tag: MSXWalletRwaAccountType.spot.tag)) {
        Get.find<MSXWalletRwaController>(tag: MSXWalletRwaAccountType.spot.tag)
            .clearBalance();
      }
    } catch (_) {}
  }
}
