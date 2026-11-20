import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_market_follow.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 记录目录监听的注册和移除，并统计现货行情被重读的次数。
class _SpotRepository extends MSXRwaSpotQuotaRepository {
  final listeners = <VoidCallback>[];
  var symbolReads = 0;

  @override
  void addDirectoryChangedListener(VoidCallback listener) =>
      listeners.add(listener);

  @override
  void removeDirectoryChangedListener(VoidCallback listener) =>
      listeners.remove(listener);

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    symbolReads++;
    return [];
  }
}

class _FuturesRepository extends MSXRwaFuturesQuotaRepository {
  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) async =>
      [];
}

class _Listener implements MSXRwaHomeMarketListener {
  @override
  void didReceiveRwaSpotRankings(MSXRwaHomeSpotRanks ranks) {}

  @override
  void didReceiveRwaFuturesRankings(MSXRwaHomeFuturesRanks ranks) {}

  @override
  void didReceiveRwaSpotFavorites(
      List<MSXSpotQuotaListModel> list, bool isOptionalEmpty) {}

  @override
  void didReceiveRwaFuturesFavorites(
      List<MSXFuturesQuotaListBean> list, bool isOptionalEmpty) {}

  @override
  void didFailRwaSpotRanks() {}

  @override
  void didFailRwaFuturesRanks() {}

  @override
  void didFailRwaSpotFavorites() {}

  @override
  void didFailRwaFuturesFavorites() {}
}

class _Tickers implements MSXTickersRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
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

class _SpotStarClient implements MSXRwaSpotStarClient {
  @override
  Future<List<String>> list() async => [];

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

class _FuturesStarClient implements MSXRwaFuturesStarClient {
  @override
  Future<List<String>> list() async => [];

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async {}
}

MSXRwaHomeMarketFollow _follow(_SpotRepository spot) {
  return MSXRwaHomeMarketFollow(
    listener: _Listener(),
    spotRepository: spot,
    futuresRepository: _FuturesRepository(),
    spotStars: MSXRwaSpotStarRepository(
      client: _SpotStarClient(),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.spot,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    futuresStars: MSXRwaFuturesStarRepository(
      client: _FuturesStarClient(),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.futures,
        storage: _MemoryOptionalStorage(),
      ),
      isLoggedIn: () => true,
    ),
    spotTickers: _Tickers(),
    futuresTickers: _Tickers(),
  );
}

Future<void> _pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('开始跟随时注册目录监听，停止后移除，不重复注册', () async {
    final spot = _SpotRepository();
    final follow = _follow(spot);

    follow.start();
    follow.start();
    await _pump();
    expect(spot.listeners, hasLength(1));

    follow.stop();
    expect(spot.listeners, isEmpty);
  });

  test('目录在后台变化时重读现货榜单，停止后不再响应', () async {
    final spot = _SpotRepository();
    final follow = _follow(spot);
    follow.start();
    await _pump();
    final before = spot.symbolReads;

    spot.listeners.single();
    await _pump();
    expect(spot.symbolReads, greaterThan(before));

    final listener = spot.listeners.single;
    follow.stop();
    final afterStop = spot.symbolReads;
    listener();
    await _pump();
    expect(spot.symbolReads, afterStop);
  });
}
