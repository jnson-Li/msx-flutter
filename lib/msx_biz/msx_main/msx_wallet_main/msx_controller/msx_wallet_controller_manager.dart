import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';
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
    } catch (e) {
      // 目标 Tab 的控制器尚未注册或刷新失败时不影响页面切换，仅记录上下文便于排查。
      debugPrint('MSXWalletControllerManager refreshPageState($index) failed: ${e.runtimeType}');
    }
  }

  /// 退出登录：逐个清理各账户控制器的私有数据并停止私有轮询。
  ///
  /// 每个清理步骤独立执行，某个控制器清理失败只记录日志，不能中断后续控制器的清理，
  /// 否则会留下上一个账号的资产数据或继续请求私有余额接口。
  static exitLoginRefreshState() {
    _runStep('spot.waitLoad',
        () => Get.find<MSXWalletSpotController>().isWaitingLoad.value = true);
    _runStep('contract.waitLoad', () {
      Get.find<MSXWalletContractController>().isWaitingLoad.value = true;
    });
    // 退出登录后不能继续请求私有余额接口。
    _runStep('contract.stopPolling',
        () => Get.find<MSXWalletContractController>().stopPolling());
    _runStep('rwaContract.stopPolling', () {
      if (Get.isRegistered<MSXWalletRwaController>(
          tag: MSXWalletRwaAccountType.contract.tag)) {
        Get.find<MSXWalletRwaController>(tag: MSXWalletRwaAccountType.contract.tag)
            .stopContractPolling();
      }
    });
    _runStep('stock.waitLoad',
        () => Get.find<MSXWalletStockController>().isWaitingLoad.value = true);
    _runStep('financial.waitLoad', () {
      Get.find<MSXWalletFinancialController>().isWaitingLoad.value = true;
    });
    // 链上账户除加载态外还要清空资产和持仓列表，避免重新登录后短暂展示旧账号数据。
    _runStep('chain.clear',
        () => Get.find<MSXWalletChainController>().clearData());
    _runStep('funding.clear', () {
      if (Get.isRegistered<MSXWalletNewFundingController>()) {
        Get.find<MSXWalletNewFundingController>().clearBalance();
      }
    });
    _runStep('preIpo.clear', () {
      if (Get.isRegistered<MSXWalletPreIpoController>()) {
        Get.find<MSXWalletPreIpoController>().clearLists();
      }
    });
    _runStep('rwaSpot.clear', () {
      if (Get.isRegistered<MSXWalletRwaController>(
          tag: MSXWalletRwaAccountType.spot.tag)) {
        Get.find<MSXWalletRwaController>(tag: MSXWalletRwaAccountType.spot.tag)
            .clearBalance();
      }
    });
  }

  /// 执行单个清理步骤并隔离异常。
  ///
  /// 只输出步骤名和异常类型，不输出异常详情，避免把账户数据带进日志。
  static void _runStep(String step, void Function() action) {
    try {
      action();
    } catch (e) {
      debugPrint('MSXWalletControllerManager exit-login step "$step" failed: ${e.runtimeType}');
    }
  }
}
