import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  group('币币榜单失败重试的边界', () {
    test('连续两次失败会换掉上一次还没执行的榜单重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;

        // 第一次失败各安排 1 秒后重拉，紧接着的失败要把它换成 2 秒。
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks()
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();
        async.elapse(harness.retry.delays.first);
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.calls.retryFuturesRanks, 0);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(harness.dataUpdates, 0);

        async.elapse(harness.retry.delays[1] - harness.retry.delays.first);
        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.retryFuturesRanks, 1);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(controller.hotSymbols, isNull);
        expect(controller.hotContractSymbols, isNull);
        expect(harness.optionalUpdates, 0);
      });
    });

    test('现货四个榜都在时，合约失败重试不改现货榜', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final hot = [_row('hot')];
        final up = [_row('up')];
        final down = [_row('down')];
        final newest = [_row('new')];
        harness.showRanks(hot: hot, up: up, down: down, newest: newest);
        final dataUpdates = harness.dataUpdates;

        harness.controller.didFailHomeFuturesRanks();
        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.retryFuturesRanks, 0);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.retryFuturesRanks, 1);
        expect(harness.calls.retrySpotRanks, 0);
        expect(identical(harness.controller.hotSymbols, hot), isTrue);
        expect(identical(harness.controller.increaseSymbols, up), isTrue);
        expect(identical(harness.controller.decreaseSymbols, down), isTrue);
        expect(identical(harness.controller.newSymbols, newest), isTrue);
        expect(harness.controller.hotContractSymbols, isNull);
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.dataUpdates, dataUpdates);
        expect(harness.optionalUpdates, 0);
      });
    });

    test('合约四个榜都在时，现货失败重试不改合约榜', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final hot = [_row('f-hot')];
        final up = [_row('f-up')];
        final down = [_row('f-down')];
        final newest = [_row('f-new')];
        harness.showRanks(
          hotFutures: hot,
          upFutures: up,
          downFutures: down,
          newestFutures: newest,
        );
        final dataUpdates = harness.dataUpdates;

        harness.controller.didFailHomeSpotRanks();
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.retryFuturesRanks, 0);
        expect(identical(harness.controller.hotContractSymbols, hot), isTrue);
        expect(
            identical(harness.controller.increaseContractSymbols, up), isTrue);
        expect(
          identical(harness.controller.decreaseContractSymbols, down),
          isTrue,
        );
        expect(
            identical(harness.controller.newContractSymbols, newest), isTrue);
        expect(harness.controller.hotSymbols, isNull);
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.dataUpdates, dataUpdates);
      });
    });

    test('只带回现货热门会取消现货重试，合约重试仍会发生', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();

        harness.showRanks(hot: [_row('btc')]);
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.calls.retryFuturesRanks, 1);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(_symbols(controller.hotSymbols), ['btc']);
        expect(controller.hotContractSymbols, isNull);
        expect(controller.increaseSymbols, isNull);
        expect(controller.increaseContractSymbols, isNull);
        expect(harness.dataUpdates, 1);
        expect(harness.optionalUpdates, 0);
      });
    });

    test('只带回合约热门会取消合约重试，现货重试仍会发生', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();

        harness.showRanks(hotFutures: [_row('eth')]);
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.calls.retrySpotRanks, 1);
        expect(controller.futuresRankFailed, isFalse);
        expect(controller.spotRankFailed, isFalse);
        expect(_symbols(controller.hotContractSymbols), ['eth']);
        expect(controller.hotSymbols, isNull);
        expect(harness.dataUpdates, 1);
        expect(harness.optionalUpdates, 0);
      });
    });

    test('只带回现货热门时只清现货失败标记，合约失败标记保留', () {
      final harness = _Harness();
      final controller = harness.controller
        ..spotRankFailed = true
        ..futuresRankFailed = true;

      harness.showRanks(hot: [_row('btc')]);

      expect(controller.spotRankFailed, isFalse);
      expect(controller.futuresRankFailed, isTrue);
      expect(_symbols(controller.hotSymbols), ['btc']);
      expect(controller.hotContractSymbols, isNull);
      expect(controller.isDataReady, isTrue);
      expect(harness.dataUpdates, 1);
      expect(harness.optionalUpdates, 0);
    });

    test('只带回合约热门时只清合约失败标记，现货失败标记保留', () {
      final harness = _Harness();
      final controller = harness.controller
        ..spotRankFailed = true
        ..futuresRankFailed = true;

      harness.showRanks(hotFutures: [_row('eth')]);

      expect(controller.futuresRankFailed, isFalse);
      expect(controller.spotRankFailed, isTrue);
      expect(_symbols(controller.hotContractSymbols), ['eth']);
      expect(controller.hotSymbols, isNull);
      expect(harness.dataUpdates, 1);
    });

    test('现货榜成功后再失败，重新按第一次退避重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        harness.controller.didFailHomeSpotRanks();
        harness.showRanks(hot: [_row('btc')], hotFutures: [_row('eth')]);
        // 热门被这次空快照清掉后，下一次失败才应该重新计次。
        harness.showRanks();
        harness.controller.didFailHomeSpotRanks();

        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.controller.spotRankFailed, isFalse);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.controller.futuresRankFailed, isFalse);
      });
    });

    test('合约榜成功后再失败，重新按第一次退避重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        harness.controller.didFailHomeFuturesRanks();
        harness.showRanks(hot: [_row('btc')], hotFutures: [_row('eth')]);
        harness.showRanks();
        harness.controller.didFailHomeFuturesRanks();

        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.retryFuturesRanks, 0);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.retryFuturesRanks, 1);
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.controller.futuresRankFailed, isFalse);
        expect(harness.controller.spotRankFailed, isFalse);
        expect(harness.controller.hotContractSymbols, isNull);
      });
    });
  });

  group('币币自选失败重试的边界', () {
    test('连续两次失败会换掉上一次还没执行的自选重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        controller
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites()
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();

        async.elapse(harness.retry.delays.first);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(harness.optionalUpdates, 0);
        expect(harness.dataUpdates, 0);

        async.elapse(harness.retry.delays[1] - harness.retry.delays.first);
        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(controller.spotFavoriteSettled, isFalse);
        expect(controller.futureFavoriteSettled, isFalse);
        expect(controller.spotOptionListData, isEmpty);
        expect(controller.futureOptionListData, isEmpty);
      });
    });

    test('现货自选成功后再失败，重新按第一次退避重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        controller.didFailHomeSpotFavorites();
        controller.didReceiveHomeSpotFavorites(
          const <MSXSpotQuotaListModel>[],
          true,
        );
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.spotFavoriteSettled, isTrue);

        controller.didFailHomeSpotFavorites();
        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.reloadSpotFavorites, 0);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.spotOptionListData, isEmpty);
        expect(controller.futureFavoriteFailed, isFalse);
      });
    });

    test('合约自选成功后再失败，重新按第一次退避重试', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        controller.didFailHomeFutureFavorites();
        controller.didReceiveHomeFutureFavorites(
          const <MSXFuturesQuotaListBean>[],
          true,
        );

        controller.didFailHomeFutureFavorites();
        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.reloadFuturesFavorites, 0);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(controller.futureFavoriteSettled, isTrue);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.addFutureToOptionalSymbolList, isEmpty);
      });
    });

    test('只收到现货自选时只清现货失败，合约失败标记和勾选都保留', () {
      final harness = _Harness();
      final controller = harness.controller
        ..spotFavoriteFailed = true
        ..futureFavoriteFailed = true;
      controller.addFutureToOptionalSymbolList.add('keep-future');

      controller.didReceiveHomeSpotFavorites(
        [MSXSpotQuotaListModel(symbol: 'btc_usdt'), MSXSpotQuotaListModel()],
        true,
      );

      expect(controller.spotFavoriteFailed, isFalse);
      expect(controller.futureFavoriteFailed, isTrue);
      expect(controller.spotFavoriteSettled, isTrue);
      expect(controller.futureFavoriteSettled, isFalse);
      expect(controller.addToOptionalSymbolList, ['btc_usdt', '']);
      expect(controller.addFutureToOptionalSymbolList, ['keep-future']);
      expect(controller.isSpotOptionalEmpty, isTrue);
      expect(controller.isDataReady, isFalse);
      expect(harness.optionalUpdates, 1);
      expect(harness.dataUpdates, 0);
    });

    test('只收到合约自选时只清合约失败，现货失败标记和勾选都保留', () {
      final harness = _Harness();
      final controller = harness.controller
        ..spotFavoriteFailed = true
        ..futureFavoriteFailed = true;
      controller.addToOptionalSymbolList.add('keep-spot');

      controller.didReceiveHomeFutureFavorites(
        [_future('eth_usdt'), _future()],
        true,
      );

      expect(controller.futureFavoriteFailed, isFalse);
      expect(controller.spotFavoriteFailed, isTrue);
      expect(controller.futureFavoriteSettled, isTrue);
      expect(controller.spotFavoriteSettled, isFalse);
      expect(controller.addFutureToOptionalSymbolList, ['eth_usdt', '']);
      expect(controller.addToOptionalSymbolList, ['keep-spot']);
      expect(controller.isFutureOptionalEmpty, isTrue);
      expect(harness.optionalUpdates, 1);
      expect(harness.dataUpdates, 0);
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
}

MSXHomeListWidgetModel _row(String symbol) {
  return MSXHomeListWidgetModel(symbol: symbol);
}

List<String?> _symbols(List<MSXHomeListWidgetModel>? rows) {
  return rows?.map((row) => row.symbol).toList() ?? const <String?>[];
}

MSXFuturesQuotaListBean _future([String? symbol]) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    deliveryDate: 0,
    labels: const [],
  );
}
