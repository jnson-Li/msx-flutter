import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_pre_ipo_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_api.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// RWA 现货、合约：用 Completer 控制返回时机，不发真实请求。
class _FakeRwaRepository extends MSXWalletRepository {
  final spotCalls = <Completer<MSXWalletSpotViewModel?>>[];
  final currencyCalls = <Completer<List<MSXCurrencyConfig>>>[];
  MSXRwaContractAccountInfo? accountInfo =
      const MSXRwaContractAccountInfo(open: true);
  List<MSXRwaContractBalance>? contractBalances = const [];

  @override
  Future<MSXWalletSpotViewModel?> getRwaSpotBalances() {
    final completer = Completer<MSXWalletSpotViewModel?>();
    spotCalls.add(completer);
    return completer.future;
  }

  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() {
    final completer = Completer<List<MSXCurrencyConfig>>();
    currencyCalls.add(completer);
    return completer.future;
  }

  @override
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() async {
    return accountInfo;
  }

  @override
  Future<List<MSXRwaContractBalance>?> getRwaContractBalances() async {
    return contractBalances;
  }
}

/// 资金账户：每次请求按当前设置返回成功、空结果或抛错。
class _FakeFundingRepository extends MSXWalletRepository {
  int calls = 0;
  Object? error;
  MSXFundAccountBalances? balances;

  @override
  Future<MSXFundAccountBalances?> getFundAccountBalances() async {
    calls++;
    if (error != null) {
      throw error!;
    }
    return balances;
  }
}

/// Pre-IPO：持仓按页切片返回，便于验证下拉后回到第一页。
class _FakePreIpoRepository extends MSXWalletRepository {
  int holdingTotal = 15;
  bool failHoldings = false;
  bool failSubscriptions = false;
  final holdingPages = <int>[];

  @override
  Future<MSXPreIpoValuation?> getPreIpoValuation() async {
    return const MSXPreIpoValuation(
      totalValuation: '100',
      totalUsdtAmount: '100',
      totalBtcAmount: '0.001',
      unpricedAssetCount: 0,
    );
  }

  @override
  Future<MSXPreIpoAssetPage?> getPreIpoAssets({int pageIndex = 1}) async {
    holdingPages.add(pageIndex);
    if (failHoldings) {
      throw StateError('holdings');
    }
    const size = MSXPreIpoQuery.pageSize;
    final start = (pageIndex - 1) * size;
    final end = min(start + size, holdingTotal);
    return MSXPreIpoAssetPage(
      [for (var i = start; i < end; i++) _holding('S$i')],
      count: holdingTotal,
    );
  }

  @override
  Future<MSXPreIpoSubscriptionPage?> getPreIpoSubscriptions({
    int pageIndex = 1,
  }) async {
    return failSubscriptions ? null : const MSXPreIpoSubscriptionPage([]);
  }

  @override
  Future<MSXPreIpoRedemptionPage?> getPreIpoRedemptions({
    int pageIndex = 1,
  }) async {
    return const MSXPreIpoRedemptionPage([]);
  }
}

MSXPreIpoHolding _holding(String symbol) {
  return MSXPreIpoHolding(
    symbol: symbol,
    status: MSXPreIpoAssetStatus.locked,
    latestPrice: '15',
    quantity: '100',
    valuation: '1500',
    floatingPnl: '1400',
    floatingPnlRate: '1400',
    balance: '100',
    costPrice: '1',
  );
}

MSXWalletSpotViewModel _spotBalances() {
  return MSXWalletSpotViewModel(
    totalUsdtAmount: '1',
    totalBtcAmount: '0.00001',
    assets: <MSXAsset>[],
  );
}

MSXFundAccountBalances _fundBalances(String usdt) {
  return MSXFundAccountBalances(
    totalUsdtAmount: usdt,
    totalBtcAmount: null,
    assets: [
      MSXFundAccountAsset(
        currency: 'usdt',
        currencyId: 1,
        totalAmount: usdt,
        walletBalance: usdt,
        frozen: '0',
      ),
    ],
  );
}

