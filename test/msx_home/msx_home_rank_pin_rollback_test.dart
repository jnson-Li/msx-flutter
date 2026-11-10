import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  final previousUser = MSXUserInfoCase().getUserInfoCase;
  tearDown(() => MSXUserInfoCase().setUserInfoCase = previousUser);

  test('未登录时现货置顶失败会把界面顺序恢复', () async {
    final listener = _Listener();
    final quota = _SpotQuota();
    final repo = _repo(listener, quota: quota);
    repo.spotOptionListData = [_spot('eth_usdt'), _spot('btc_usdt')];
    repo.isSpotOptionalEmpty = false;
    await expectLater(
      repo.pinSpotFavorite('btc_usdt'),
      throwsA(isA<StateError>()),
    );
    expect(listener.spotOrders, [
      ['btc_usdt', 'eth_usdt'],
      ['eth_usdt', 'btc_usdt'],
    ]);
    expect(listener.spotEmpty, isFalse);
    expect(repo.spotOptionListData.map((item) => item.symbol), [
      'eth_usdt',
      'btc_usdt',
    ]);
    expect(quota.submitted, isNull);
  });
  test('已登录时现货置顶失败会恢复界面和收藏缓存的原顺序', () async {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    final listener = _Listener();
    final quota = _SpotQuota();
    final original = [
      MSXSpotSymbolStar(symbol: 'eth_usdt'),
      MSXSpotSymbolStar(symbol: 'btc_usdt'),
    ];
    quota.userOptionalList = original;
    final repo = _repo(listener, quota: quota);
    repo.spotOptionListData = [_spot('eth_usdt'), _spot('btc_usdt')];

    await expectLater(
        repo.pinSpotFavorite('btc_usdt'), throwsA(isA<StateError>()));

    expect(
        quota.submitted?.map((item) => item.symbol), ['btc_usdt', 'eth_usdt']);
    expect(quota.userOptionalList?.map((item) => item.symbol), [
      'eth_usdt',
      'btc_usdt',
    ]);
    expect(listener.spotOrders.last, ['eth_usdt', 'btc_usdt']);
  });

  test('未登录时合约置顶失败会把界面顺序恢复', () async {
    final listener = _Listener();
    final repo = _repo(listener, futures: _FuturesQuota());
    repo.futureOptionListData = [_future('eth_usdt'), _future('btc_usdt')];
    repo.isFutureOptionalEmpty = false;

    await expectLater(
      repo.pinFutureFavorite('btc_usdt'),
      throwsA(isA<StateError>()),
    );

    expect(listener.futuresOrders, [
      ['btc_usdt', 'eth_usdt'],
      ['eth_usdt', 'btc_usdt'],
    ]);
    expect(listener.futuresEmpty, isFalse);
    expect(repo.futureOptionListData.map((item) => item.symbol), [
      'eth_usdt',
      'btc_usdt',
    ]);
  });

  test('已登录时合约置顶失败会恢复收藏缓存，界面没移动则不刷新', () async {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    final listener = _Listener();
    final futures = _FuturesQuota();
    final original = [
      MSXSpotSymbolStar(symbol: 'eth_usdt'),
      MSXSpotSymbolStar(symbol: 'btc_usdt'),
    ];
    futures.userOptionalList = original;
    final repo = _repo(listener, futures: futures);

    await expectLater(
        repo.pinFutureFavorite('btc_usdt'), throwsA(isA<StateError>()));

    expect(futures.submitted, ['btc_usdt', 'eth_usdt']);
    expect(listener.futuresOrders, isEmpty);
  });

  testWidgets('不传市场时按合约是否已收藏决定添加，已登录取消合约不检查开通', (tester) async {
    final harness = _MenuHarness()
      ..loggedIn = true
      ..marks.add('futures:btc_usdt');
    expect(
      harness.controller.longPressOffersAdd(
        isOptionalTab: false,
        symbol: 'btc_usdt',
        isFuture: true,
      ),
      isFalse,
    );
    expect(
      harness.controller.longPressOffersAdd(
        isOptionalTab: false,
        symbol: 'eth_usdt',
        isFuture: true,
      ),
      isTrue,
    );

    final context = await _context(tester);
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: true,
      menuResult: {
        'item': ['btc_usdt', 0, false]
      },
    );
    await tester.pump();
    expect(harness.gateCalls, 0);
    expect(harness.changes, ['futures:btc_usdt:false']);
  });
}

