import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

void main() {
  test('只重拉失败的 RWA 榜单，币币失败仍按原顺序排在前面', () {
    final harness = _Harness();
    final controller = harness.controller
      ..spotRankFailed = true
      ..rwaSpotRankFailed = true
      ..rwaFuturesRankFailed = true
      ..rwaSpotFavoriteFailed = true
      ..rwaFutureFavoriteFailed = true;
    controller.retryHomeMarket();

    expect(harness.calls, [
      'spotRank',
      'rwaSpotRank',
      'rwaFuturesRank',
      'rwaSpotFavorite',
      'rwaFuturesFavorite',
    ]);
    expect(controller.spotRankFailed, isFalse);
    expect(controller.rwaSpotRankFailed, isFalse);
    expect(controller.rwaFuturesRankFailed, isFalse);
    expect(controller.rwaSpotFavoriteFailed, isFalse);
    expect(controller.rwaFutureFavoriteFailed, isFalse);
    expect(controller.futuresRankFailed, isFalse);
    expect(controller.spotFavoriteFailed, isFalse);
    expect(controller.futureFavoriteFailed, isFalse);
    expect(harness.dataUpdates, 1);
    expect(harness.optionalUpdates, 1);

    controller.retryHomeMarket();
    expect(harness.calls.length, 5);
    expect(harness.dataUpdates, 2);
  });

  test('RWA 只失败一边时不带动其他榜单', () {
    final cases = <String, void Function(MSXMarketRankingListController)>{
      'rwaSpotRank': (controller) => controller.rwaSpotRankFailed = true,
      'rwaFuturesRank': (controller) => controller.rwaFuturesRankFailed = true,
      'rwaSpotFavorite': (controller) =>
          controller.rwaSpotFavoriteFailed = true,
      'rwaFuturesFavorite': (controller) =>
          controller.rwaFutureFavoriteFailed = true,
    };

    cases.forEach((name, mark) {
      final harness = _Harness();
      mark(harness.controller);
      harness.controller.retryHomeMarket();
      expect(harness.calls, [name]);
      expect(harness.controller.rwaSpotRankFailed, isFalse);
      expect(harness.controller.rwaFuturesRankFailed, isFalse);
      expect(harness.controller.rwaSpotFavoriteFailed, isFalse);
      expect(harness.controller.rwaFutureFavoriteFailed, isFalse);
    });
  });
}

class _Harness {
  _Harness() {
    controller = MSXMarketRankingListController.forTest(
      actions: MSXHomeCoinRankActions(
        retrySpotRanks: () => calls.add('spotRank'),
        retryFuturesRanks: () => calls.add('futuresRank'),
        reloadSpotFavorites: () => calls.add('spotFavorite'),
        reloadFuturesFavorites: () => calls.add('futuresFavorite'),
        startFollow: () {},
        stopFollow: () {},
        startRwa: () {},
        stopRwa: () {},
      ),
      silentRetry: retry,
      reloadRwaSpotQuotes: () => calls.add('rwaSpotRank'),
      reloadRwaFuturesQuotes: () => calls.add('rwaFuturesRank'),
      reloadRwaSpotFavorites: () => calls.add('rwaSpotFavorite'),
      reloadRwaFuturesFavorites: () => calls.add('rwaFuturesFavorite'),
    );
    controller.addListenerId(
      MSXMarketRankingListController.rankingListDataUpdate,
      () => dataUpdates++,
    );
    controller.addListenerId(
      MSXMarketRankingListController.rankingListOptionalDataUpdate,
      () => optionalUpdates++,
    );
  }

  final calls = <String>[];
  final retry = MSXHomeSilentRetry();
  late final MSXMarketRankingListController controller;
  int dataUpdates = 0;
  int optionalUpdates = 0;
}
