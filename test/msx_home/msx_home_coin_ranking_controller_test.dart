import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  group('MSXMarketRankingListController 币币榜单', () {
    test('收到榜单后按传入顺序保存现货和合约，并清掉失败态', () {
      final harness = _Harness();
      final controller = harness.controller;
      expect(controller.isDataReady, isFalse);
      controller
        ..spotRankFailed = true
        ..futuresRankFailed = true;

      harness.showRanks(
        hot: [_row('btc')],
        up: [_row('eth')],
        down: [_row('sol')],
        newest: [_row('xrp')],
        hotFutures: [_row('btc-f')],
        upFutures: [_row('eth-f')],
        downFutures: [_row('sol-f')],
        newestFutures: [_row('xrp-f')],
      );

      expect(controller.isDataReady, isTrue);
      expect(controller.spotRankFailed, isFalse);
      expect(controller.futuresRankFailed, isFalse);
      expect(_symbols(controller.hotSymbols), ['btc']);
      expect(_symbols(controller.increaseSymbols), ['eth']);
      expect(_symbols(controller.decreaseSymbols), ['sol']);
      expect(_symbols(controller.newSymbols), ['xrp']);
      expect(_symbols(controller.hotContractSymbols), ['btc-f']);
      expect(_symbols(controller.increaseContractSymbols), ['eth-f']);
      expect(_symbols(controller.decreaseContractSymbols), ['sol-f']);
      expect(_symbols(controller.newContractSymbols), ['xrp-f']);
      expect(harness.dataUpdates, 1);
      expect(harness.optionalUpdates, 0);
    });

    test('已有榜单或空榜后再失败都保持原列表', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        const empty = <MSXHomeListWidgetModel>[];
        harness.showRanks(hot: empty, hotFutures: empty);
        harness.controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();
        async.elapse(const Duration(minutes: 1));

        expect(harness.controller.hotSymbols, isEmpty);
        expect(harness.controller.hotContractSymbols, isEmpty);
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.calls.retryFuturesRanks, 0);

        final spot = [_row('btc')];
        final futures = [_row('eth')];
        harness.showRanks(hot: spot, hotFutures: futures);
        final dataUpdates = harness.dataUpdates;
        harness.controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();
        async.elapse(const Duration(minutes: 1));

        expect(identical(harness.controller.hotSymbols, spot), isTrue);
        expect(
          identical(harness.controller.hotContractSymbols, futures),
          isTrue,
        );
        expect(harness.dataUpdates, dataUpdates);
      });
    });

    test('榜单缺失时静默重试，用完才失败，返回后清掉失败并不再重拉', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final kept = [_row('eth')];
        harness.showRanks(hotFutures: kept);
        harness.controller.didFailHomeSpotRanks();
        expect(identical(harness.controller.hotContractSymbols, kept), isTrue);
        harness.showRanks(hot: [_row('btc')], hotFutures: kept);
        async.elapse(const Duration(minutes: 1));
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.controller.spotRankFailed, isFalse);
        harness.showRanks();
        final dataUpdates = harness.dataUpdates;
        harness.exhaust(
          async,
          fail: harness.controller.didFailHomeSpotRanks,
          isFailed: () => harness.controller.spotRankFailed,
          retries: () => harness.calls.retrySpotRanks,
        );
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.calls.retryFuturesRanks, 0);

        harness.exhaust(
          async,
          fail: harness.controller.didFailHomeFuturesRanks,
          isFailed: () => harness.controller.futuresRankFailed,
          retries: () => harness.calls.retryFuturesRanks,
        );
        expect(harness.controller.spotRankFailed, isTrue);
        expect(harness.dataUpdates, dataUpdates + 2);

        final spotRetries = harness.calls.retrySpotRanks;
        final futuresRetries = harness.calls.retryFuturesRanks;
        harness.showRanks(hot: [_row('btc')], hotFutures: [_row('eth')]);
        async.elapse(const Duration(minutes: 1));

        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(_symbols(harness.controller.hotSymbols), ['btc']);
        expect(_symbols(harness.controller.hotContractSymbols), ['eth']);
        expect(harness.calls.retrySpotRanks, spotRetries);
        expect(harness.calls.retryFuturesRanks, futuresRetries);
      });
    });

    test('不在首页或离开首页时到点不重拉，回到首页后重新计算', () {
      final harness = _Harness();
      harness.run((async) {
        for (final delay in harness.retry.delays) {
          harness.controller.didFailHomeSpotRanks();
          expect(harness.controller.spotRankFailed, isFalse);
          async.elapse(delay);
        }
        expect(harness.calls.retrySpotRanks, 0);
        harness.controller.didFailHomeSpotRanks();
        expect(harness.controller.spotRankFailed, isTrue);

        final generation = harness.follow();
        harness.controller.didFailHomeFutureFavorites();
        harness.controller.endTopMarketFollow(generation);
        async.elapse(const Duration(minutes: 1));
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(harness.controller.hasStartTicker, isFalse);

        harness.follow();
        harness.controller.didFailHomeFuturesRanks();
        async.elapse(harness.retry.delays.first);
        expect(harness.calls.retryFuturesRanks, 1);
        expect(harness.controller.futuresRankFailed, isFalse);
      });
    });
  });

  group('MSXMarketRankingListController 币币自选', () {
    test('没有自选时写入推荐勾选，已有自选时不改勾选', () {
      final harness = _Harness();
      final controller = harness.controller;
      controller.addToOptionalSymbolList.add('old-spot');
      controller.addFutureToOptionalSymbolList.add('old-future');

      controller.didReceiveHomeSpotFavorites(
        [MSXSpotQuotaListModel(symbol: 'btc_usdt')],
        false,
      );
      controller.didReceiveHomeFutureFavorites(
        [_future('eth_usdt')],
        false,
      );

      expect(controller.addToOptionalSymbolList, ['old-spot']);
      expect(controller.addFutureToOptionalSymbolList, ['old-future']);
      expect(controller.isDataReady, isFalse);
      expect(harness.optionalUpdates, 2);
      expect(harness.dataUpdates, 0);

      controller.didReceiveHomeSpotFavorites(
        [MSXSpotQuotaListModel(symbol: 'sol_usdt'), MSXSpotQuotaListModel()],
        true,
      );
      controller.didReceiveHomeFutureFavorites(
        [_future('xrp_usdt'), _future()],
        true,
      );
      expect(controller.addToOptionalSymbolList, ['sol_usdt', '']);
      expect(controller.addFutureToOptionalSymbolList, ['xrp_usdt', '']);
      expect(controller.isSpotOptionalEmpty, isTrue);
      expect(controller.isFutureOptionalEmpty, isTrue);
    });

    test('已有自选失败保持原列表，已结算的空自选仍会重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final spot = [MSXSpotQuotaListModel(symbol: 'btc_usdt')];
        final futures = [_future('eth_usdt')];
        harness.controller.didReceiveHomeSpotFavorites(spot, false);
        harness.controller.didReceiveHomeFutureFavorites(futures, false);
        final optionalUpdates = harness.optionalUpdates;
        harness.controller
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();
        async.elapse(const Duration(minutes: 1));

        expect(identical(harness.controller.spotOptionListData, spot), isTrue);
        expect(
          identical(harness.controller.futureOptionListData, futures),
          isTrue,
        );
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(harness.optionalUpdates, optionalUpdates);

        harness.controller.didReceiveHomeSpotFavorites(
          const <MSXSpotQuotaListModel>[],
          true,
        );
        harness.controller.didReceiveHomeFutureFavorites(
          const <MSXFuturesQuotaListBean>[],
          true,
        );
        harness.controller
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();
        async.elapse(
          harness.retry.delays.first - const Duration(milliseconds: 1),
        );
        expect(harness.calls.reloadSpotFavorites, 0);
        async.elapse(const Duration(milliseconds: 1));
        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(harness.controller.spotOptionListData, isEmpty);
        expect(harness.controller.spotFavoriteFailed, isFalse);
        expect(harness.controller.futureFavoriteFailed, isFalse);
      });
    });

    test('自选缺失时静默重试，用完才失败，返回后清掉失败并不再重拉', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        harness.exhaust(
          async,
          fail: harness.controller.didFailHomeSpotFavorites,
          isFailed: () => harness.controller.spotFavoriteFailed,
          retries: () => harness.calls.reloadSpotFavorites,
        );
        expect(harness.controller.futureFavoriteFailed, isFalse);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(harness.dataUpdates, 0);

        harness.exhaust(
          async,
          fail: harness.controller.didFailHomeFutureFavorites,
          isFailed: () => harness.controller.futureFavoriteFailed,
          retries: () => harness.calls.reloadFuturesFavorites,
        );
        expect(harness.controller.spotFavoriteFailed, isTrue);
        expect(harness.optionalUpdates, 2);

        final spotRetries = harness.calls.reloadSpotFavorites;
        final futuresRetries = harness.calls.reloadFuturesFavorites;
        harness.controller.didReceiveHomeSpotFavorites(
          [MSXSpotQuotaListModel(symbol: 'btc_usdt')],
          false,
        );
        harness.controller.didReceiveHomeFutureFavorites(
          [_future('eth_usdt')],
          true,
        );
        async.elapse(const Duration(minutes: 1));

        expect(harness.controller.spotFavoriteFailed, isFalse);
        expect(harness.controller.futureFavoriteFailed, isFalse);
        expect(harness.controller.spotOptionListData.single.symbol, 'btc_usdt');
        expect(
          harness.controller.futureOptionListData.single.symbol,
          'eth_usdt',
        );
        expect(harness.controller.addToOptionalSymbolList, isEmpty);
        expect(harness.controller.addFutureToOptionalSymbolList, ['eth_usdt']);
        expect(harness.calls.reloadSpotFavorites, spotRetries);
        expect(harness.calls.reloadFuturesFavorites, futuresRetries);
      });
    });
  });
}