class _SpotQuota extends MSXQuotaRepo {
  List<MSXSpotSymbolStar>? submitted;

  @override
  Future setSingleDataTop(String symbol,
      {List<MSXSpotSymbolStar>? spotLastList}) async {
    submitted = spotLastList;
    throw StateError('pin spot failed');
  }
}

class _FuturesQuota extends MSXFuturesQuotaRepo {
  List<String>? submitted;

  @override
  Future<void> setSingleDataTopping(
    String symbol, {
    List<String>? futuresLastList,
    String? contractType,
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) async {
    submitted = futuresLastList;
    throw StateError('pin future failed');
  }
}

class _Listener implements MSXTopMarketNewListener {
  final spotOrders = <List<String?>>[];
  final futuresOrders = <List<String?>>[];
  bool? spotEmpty;
  bool? futuresEmpty;

  @override
  void didReceiveHomeSpotFavorites(
      List<MSXSpotQuotaListModel> spotList, bool isSpotEmpty) {
    spotOrders.add(spotList.map((item) => item.symbol).toList());
    spotEmpty = isSpotEmpty;
  }

  @override
  void didReceiveHomeFutureFavorites(
    List<MSXFuturesQuotaListBean> futureList,
    bool isFuturesEmpty,
  ) {
    futuresOrders.add(futureList.map((item) => item.symbol).toList());
    futuresEmpty = isFuturesEmpty;
  }

  @override
  void didReceiveTopMarketData({
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
    List<MSXHomeListWidgetModel>? newestFutures,
  }) {}

  @override
  void didFailHomeSpotRanks() {}

  @override
  void didFailHomeFuturesRanks() {}

  @override
  void didFailHomeSpotFavorites() {}

  @override
  void didFailHomeFutureFavorites() {}
}

MSXTopMarketNewRepository _repo(
  _Listener listener, {
  _SpotQuota? quota,
  _FuturesQuota? futures,
}) {
  return MSXTopMarketNewRepository(
    delegate: listener,
    quotaRepository: quota ?? _SpotQuota(),
    futuresQuotaRepository: futures ?? _FuturesQuota(),
  );
}

MSXSpotQuotaListModel _spot(String symbol) =>
    MSXSpotQuotaListModel(symbol: symbol);

MSXFuturesQuotaListBean _future(String symbol) {
  return MSXFuturesQuotaListBean(
      symbol: symbol, deliveryDate: 0, labels: const []);
}

final _actions = MSXHomeCoinRankActions(
  retrySpotRanks: () {},
  retryFuturesRanks: () {},
  reloadSpotFavorites: () {},
  reloadFuturesFavorites: () {},
  startFollow: () {},
  stopFollow: () {},
  startRwa: () {},
  stopRwa: () {},
);

class _MenuHarness {
  final marks = <String>{};
  final changes = <String>[];
  var loggedIn = false;
  var gateCalls = 0;
  late final MSXMarketRankingListController controller;

  _MenuHarness() {
    controller = MSXMarketRankingListController.forTest(
      actions: _actions,
      isLoggedIn: () => loggedIn,
      ensureFuturesOpened: (_, doNext) => gateCalls++,
      showFavoriteResult: (_, {required add}) {},
      favoriteGateway: MSXHomeRankFavoriteGateway(
        isFavorite: (market, symbol) =>
            marks.contains('${market.name}:$symbol'),
        changeFavorite: ({
          required symbol,
          required add,
          required market,
          contractType,
          cnName,
          enName,
        }) async {
          changes.add('${market.name}:$symbol:$add');
        },
        pinFavorite: ({required symbol, required market}) async {},
      ),
    );
  }
}

Future<BuildContext> _context(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (current) {
      context = current;
      return const SizedBox.shrink();
    }),
  ));
  return context;
}