/// 让未 await 的分页请求跑完。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  group('RWA 现货下拉刷新', () {
    late _FakeRwaRepository repository;
    late MSXWalletRwaController controller;

    setUp(() {
      repository = _FakeRwaRepository();
      controller = MSXWalletRwaController(
        MSXWalletRwaAccountType.spot,
        repository: repository,
      );
    });

    test('切页加载进行中时下拉，复用同一次请求并等它结束才收起', () async {
      final pageLoad = controller.loadBalance();
      var refreshed = false;
      final refresh = controller.refreshBalance().then((ok) {
        refreshed = true;
        return ok;
      });
      await _flush();
      expect(repository.spotCalls, hasLength(1));
      expect(refreshed, isFalse);

      repository.spotCalls.single.complete(_spotBalances());
      repository.currencyCalls.single.complete(const []);
      await pageLoad;
      expect(await refresh, isTrue);
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.success);
    });

    test('余额请求失败时返回失败，刷新头显示失败', () async {
      final refresh = controller.refreshBalance();
      repository.spotCalls.single.completeError(StateError('balance'));
      repository.currencyCalls.single.complete(const []);
      expect(await refresh, isFalse);
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.failed);
    });

    test('下拉中途退出登录，刷新仍会结束且按清空处理', () async {
      final refresh = controller.refreshBalance();
      MSXUserInfoCase().setUserInfoCase = null;
      controller.clearBalance();

      repository.spotCalls.single.complete(_spotBalances());
      repository.currencyCalls.single.complete(const []);
      expect(await refresh, isTrue);
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.cleared);
      expect(controller.totalUsdtAmount.value, isNull);
    });
  });

  group('RWA 合约下拉刷新', () {
    late _FakeRwaRepository repository;
    late MSXWalletRwaController controller;

    setUp(() {
      repository = _FakeRwaRepository();
      controller = MSXWalletRwaController(
        MSXWalletRwaAccountType.contract,
        repository: repository,
      );
    });

    test('已开通且余额返回时成功', () async {
      expect(await controller.refreshBalance(), isTrue);
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
    });

    test('余额列表查询失败时返回失败', () async {
      repository.contractBalances = null;
      expect(await controller.refreshBalance(), isFalse);
      expect(controller.contractKind.value, MSXRwaContractViewKind.failed);
    });

    test('未开通不算失败', () async {
      repository.accountInfo = null;
      expect(await controller.refreshBalance(), isTrue);
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);
    });
  });

  group('资金账户下拉刷新', () {
    late _FakeFundingRepository repository;
    late MSXWalletNewFundingController controller;

    setUp(() {
      repository = _FakeFundingRepository();
      controller = MSXWalletNewFundingController(repository: repository);
    });

    test('成功后用新余额覆盖旧余额', () async {
      repository.balances = _fundBalances('10');
      await controller.loadBalance();
      repository.balances = _fundBalances('25');

      expect(await controller.refreshBalance(), isTrue);
      expect(controller.totalUsdtAmount.value, '25');
      expect(controller.usdtQuantity.value, '25');
    });

    test('请求失败时返回失败，金额显示为未知', () async {
      repository.error = StateError('funding');
      expect(await controller.refreshBalance(), isFalse);
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.failed);
      expect(controller.totalUsdtAmount.value, isNull);
    });

    test('未登录时不发请求，按清空处理', () async {
      MSXUserInfoCase().setUserInfoCase = null;
      expect(await controller.refreshBalance(), isTrue);
      expect(repository.calls, 0);
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.cleared);
    });
  });

  group('Pre-IPO 子列表下拉刷新', () {
    late _FakePreIpoRepository repository;
    late MSXWalletPreIpoController controller;

    setUp(() {
      repository = _FakePreIpoRepository();
      controller = MSXWalletPreIpoController(repository: repository);
    });

    test('已加载到第二页时下拉，回到第一页并同时刷新估值', () async {
      await controller.loadLists();
      controller.loadMore(MSXPreIpoListTab.holding);
      await _flush();
      expect(controller.holdings, hasLength(15));

      expect(await controller.refreshTab(MSXPreIpoListTab.holding), isTrue);
      expect(repository.holdingPages.last, 1);
      expect(controller.holdings, hasLength(10));
      expect(controller.holdingHasMore.value, isTrue);
      expect(controller.totalUsdtAmount.value, '100');
      expect(controller.balanceKind.value, MSXNewFundingBalanceKind.success);
    });

    test('按当前子列表的结果返回成功或失败', () async {
      repository.failHoldings = true;
      expect(await controller.refreshTab(MSXPreIpoListTab.holding), isFalse);
      expect(controller.holdingFailed.value, isTrue);
      expect(await controller.refreshTab(MSXPreIpoListTab.subscribe), isTrue);

      repository.failHoldings = false;
      repository.failSubscriptions = true;
      expect(await controller.refreshTab(MSXPreIpoListTab.holding), isTrue);
      expect(controller.holdingFailed.value, isFalse);
      expect(await controller.refreshTab(MSXPreIpoListTab.subscribe), isFalse);
    });

    test('未登录时清空列表，不算失败', () async {
      MSXUserInfoCase().setUserInfoCase = null;
      expect(await controller.refreshTab(MSXPreIpoListTab.redeem), isTrue);
      expect(repository.holdingPages, isEmpty);
      expect(controller.holdings, isEmpty);
    });
  });
}
