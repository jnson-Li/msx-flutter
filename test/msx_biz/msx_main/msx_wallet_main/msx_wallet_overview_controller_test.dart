import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_overview_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_api.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 总览额外四行的替身仓库：每个接口既可直接返回，也可用 Completer 控制返回时机。
class _FakeOverviewRepository extends MSXWalletRepository {
  int fundCalls = 0;
  int rwaSpotCalls = 0;
  int preIpoCalls = 0;
  int rwaAccountCalls = 0;

  /// 非空时按顺序消费，用来制造「旧请求晚于新请求返回」。
  final fundCompleters = <Completer<MSXFundAccountBalances?>>[];

  Object? fundError;
  MSXFundAccountBalances? fund = _fund('10', '0.0001');

  Object? rwaSpotError;
  MSXWalletSpotViewModel? rwaSpot = _rwaSpot('20', '0.0002');

  Object? preIpoError;
  MSXPreIpoValuation? preIpo = _preIpo('30', '0.0003');

  Object? rwaAccountError;
  MSXRwaContractAccountInfo? rwaAccount =
      const MSXRwaContractAccountInfo(open: true);

  @override
  Future<MSXFundAccountBalances?> getFundAccountBalances() {
    fundCalls++;
    if (fundCompleters.isNotEmpty) {
      final completer = Completer<MSXFundAccountBalances?>();
      fundCompleters.add(completer);
      return completer.future;
    }
    if (fundError != null) {
      return Future.error(fundError!);
    }
    return Future.value(fund);
  }

  @override
  Future<MSXWalletSpotViewModel?> getRwaSpotBalances() {
    rwaSpotCalls++;
    if (rwaSpotError != null) {
      return Future.error(rwaSpotError!);
    }
    return Future.value(rwaSpot);
  }

  @override
  Future<MSXPreIpoValuation?> getPreIpoValuation() {
    preIpoCalls++;
    if (preIpoError != null) {
      return Future.error(preIpoError!);
    }
    return Future.value(preIpo);
  }

  @override
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() {
    rwaAccountCalls++;
    if (rwaAccountError != null) {
      return Future.error(rwaAccountError!);
    }
    return Future.value(rwaAccount);
  }
}

MSXFundAccountBalances _fund(String usdt, String? btc) {
  return MSXFundAccountBalances(
    totalUsdtAmount: usdt,
    totalBtcAmount: btc,
    assets: const [],
  );
}

MSXWalletSpotViewModel _rwaSpot(String usdt, String btc) {
  return MSXWalletSpotViewModel(
    totalUsdtAmount: usdt,
    totalBtcAmount: btc,
    assets: <MSXAsset>[],
  );
}

MSXPreIpoValuation _preIpo(String usdt, String btc) {
  return MSXPreIpoValuation(
    totalValuation: usdt,
    totalUsdtAmount: usdt,
    totalBtcAmount: btc,
    unpricedAssetCount: 0,
  );
}