class _Calls {
  int retrySpotRanks = 0;
  int retryFuturesRanks = 0;
  int reloadSpotFavorites = 0;
  int reloadFuturesFavorites = 0;
  int startFollow = 0;
  int stopFollow = 0;
  int startRwa = 0;
  int stopRwa = 0;

  MSXHomeCoinRankActions get actions => MSXHomeCoinRankActions(
        retrySpotRanks: () => retrySpotRanks++,
        retryFuturesRanks: () => retryFuturesRanks++,
        reloadSpotFavorites: () => reloadSpotFavorites++,
        reloadFuturesFavorites: () => reloadFuturesFavorites++,
        startFollow: () => startFollow++,
        stopFollow: () => stopFollow++,
        startRwa: () => startRwa++,
        stopRwa: () => stopRwa++,
      );
}

class _Harness {
  _Harness() {
    controller = MSXMarketRankingListController.forTest(
      actions: calls.actions,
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

  final calls = _Calls();
  final retry = MSXHomeSilentRetry();
  late final MSXMarketRankingListController controller;
  int dataUpdates = 0;
  int optionalUpdates = 0;

  void run(void Function(FakeAsync async) body) {
    fakeAsync((async) {
      try {
        body(async);
      } finally {
        retry.dispose();
      }
    });
  }

  int follow() {
    final generation = controller.beginTopMarketFollow();
    calls.startFollow = 0;
    calls.startRwa = 0;
    return generation;
  }

  void showRanks({
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
    List<MSXHomeListWidgetModel>? newestFutures,
  }) {
    controller.didReceiveTopMarketData(
      hot: hot,
      up: up,
      down: down,
      newest: newest,
      hotFutures: hotFutures,
      upFutures: upFutures,
      downFutures: downFutures,
      newestFutures: newestFutures,
    );
  }

  /// 连续失败直到静默重试用完。到点才重拉，最后一次才标记失败。
  void exhaust(
    FakeAsync async, {
    required void Function() fail,
    required bool Function() isFailed,
    required int Function() retries,
  }) {
    for (final delay in retry.delays) {
      final before = retries();
      fail();
      expect(isFailed(), isFalse);
      async.elapse(delay - const Duration(milliseconds: 1));
      expect(retries(), before);
      async.elapse(const Duration(milliseconds: 1));
      expect(retries(), before + 1);
    }
    final done = retries();
    fail();
    expect(isFailed(), isTrue);
    async.elapse(const Duration(minutes: 1));
    expect(retries(), done);
  }
}

MSXHomeListWidgetModel _row(String symbol) {
  return MSXHomeListWidgetModel(symbol: symbol);
}

MSXFuturesQuotaListBean _future([String? symbol]) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    deliveryDate: 0,
    labels: const [],
  );
}

List<String?> _symbols(List<MSXHomeListWidgetModel>? rows) {
  return rows?.map((row) => row.symbol).toList() ?? const <String?>[];
}
