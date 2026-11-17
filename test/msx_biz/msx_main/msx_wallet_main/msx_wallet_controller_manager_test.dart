// 控制器替身必须跳过真实 onInit/onClose：它们会发起网络请求并订阅全局事件，
// 单测只关心管理器对各控制器的调用，所以有意不调用 super。
// ignore_for_file: must_call_super

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_controller_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_overview_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_pre_ipo_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';

/// 各替身只记录被调用的动作，并跳过真实 onInit 里的网络请求和事件订阅。
final _calls = <String>[];

class _FakeOverview extends MSXWalletOverviewController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('overview.status');
  @override
  void getProfitLossStats() => _calls.add('overview.profitLoss');
}

class _FakeSpot extends MSXWalletSpotController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('spot.status');
}

class _FakeContract extends MSXWalletContractController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('contract.status');
  @override
  void stopPolling() => _calls.add('contract.stopPolling');
}

class _FakeStock extends MSXWalletStockController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('stock.status');
}

class _FakeFinancial extends MSXWalletFinancialController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('financial.status');
}

class _FakeChain extends MSXWalletChainController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('chain.status');
}

class _FakeNewFunding extends MSXWalletNewFundingController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('funding.status');
  @override
  Future<void> loadBalance() async => _calls.add('funding.load');
  @override
  void clearBalance() => _calls.add('funding.clear');
}

class _FakePreIpo extends MSXWalletPreIpoController {
  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('preIpo.status');
  @override
  Future<void> loadLists() async => _calls.add('preIpo.load');
  @override
  void clearLists() => _calls.add('preIpo.clear');
}

class _FakeRwa extends MSXWalletRwaController {
  _FakeRwa(MSXWalletRwaAccountType type) : super(type);

  String get _name =>
      type == MSXWalletRwaAccountType.spot ? 'rwaSpot' : 'rwaContract';

  @override
  void onInit() {}
  @override
  void onClose() {}
  @override
  void gettingStatus() => _calls.add('$_name.status');
  @override
  Future<void> loadBalance({bool force = false}) async =>
      _calls.add('$_name.load');
  @override
  void clearBalance() => _calls.add('$_name.clear');
  @override
  void stopContractPolling() => _calls.add('$_name.stopPolling');
}

/// 注册管理器会取到的全部控制器替身。
void _registerAll() {
  Get.put<MSXWalletOverviewController>(_FakeOverview());
  Get.put<MSXWalletSpotController>(_FakeSpot());
  Get.put<MSXWalletContractController>(_FakeContract());
  Get.put<MSXWalletStockController>(_FakeStock());
  Get.put<MSXWalletFinancialController>(_FakeFinancial());
  Get.put<MSXWalletChainController>(_FakeChain());
  Get.put<MSXWalletNewFundingController>(_FakeNewFunding());
  Get.put<MSXWalletPreIpoController>(_FakePreIpo());
  Get.put<MSXWalletRwaController>(
    _FakeRwa(MSXWalletRwaAccountType.spot),
    tag: MSXWalletRwaAccountType.spot.tag,
  );
  Get.put<MSXWalletRwaController>(
    _FakeRwa(MSXWalletRwaAccountType.contract),
    tag: MSXWalletRwaAccountType.contract.tag,
  );
}