/// 让未 await 的 Future 微任务和事件总线投递跑完。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeOverviewRepository repository;
  late MSXWalletOverviewController controller;

  void login() {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
  }

  void logout() {
    MSXUserInfoCase().setUserInfoCase = null;
  }

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  /// 控制器构造时会读取全局 kGlobalRef，先挂载 ProviderScope 注入；
  /// 未登录状态下 onInit 只清理数据，不发盈亏请求，之后再切换为已登录。
  void scenario(String name, Future<void> Function() body) {
    testWidgets(name, (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Consumer(builder: (ctx, ref, child) {
            kGlobalRef = ref;
            return const SizedBox();
          }),
        ),
      ));
      await tester.runAsync(() async {
        logout();
        repository = _FakeOverviewRepository();
        controller = MSXWalletOverviewController();
        controller.repository.value = repository;
        controller.onInit();
        login();
        try {
          await body();
        } finally {
          controller.onClose();
        }
      });
    });
  }

  group('总览额外账户行', () {
    scenario('四行都成功时分别写入折 U、折 BTC 并标记成功', () async {
      controller.debugLoadExtraBalances();
      await _flush();

      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.success);
      expect(controller.fundUsdtAmount.value, '10');
      expect(controller.fundBtcAmount.value, '0.0001');
      expect(controller.rwaSpotBalanceKind.value,
          MSXNewFundingBalanceKind.success);
      expect(controller.rwaSpotUsdtAmount.value, '20');
      expect(controller.rwaSpotBtcAmount.value, '0.0002');
      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.success);
      expect(controller.preIpoUsdtAmount.value, '30');
      expect(controller.preIpoBtcAmount.value, '0.0003');
      expect(controller.rwaContractOpened.value, isTrue);
    });

    scenario('金额原样保留十进制字符串，不经过浮点转换', () async {
      repository.fund = _fund('1234567890123456.123456789', '0.00000001');

      controller.debugLoadExtraBalances();
      await _flush();

      expect(controller.fundUsdtAmount.value, '1234567890123456.123456789');
      expect(controller.fundBtcAmount.value, '0.00000001');
    });

    scenario('某一行请求抛错只让该行失败，其余行不受影响', () async {
      repository.fundError = StateError('fund');

      controller.debugLoadExtraBalances();
      await _flush();

      expect(controller.fundBalanceKind.value, MSXNewFundingBalanceKind.failed);
      expect(controller.fundUsdtAmount.value, isNull);
      expect(controller.fundBtcAmount.value, isNull);
      expect(controller.rwaSpotBalanceKind.value,
          MSXNewFundingBalanceKind.success);
      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.success);
    });

    scenario('接口返回空结果按失败处理，不当成 0 资产', () async {
      repository.rwaSpot = null;
      repository.preIpo = null;

      controller.debugLoadExtraBalances();
      await _flush();

      expect(
          controller.rwaSpotBalanceKind.value, MSXNewFundingBalanceKind.failed);
      expect(controller.rwaSpotUsdtAmount.value, isNull);
      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.failed);
      expect(controller.preIpoUsdtAmount.value, isNull);
      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.success);
    });

    scenario('失败后重新请求成功，会恢复金额并清掉失败状态', () async {
      repository.preIpoError = StateError('pre-ipo');
      controller.debugLoadExtraBalances();
      await _flush();
      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.failed);

      repository.preIpoError = null;
      controller.debugLoadExtraBalances();
      await _flush();

      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.success);
      expect(controller.preIpoUsdtAmount.value, '30');
    });
  });

  group('RWA 合约开通状态', () {
    scenario('open=false 记为未开通', () async {
      repository.rwaAccount = const MSXRwaContractAccountInfo(open: false);

      controller.debugLoadExtraBalances();
      await _flush();

      expect(controller.rwaContractOpened.value, isFalse);
    });

    scenario('查询失败记为未知 null，不当成未开通', () async {
      repository.rwaAccountError = StateError('account');

      controller.debugLoadExtraBalances();
      await _flush();

      expect(controller.rwaContractOpened.value, isNull);
    });

    scenario('接口返回空账户信息按未开通处理', () async {
      repository.rwaAccount = null;

      controller.debugLoadExtraBalances();
      await _flush();

      expect(controller.rwaContractOpened.value, isFalse);
    });
  });

  group('并发与登录态', () {
    scenario('旧请求晚于新请求返回时，不覆盖新请求结果', () async {
      // 预置一个占位 completer，让后续请求进入手动控制分支。
      repository.fundCompleters.add(Completer<MSXFundAccountBalances?>());

      controller.debugLoadExtraBalances();
      controller.debugLoadExtraBalances();
      await _flush();
      // [0] 是占位，[1] 为第一次请求，[2] 为第二次请求。
      expect(repository.fundCalls, 2);

      repository.fundCompleters[2].complete(_fund('200', '0.002'));
      await _flush();
      expect(controller.fundUsdtAmount.value, '200');

      repository.fundCompleters[1].complete(_fund('100', '0.001'));
      await _flush();

      expect(controller.fundUsdtAmount.value, '200');
      expect(controller.fundBtcAmount.value, '0.002');
      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.success);
    });

    scenario('未登录时不发任何请求，四行保持清空状态', () async {
      logout();

      controller.debugLoadExtraBalances();
      await _flush();

      expect(repository.fundCalls, 0);
      expect(repository.rwaSpotCalls, 0);
      expect(repository.preIpoCalls, 0);
      expect(repository.rwaAccountCalls, 0);
      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.cleared);
      expect(controller.rwaSpotBalanceKind.value,
          MSXNewFundingBalanceKind.cleared);
      expect(
          controller.preIpoBalanceKind.value, MSXNewFundingBalanceKind.cleared);
      expect(controller.rwaContractOpened.value, isNull);
    });

    scenario('请求返回前用户已退出登录，结果被丢弃并清空', () async {
      repository.fundCompleters.add(Completer<MSXFundAccountBalances?>());
      controller.debugLoadExtraBalances();
      await _flush();

      logout();
      repository.fundCompleters[1].complete(_fund('100', '0.001'));
      await _flush();

      expect(controller.fundUsdtAmount.value, isNull);
      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.cleared);
      expect(controller.rwaSpotUsdtAmount.value, isNull);
      expect(controller.rwaSpotBalanceKind.value,
          MSXNewFundingBalanceKind.cleared);
    });

    scenario('收到退出登录事件后清空总览、各账户金额和额外四行', () async {
      controller.debugLoadExtraBalances();
      await _flush();
      controller.spotAmount.value = '5.00';
      controller.uFutureAmount.value = '6.00';
      controller.noAsset.value = true;
      controller.isWaitingLoad.value = false;
      expect(controller.fundUsdtAmount.value, '10');

      logout();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();

      expect(controller.spotAmount.value, '0.00');
      expect(controller.uFutureAmount.value, '0.00');
      expect(controller.noAsset.value, isFalse);
      expect(controller.isWaitingLoad.value, isTrue);
      expect(controller.fundUsdtAmount.value, isNull);
      expect(
          controller.fundBalanceKind.value, MSXNewFundingBalanceKind.cleared);
      expect(controller.preIpoUsdtAmount.value, isNull);
      expect(controller.rwaContractOpened.value, isNull);
      expect(controller.rwaContractBalanceKind.value,
          MSXNewFundingBalanceKind.cleared);
    });

    scenario('onClose 后不再响应登录状态事件，避免重复监听和泄漏', () async {
      controller.spotAmount.value = '5.00';

      controller.onClose();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();

      expect(controller.spotAmount.value, '5.00');
    });
  });

  group('总览盈亏图周期', () {
    scenario('刷新盈亏成功后保留用户当前选择的 7 日周期', () async {
      controller.balanceChartInitType.value = MSXBalanceChartDataType.sevenDay;
      controller.debugAnalysisFetcher = (_) async => MSXProfitLossAnalysisModel(
            totalBalanceUsdt: '100',
            todayPnl: '1',
            todayPnlRate: '0.01',
            trendList: [
              MSXTrendList(period: 1, valuationUsdt: '100'),
            ],
          );

      controller.getProfitLossStats();
      await _flush();

      expect(controller.balanceChartInitType.value,
          MSXBalanceChartDataType.sevenDay);
      expect(controller.initTrendItems, isNotNull);
      expect(controller.initTrendItems!.length, 1);
      expect(controller.isWaitingLoad.value, isFalse);
    });
  });
}
