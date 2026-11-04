import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用 Completer 控制余额和币种配置各自的返回时机，不发真实请求。
class _FakeRwaRepository extends MSXWalletRepository {
  final balanceCalls = <Completer<MSXWalletSpotViewModel?>>[];
  final currencyCalls = <Completer<List<MSXCurrencyConfig>>>[];

  @override
  Future<MSXWalletSpotViewModel?> getRwaSpotBalances() {
    final completer = Completer<MSXWalletSpotViewModel?>();
    balanceCalls.add(completer);
    return completer.future;
  }

  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() {
    final completer = Completer<List<MSXCurrencyConfig>>();
    currencyCalls.add(completer);
    return completer.future;
  }
}

MSXWalletSpotViewModel _balances({List<MSXAsset>? assets}) {
  return MSXWalletSpotViewModel(
    totalUsdtAmount: '0',
    totalBtcAmount: '0',
    assets: assets ?? <MSXAsset>[],
  );
}

/// 上架但余额为 0 的币，只能靠配置补出占位行。
List<MSXCurrencyConfig> _listedConfigs() {
  return [
    MSXCurrencyConfig(id: 1, currency: 'oppo.m', isListing: 1, weight: 2),
    MSXCurrencyConfig(id: 2, currency: 'googl.m', isListing: 1, weight: 1),
  ];
}

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeRwaRepository repository;
  late MSXWalletRwaController controller;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    repository = _FakeRwaRepository();
    controller = MSXWalletRwaController(
      MSXWalletRwaAccountType.spot,
      repository: repository,
    );
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  /// 完成一次余额和配置都成功的加载。
  Future<void> loadOnce({
    MSXWalletSpotViewModel? balances,
    List<MSXCurrencyConfig>? configs,
  }) async {
    final future = controller.loadBalance();
    repository.balanceCalls.last.complete(balances ?? _balances());
    repository.currencyCalls.last.complete(configs ?? _listedConfigs());
    await future;
  }

  test('首次加载结束前 hasLoaded 为 false，结束后为 true', () async {
    expect(controller.hasLoaded.value, isFalse);
    final future = controller.loadBalance();
    expect(controller.hasLoaded.value, isFalse);
    repository.balanceCalls.single.complete(_balances());
    repository.currencyCalls.single.complete(_listedConfigs());
    await future;
    expect(controller.hasLoaded.value, isTrue);
    expect(controller.visibleAssets, hasLength(2));
  });

  test('余额先回来、配置未回来时不提前判定成功，列表不会先空一帧', () async {
    final future = controller.loadBalance();
    repository.balanceCalls.single.complete(_balances());
    await Future<void>.delayed(Duration.zero);
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.cleared);
    expect(controller.hasLoaded.value, isFalse);
    repository.currencyCalls.single.complete(_listedConfigs());
    await future;
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.success);
    expect(controller.visibleAssets, hasLength(2));
  });

  test('刷新期间保留上一份列表，不清空配置占位', () async {
    await loadOnce();
    expect(controller.visibleAssets, hasLength(2));

    final refresh = controller.loadBalance();
    await Future<void>.delayed(Duration.zero);
    expect(controller.visibleAssets, hasLength(2));
    expect(controller.hasLoaded.value, isTrue);

    repository.balanceCalls.last.complete(_balances());
    repository.currencyCalls.last.complete(_listedConfigs());
    await refresh;
    expect(controller.visibleAssets, hasLength(2));
  });

  test('请求进行中重复触发刷新时不重复请求', () async {
    final first = controller.loadBalance();
    final second = controller.loadBalance();
    expect(repository.balanceCalls, hasLength(1));
    expect(repository.currencyCalls, hasLength(1));
    repository.balanceCalls.single.complete(_balances());
    repository.currencyCalls.single.complete(_listedConfigs());
    await Future.wait([first, second]);

    // 上一次结束后可以再次刷新。
    final third = controller.loadBalance();
    expect(repository.balanceCalls, hasLength(2));
    repository.balanceCalls.last.complete(_balances());
    repository.currencyCalls.last.complete(_listedConfigs());
    await third;
  });

  test('配置失败时余额仍成功，只去掉占位行', () async {
    final future = controller.loadBalance();
    repository.balanceCalls.single.complete(_balances(assets: [
      MSXAsset(currency: 'lkm.m', totalAmount: '1', convertUsdtAmount: '1'),
    ]));
    repository.currencyCalls.single.completeError(StateError('config'));
    await future;
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.success);
    expect(controller.currencies, isEmpty);
    expect(controller.visibleAssets.map((row) => row.currency), ['lkm.m']);
    expect(controller.hasLoaded.value, isTrue);
  });

  test('余额失败时标记失败并结束首次加载', () async {
    final future = controller.loadBalance();
    repository.balanceCalls.single.completeError(StateError('balance'));
    repository.currencyCalls.single.complete(_listedConfigs());
    await future;
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.failed);
    expect(controller.visibleAssets, isEmpty);
    expect(controller.hasLoaded.value, isTrue);
  });

  test('余额返回 null 时标记失败，不用配置币冒充 0 余额', () async {
    final future = controller.loadBalance();
    repository.balanceCalls.single.complete(null);
    repository.currencyCalls.single.complete(_listedConfigs());
    await future;
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.failed);
    expect(controller.totalUsdtAmount.value, isNull);
    expect(controller.currencies, isEmpty);
    expect(controller.visibleAssets, isEmpty);
    expect(controller.hasLoaded.value, isTrue);
  });

  test('退出登录清空数据，作废中的请求不再写回', () async {
    await loadOnce();
    final refresh = controller.loadBalance();
    controller.clearBalance();
    expect(controller.visibleAssets, isEmpty);
    expect(controller.hasLoaded.value, isTrue);

    repository.balanceCalls.last.complete(_balances());
    repository.currencyCalls.last.complete(_listedConfigs());
    await refresh;
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.cleared);
    expect(controller.currencies, isEmpty);
  });

  test('退出登录后重新登录可以立即请求', () async {
    final pending = controller.loadBalance();
    controller.clearBalance();
    final next = controller.loadBalance();
    expect(repository.balanceCalls, hasLength(2));
    for (final call in repository.balanceCalls) {
      call.complete(_balances());
    }
    for (final call in repository.currencyCalls) {
      call.complete(_listedConfigs());
    }
    await Future.wait([pending, next]);
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.success);
  });

  test('未登录时直接清空并结束加载，不发请求', () async {
    MSXUserInfoCase().setUserInfoCase = null;
    await controller.loadBalance();
    expect(repository.balanceCalls, isEmpty);
    expect(controller.balanceKind.value, MSXNewFundingBalanceKind.cleared);
    expect(controller.hasLoaded.value, isTrue);
  });
}
