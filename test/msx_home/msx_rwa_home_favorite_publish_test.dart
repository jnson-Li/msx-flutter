import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_market_follow.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  test('现货行情和推送先到时不刷新自选，收藏返回后直接展示收藏', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'btc_usdt', close: '1'),
    ]);
    quotes.complete([
      _spot('aapl_usdt'),
      _spot('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '2'),
    ]);
    await _pump();

    expect(listener.spotFavorites, isEmpty);

    stars.complete(['jpm_usdt']);
    await _pump();

    expect(listener.spotFavorites, hasLength(1));
    expect(listener.spotFavorites.single.symbols, ['jpm_usdt']);
    expect(listener.spotFavorites.single.isOptionalEmpty, isFalse);

    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'zzz_usdt', close: '3'),
    ]);
    expect(listener.spotFavorites, hasLength(2));
  });

  test('合约行情和推送先到时不刷新自选，收藏返回后直接展示收藏', () async {
    final quotes = Completer<List<MSXFuturesQuotaListBean>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      futuresQuotes: quotes,
      futuresStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'btc_usdt', close: '1')],
      MSXKlineMarketType.uType,
    );
    quotes.complete([
      _future('aapl_usdt'),
      _future('jpm_usdt'),
    ]);
    await _pump();
    follow.didReceiveFuturesTickersData(
      [MSXTickerModel(symbol: 'other_usdt', close: '2')],
      MSXKlineMarketType.uType,
    );
    await _pump();

    expect(listener.futuresFavorites, isEmpty);

    stars.complete(['jpm_usdt']);
    await _pump();

    expect(listener.futuresFavorites, hasLength(1));
    expect(listener.futuresFavorites.single.symbols, ['jpm_usdt']);
    expect(listener.futuresFavorites.single.isOptionalEmpty, isFalse);
  });

  test('收藏请求失败时不把空列表交给自选', () async {
    final quotes = Completer<List<MSXSpotQuotaListModel>>();
    final stars = Completer<List<String>>();
    final listener = _FavoriteListener();
    final follow = _follow(
      listener: listener,
      spotQuotes: quotes,
      spotStars: stars,
    );
    addTearDown(follow.stop);

    follow.start();
    quotes.complete([_spot('aapl_usdt')]);
    stars.completeError(StateError('star failed'));
    await _pump();
    follow.didReceiveTickersData([
      MSXTickerModel(symbol: 'other_usdt', close: '1'),
    ]);

    expect(listener.spotFavorites, isEmpty);
  });
}

MSXRwaHomeMarketFollow _follow({
  required _FavoriteListener listener,
  Completer<List<MSXSpotQuotaListModel>>? spotQuotes,
  Completer<List<String>>? spotStars,
  Completer<List<MSXFuturesQuotaListBean>>? futuresQuotes,
  Completer<List<String>>? futuresStars,
}) {
  return MSXRwaHomeMarketFollow(
    listener: listener,
    spotRepository: _DelayedSpotQuotes(spotQuotes ?? Completer()),
    futuresRepository: _DelayedFuturesQuotes(futuresQuotes ?? Completer()),
    spotStars: MSXRwaSpotStarRepository(
      client: _SpotStarClient(spotStars ?? Completer()),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.spot,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    futuresStars: MSXRwaFuturesStarRepository(
      client: _FuturesStarClient(futuresStars ?? Completer()),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.futures,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    spotTickers: _FakeTickers(),
    futuresTickers: _FakeTickers(),
  );
}

Future<void> _pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

MSXSpotQuotaListModel _spot(String symbol) {
  return MSXSpotQuotaListModel(
    symbol: symbol,
    displayLevel: 'FULL',
    isOnLine: true,
    state: 'ONLINE',
    realClose: '1',
    realCr: '0.01',
  );
}

MSXFuturesQuotaListBean _future(String symbol) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    isDisplay: true,
    contractType: 'PERPETUAL',
    deliveryDate: 0,
    labels: const [],
  );
}

class _FavoriteSnapshot {
  const _FavoriteSnapshot({
    required this.symbols,
    required this.isOptionalEmpty,
  });

  final List<String> symbols;
  final bool isOptionalEmpty;
}

class _FavoriteListener implements MSXRwaHomeMarketListener {
  final List<_FavoriteSnapshot> spotFavorites = [];
  final List<_FavoriteSnapshot> futuresFavorites = [];

  @override
  void didReceiveRwaSpotRankings(MSXRwaHomeSpotRanks ranks) {}

  @override
  void didReceiveRwaFuturesRankings(MSXRwaHomeFuturesRanks ranks) {}

  @override
  void didReceiveRwaSpotFavorites(
    List<MSXSpotQuotaListModel> list,
    bool isOptionalEmpty,
  ) {
    spotFavorites.add(_FavoriteSnapshot(
      symbols: [for (final item in list) item.symbol ?? ''],
      isOptionalEmpty: isOptionalEmpty,
    ));
  }

  @override
  void didReceiveRwaFuturesFavorites(
    List<MSXFuturesQuotaListBean> list,
    bool isOptionalEmpty,
  ) {
    futuresFavorites.add(_FavoriteSnapshot(
      symbols: [for (final item in list) item.symbol ?? ''],
      isOptionalEmpty: isOptionalEmpty,
    ));
  }
}

class _DelayedSpotQuotes extends MSXRwaSpotQuotaRepository {
  _DelayedSpotQuotes(this.pending);

  final Completer<List<MSXSpotQuotaListModel>> pending;

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    return pending.future;
  }
}

class _DelayedFuturesQuotes extends MSXRwaFuturesQuotaRepository {
  _DelayedFuturesQuotes(this.pending);

  final Completer<List<MSXFuturesQuotaListBean>> pending;

  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) {
    return pending.future;
  }
}

class _FakeTickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  @override
  void startTickerFollow() {}

  @override
  void stopTickerFollow() {}
}

class _SpotStarClient implements MSXRwaSpotStarClient {
  _SpotStarClient(this.pending);

  final Completer<List<String>> pending;

  @override
  Future<List<String>> list() => pending.future;

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _FuturesStarClient implements MSXRwaFuturesStarClient {
  _FuturesStarClient(this.pending);

  final Completer<List<String>> pending;

  @override
  Future<List<String>> list() => pending.future;

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _MemoryOptionalStorage implements MSXRwaOptionalStorage {
  final Map<MSXRwaOptionalMarket, List<String>> _values = {};

  @override
  List<String> read(MSXRwaOptionalMarket market) {
    return List<String>.from(_values[market] ?? const []);
  }

  @override
  void write(MSXRwaOptionalMarket market, List<String> symbols) {
    _values[market] = List<String>.from(symbols);
  }
}
