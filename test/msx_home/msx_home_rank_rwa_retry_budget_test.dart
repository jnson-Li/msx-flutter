import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

void main() {
  test('手动重试不恢复已经用完的币币、RWA 榜单和 RWA 自选静默次数', () {
    final harness = _Harness();
    fakeAsync((async) {
      try {
        harness.controller.beginTopMarketFollow();
        harness.calls.clear();
        for (final delay in harness.retry.delays) {
          harness.controller
            ..didFailHomeFuturesRanks()
            ..didFailRwaSpotRanks()
            ..didFailRwaSpotFavorites();
          expect(harness.controller.futuresRankFailed, isFalse);
          expect(harness.controller.rwaSpotRankFailed, isFalse);
          expect(harness.controller.rwaSpotFavoriteFailed, isFalse);
          async.elapse(delay);
        }
        final silentCount = harness.retry.delays.length;
        expect(_count(harness, 'futuresRank'), silentCount);
        expect(_count(harness, 'rwaSpotRank'), silentCount);
        expect(_count(harness, 'rwaSpotFavorite'), silentCount);

        harness.controller
          ..didFailHomeFuturesRanks()
          ..didFailRwaSpotRanks()
          ..didFailRwaSpotFavorites();
        expect(harness.controller.futuresRankFailed, isTrue);
        expect(harness.controller.rwaSpotRankFailed, isTrue);
        expect(harness.controller.rwaSpotFavoriteFailed, isTrue);

        harness.controller.retryHomeMarket();
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.controller.rwaSpotRankFailed, isFalse);
        expect(harness.controller.rwaSpotFavoriteFailed, isFalse);
        expect(_count(harness, 'futuresRank'), silentCount + 1);
        expect(_count(harness, 'rwaSpotRank'), silentCount + 1);
        expect(_count(harness, 'rwaSpotFavorite'), silentCount + 1);

        harness.controller
          ..didFailHomeFuturesRanks()
          ..didFailRwaSpotRanks()
          ..didFailRwaSpotFavorites();
        async.elapse(const Duration(minutes: 1));
        expect(harness.controller.futuresRankFailed, isTrue);
        expect(harness.controller.rwaSpotRankFailed, isTrue);
        expect(harness.controller.rwaSpotFavoriteFailed, isTrue);
        expect(_count(harness, 'futuresRank'), silentCount + 1);
        expect(_count(harness, 'rwaSpotRank'), silentCount + 1);
        expect(_count(harness, 'rwaSpotFavorite'), silentCount + 1);
        expect(
          harness.calls.where((call) =>
              call != 'futuresRank' &&
              call != 'rwaSpotRank' &&
              call != 'rwaSpotFavorite'),
          isEmpty,
        );
      } finally {
        harness.retry.dispose();
      }
    });
  });
}

int _count(_Harness harness, String name) {
  return harness.calls.where((call) => call == name).length;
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
  }

  final calls = <String>[];
  final retry = MSXHomeSilentRetry();
  late final MSXMarketRankingListController controller;
}
