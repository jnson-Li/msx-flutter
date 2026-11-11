import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';

void main() {
  test('没有失败的榜单不重拉，仍通知榜单和自选刷新', () {
    final harness = _Harness();
    final hot = [MSXHomeListWidgetModel(symbol: 'btc')];
    harness.controller
      ..hotSymbols = hot
      ..isDataReady = true
      ..retryHomeMarket();

    expect(harness.calls, isEmpty);
    expect(harness.controller.spotRankFailed, isFalse);
    expect(harness.controller.futuresRankFailed, isFalse);
    expect(harness.controller.spotFavoriteFailed, isFalse);
    expect(harness.controller.futureFavoriteFailed, isFalse);
    expect(identical(harness.controller.hotSymbols, hot), isTrue);
    expect(harness.controller.isDataReady, isTrue);
    expect(harness.dataUpdates, 1);
    expect(harness.optionalUpdates, 1);
  });

  test('只重拉失败的币币榜单，并按现货榜、合约榜、现货自选、合约自选的顺序', () {
    final harness = _Harness();
    final controller = harness.controller
      ..spotRankFailed = true
      ..futuresRankFailed = true
      ..spotFavoriteFailed = true
      ..futureFavoriteFailed = true;
    controller.retryHomeMarket();

    expect(harness.calls, [
      'spotRank',
      'futuresRank',
      'spotFavorite',
      'futuresFavorite',
    ]);
    expect(controller.spotRankFailed, isFalse);
    expect(controller.futuresRankFailed, isFalse);
    expect(controller.spotFavoriteFailed, isFalse);
    expect(controller.futureFavoriteFailed, isFalse);
    expect(harness.dataUpdates, 1);
    expect(harness.optionalUpdates, 1);

    controller.retryHomeMarket();
    expect(harness.calls, [
      'spotRank',
      'futuresRank',
      'spotFavorite',
      'futuresFavorite',
    ]);
    expect(harness.dataUpdates, 2);
    expect(harness.optionalUpdates, 2);
  });

  test('只失败一边时不带动另一边', () {
    final harness = _Harness();
    harness.controller.futureFavoriteFailed = true;
    harness.controller.retryHomeMarket();

    expect(harness.calls, ['futuresFavorite']);
    expect(harness.controller.futureFavoriteFailed, isFalse);
    expect(harness.controller.spotRankFailed, isFalse);
    expect(harness.controller.spotFavoriteFailed, isFalse);
    expect(harness.controller.futuresRankFailed, isFalse);
  });

  test('手动重试不恢复已经用完的静默重试次数', () {
    final harness = _Harness();
    fakeAsync((async) {
      try {
        harness.controller.beginTopMarketFollow();
        harness.calls.clear();
        for (final delay in harness.retry.delays) {
          harness.controller.didFailHomeSpotRanks();
          expect(harness.controller.spotRankFailed, isFalse);
          async.elapse(delay);
        }
        expect(harness.calls,
            List.filled(harness.retry.delays.length, 'spotRank'));

        harness.controller.didFailHomeSpotRanks();
        expect(harness.controller.spotRankFailed, isTrue);
        expect(harness.calls,
            List.filled(harness.retry.delays.length, 'spotRank'));

        harness.controller.retryHomeMarket();
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.calls.length, harness.retry.delays.length + 1);

        harness.controller.didFailHomeSpotRanks();
        async.elapse(const Duration(minutes: 1));
        expect(harness.controller.spotRankFailed, isTrue);
        expect(harness.calls.length, harness.retry.delays.length + 1);
        expect(harness.calls.where((call) => call != 'spotRank'), isEmpty);
      } finally {
        harness.retry.dispose();
      }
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