void main() {
  setUp(() {
    Get.testMode = true;
    _calls.clear();
  });

  tearDown(Get.reset);

  /// 控制器构造时会读取全局 kGlobalRef，先挂载 ProviderScope 注入。
  void scenario(String name, void Function() body) {
    testWidgets(name, (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Consumer(builder: (ctx, ref, child) {
            kGlobalRef = ref;
            return const SizedBox();
          }),
        ),
      ));
      body();
    });
  }

  group('退出登录清理', () {
    scenario('所有控制器已注册时，停止合约轮询并清空资金、Pre-IPO、RWA 现货', () {
      _registerAll();
      Get.find<MSXWalletSpotController>().isWaitingLoad.value = false;
      Get.find<MSXWalletContractController>().isWaitingLoad.value = false;
      Get.find<MSXWalletStockController>().isWaitingLoad.value = false;
      Get.find<MSXWalletFinancialController>().isWaitingLoad.value = false;
      Get.find<MSXWalletChainController>().isWaitingLoad.value = false;

      MSXWalletControllerManager.exitLoginRefreshState();

      // 现货、合约、股票、理财、链上都回到等待加载，页面不再展示上一个用户的数据。
      expect(Get.find<MSXWalletSpotController>().isWaitingLoad.value, isTrue);
      expect(
          Get.find<MSXWalletContractController>().isWaitingLoad.value, isTrue);
      expect(Get.find<MSXWalletStockController>().isWaitingLoad.value, isTrue);
      expect(
          Get.find<MSXWalletFinancialController>().isWaitingLoad.value, isTrue);
      expect(Get.find<MSXWalletChainController>().isWaitingLoad.value, isTrue);
      // 私有余额轮询必须停止，不能在退出登录后继续请求。
      expect(_calls, contains('contract.stopPolling'));
      expect(_calls, contains('rwaContract.stopPolling'));
      expect(_calls, contains('funding.clear'));
      expect(_calls, contains('preIpo.clear'));
      expect(_calls, contains('rwaSpot.clear'));
      // 退出登录只清理，不能顺带发起任何加载。
      expect(_calls.where((c) => c.endsWith('.load')), isEmpty);
    });

    scenario('可选控制器（资金、Pre-IPO、RWA）未注册时不抛异常，已注册部分仍被清理', () {
      Get.put<MSXWalletOverviewController>(_FakeOverview());
      Get.put<MSXWalletSpotController>(_FakeSpot());
      Get.put<MSXWalletContractController>(_FakeContract());
      Get.put<MSXWalletStockController>(_FakeStock());
      Get.put<MSXWalletFinancialController>(_FakeFinancial());
      Get.put<MSXWalletChainController>(_FakeChain());

      expect(MSXWalletControllerManager.exitLoginRefreshState, returnsNormally);

      expect(Get.find<MSXWalletSpotController>().isWaitingLoad.value, isTrue);
      expect(_calls, contains('contract.stopPolling'));
      expect(_calls, isNot(contains('funding.clear')));
      expect(_calls, isNot(contains('preIpo.clear')));
    });

    scenario('只有 RWA 合约控制器已注册时，只停止其轮询，不误清 RWA 现货', () {
      _registerAll();
      Get.delete<MSXWalletRwaController>(tag: MSXWalletRwaAccountType.spot.tag);

      MSXWalletControllerManager.exitLoginRefreshState();

      expect(_calls, contains('rwaContract.stopPolling'));
      expect(_calls, isNot(contains('rwaSpot.clear')));
    });
  });

  group('切换 Tab 刷新', () {
    // 渠道配置为空时 Tab 顺序：总览、资金账户、RWA 现货、RWA 合约、币币、Pre-IPO。
    scenario('总览 Tab：同步眼睛并刷新盈亏', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(0);

      expect(_calls, ['overview.status', 'overview.profitLoss']);
    });

    scenario('资金账户 Tab：同步眼睛并重新拉余额', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(1);

      expect(_calls, ['funding.status', 'funding.load']);
    });

    scenario('RWA 现货 Tab：只刷新现货实例，不触碰合约实例', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(2);

      expect(_calls, ['rwaSpot.status', 'rwaSpot.load']);
    });

    scenario('RWA 合约 Tab：只刷新合约实例，不触碰现货实例', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(3);

      expect(_calls, ['rwaContract.status', 'rwaContract.load']);
    });

    scenario('币币现货 Tab：只同步眼睛，不发起加载', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(4);

      expect(_calls, ['spot.status']);
    });

    scenario('Pre-IPO Tab：同步眼睛并重新拉列表', () {
      _registerAll();

      MSXWalletControllerManager.refreshPageState(5);

      expect(_calls, ['preIpo.status', 'preIpo.load']);
    });

    scenario('索引越界或为负数时不做任何事，也不抛异常', () {
      _registerAll();

      expect(() => MSXWalletControllerManager.refreshPageState(99),
          returnsNormally);
      expect(() => MSXWalletControllerManager.refreshPageState(-1),
          returnsNormally);

      expect(_calls, isEmpty);
    });

    scenario('目标 Tab 的控制器未注册时不抛异常', () {
      expect(() => MSXWalletControllerManager.refreshPageState(1),
          returnsNormally);
      expect(_calls, isEmpty);
    });
  });
}
