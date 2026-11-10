import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  group('币币榜单和自选离开首页后的重试', () {
    test('不在首页时合约榜和两边自选到点不重拉，次数用完才失败', () {
      final harness = _Harness();
      harness.run((async) {
        final controller = harness.controller;
        for (final delay in harness.retry.delays) {
          controller
            ..didFailHomeFuturesRanks()
            ..didFailHomeSpotFavorites()
            ..didFailHomeFutureFavorites();
          expect(controller.futuresRankFailed, isFalse);
          expect(controller.spotFavoriteFailed, isFalse);
          expect(controller.futureFavoriteFailed, isFalse);
          async.elapse(delay);
        }

        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(harness.dataUpdates, 0);
        expect(harness.optionalUpdates, 0);
        expect(controller.spotRankFailed, isFalse);

        controller
          ..didFailHomeFuturesRanks()
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();
        expect(controller.futuresRankFailed, isTrue);
        expect(controller.spotFavoriteFailed, isTrue);
        expect(controller.futureFavoriteFailed, isTrue);
        expect(controller.spotRankFailed, isFalse);
        expect(harness.dataUpdates, 1);
        expect(harness.optionalUpdates, 2);

        async.elapse(const Duration(minutes: 1));
        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
      });
    });

    test('离开首页会取消待执行的重试，回来后按第一次退避重新计算', () {
      final harness = _Harness();
      harness.run((async) {
        final controller = harness.controller;
        final generation = harness.follow();
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks()
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();

        controller.endTopMarketFollow(generation);
        async.elapse(const Duration(minutes: 1));

        expect(harness.calls.stopFollow, 1);
        expect(harness.calls.stopRwa, 1);
        expect(controller.hasStartTicker, isFalse);
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.futureFavoriteFailed, isFalse);

        harness.follow();
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFutureFavorites();
        async.elapse(
            harness.retry.delays.first - const Duration(milliseconds: 1));
        expect(harness.calls.retrySpotRanks, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        async.elapse(const Duration(milliseconds: 1));

        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(harness.dataUpdates, 0);
        expect(harness.optionalUpdates, 0);
      });
    });

    test('重复进入首页会换代但不重开订阅，旧停止不能取消重试', () {
      final harness = _Harness();
      harness.run((async) {
        final controller = harness.controller;
        final generation = harness.follow();
        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeSpotFavorites();

        // 新一代只占住订阅，不重置已经安排的静默重试。
        final again = controller.beginTopMarketFollow();
        expect(again, isNot(generation));
        expect(harness.calls.startFollow, 0);
        expect(harness.calls.startRwa, 0);
        expect(controller.hasStartTicker, isTrue);

        controller.endTopMarketFollow(generation);
        expect(controller.hasStartTicker, isTrue);
        expect(harness.calls.stopFollow, 0);
        expect(harness.calls.stopRwa, 0);

        async.elapse(harness.retry.delays.first);
        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.retryFuturesRanks, 0);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.spotFavoriteFailed, isFalse);
      });
    });
  });

  group('币币榜单和自选互不影响', () {
    test('现货自选已在时，合约自选失败重试不改现货列表和勾选', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        final spot = [
          MSXSpotQuotaListModel(symbol: 'btc_usdt'),
          MSXSpotQuotaListModel(symbol: 'eth_usdt'),
        ];
        controller.addToOptionalSymbolList.addAll(['keep-a', 'keep-b']);
        controller.didReceiveHomeSpotFavorites(spot, false);
        final optionalUpdates = harness.optionalUpdates;

        controller.didFailHomeFutureFavorites();
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(harness.calls.reloadSpotFavorites, 0);
        expect(identical(controller.spotOptionListData, spot), isTrue);
        expect(controller.addToOptionalSymbolList, ['keep-a', 'keep-b']);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.spotFavoriteSettled, isTrue);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(controller.futureFavoriteSettled, isFalse);
        expect(controller.futureOptionListData, isEmpty);
        expect(harness.optionalUpdates, optionalUpdates);
        expect(harness.dataUpdates, 0);
      });
    });

    test('合约自选已在时，现货自选失败重试不改合约列表和勾选', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        final futures = [_future('btc_usdt'), _future('eth_usdt')];
        controller.addFutureToOptionalSymbolList.add('keep-future');
        controller.didReceiveHomeFutureFavorites(futures, false);
        final optionalUpdates = harness.optionalUpdates;

        controller.didFailHomeSpotFavorites();
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.reloadFuturesFavorites, 0);
        expect(identical(controller.futureOptionListData, futures), isTrue);
        expect(controller.addFutureToOptionalSymbolList, ['keep-future']);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(controller.futureFavoriteSettled, isTrue);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.spotFavoriteSettled, isFalse);
        expect(controller.spotOptionListData, isEmpty);
        expect(harness.optionalUpdates, optionalUpdates);
        expect(controller.isDataReady, isFalse);
      });
    });

    test('榜单失败重试不改自选列表、勾选和失败标记', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        final spot = [MSXSpotQuotaListModel(symbol: 'btc_usdt')];
        final futures = [_future('eth_usdt')];
        controller.didReceiveHomeSpotFavorites(spot, true);
        controller.didReceiveHomeFutureFavorites(futures, true);
        final optionalUpdates = harness.optionalUpdates;
        final spotSelection =
            List<String>.of(controller.addToOptionalSymbolList);
        final futuresSelection = List<String>.of(
          controller.addFutureToOptionalSymbolList,
        );

        controller
          ..didFailHomeSpotRanks()
          ..didFailHomeFuturesRanks();
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.retrySpotRanks, 1);
        expect(harness.calls.retryFuturesRanks, 1);
        expect(identical(controller.spotOptionListData, spot), isTrue);
        expect(identical(controller.futureOptionListData, futures), isTrue);
        expect(controller.addToOptionalSymbolList, spotSelection);
        expect(controller.addFutureToOptionalSymbolList, futuresSelection);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(harness.optionalUpdates, optionalUpdates);
        expect(harness.dataUpdates, 0);
      });
    });

    test('自选失败重试不改榜单列表、就绪状态和失败标记', () {
      final harness = _Harness();
      harness.run((async) {
        harness.follow();
        final controller = harness.controller;
        final hot = [_row('btc')];
        final up = [_row('eth')];
        final down = [_row('sol')];
        final newest = [_row('xrp')];
        harness.showRanks(
          hot: hot,
          up: up,
          down: down,
          newest: newest,
          hotFutures: [_row('btc-f')],
          upFutures: [_row('eth-f')],
          downFutures: [_row('sol-f')],
          newestFutures: [_row('xrp-f')],
        );
        final dataUpdates = harness.dataUpdates;

        controller
          ..didFailHomeSpotFavorites()
          ..didFailHomeFutureFavorites();
        async.elapse(harness.retry.delays.first);

        expect(harness.calls.reloadSpotFavorites, 1);
        expect(harness.calls.reloadFuturesFavorites, 1);
        expect(harness.calls.retrySpotRanks, 0);
        expect(identical(controller.hotSymbols, hot), isTrue);
        expect(identical(controller.increaseSymbols, up), isTrue);
        expect(identical(controller.decreaseSymbols, down), isTrue);
        expect(identical(controller.newSymbols, newest), isTrue);
        expect(_symbols(controller.hotContractSymbols), ['btc-f']);
        expect(_symbols(controller.increaseContractSymbols), ['eth-f']);
        expect(_symbols(controller.decreaseContractSymbols), ['sol-f']);
        expect(_symbols(controller.newContractSymbols), ['xrp-f']);
        expect(controller.spotRankFailed, isFalse);
        expect(controller.futuresRankFailed, isFalse);
        expect(controller.isDataReady, isTrue);
        expect(controller.spotFavoriteFailed, isFalse);
        expect(controller.futureFavoriteFailed, isFalse);
        expect(harness.dataUpdates, dataUpdates);
      });
    });

    test('空推荐写入勾选后，再收到已有自选不改勾选，两边互不影响', () {
      final harness = _Harness();
      final controller = harness.controller;

      controller.didReceiveHomeSpotFavorites(
        [MSXSpotQuotaListModel(symbol: 'sol_usdt'), MSXSpotQuotaListModel()],
        true,
      );
      expect(controller.addToOptionalSymbolList, ['sol_usdt', '']);
      expect(controller.addFutureToOptionalSymbolList, isEmpty);
      expect(controller.isSpotOptionalEmpty, isTrue);
      expect(harness.optionalUpdates, 1);

      controller.didReceiveHomeSpotFavorites(
        [MSXSpotQuotaListModel(symbol: 'btc_usdt')],
        false,
      );
      expect(controller.addToOptionalSymbolList, ['sol_usdt', '']);
      expect(controller.isSpotOptionalEmpty, isFalse);
      expect(controller.spotOptionListData.single.symbol, 'btc_usdt');
      expect(controller.spotFavoriteFailed, isFalse);

      controller.didReceiveHomeFutureFavorites(
        [_future('xrp_usdt'), _future()],
        true,
      );
      expect(controller.addFutureToOptionalSymbolList, ['xrp_usdt', '']);
      expect(controller.addToOptionalSymbolList, ['sol_usdt', '']);
      expect(controller.isFutureOptionalEmpty, isTrue);

      controller.didReceiveHomeFutureFavorites([_future('eth_usdt')], false);
      expect(controller.addFutureToOptionalSymbolList, ['xrp_usdt', '']);
      expect(controller.addToOptionalSymbolList, ['sol_usdt', '']);
      expect(controller.futureOptionListData.single.symbol, 'eth_usdt');
      expect(controller.isDataReady, isFalse);
      expect(harness.dataUpdates, 0);
      expect(harness.optionalUpdates, 4);
    });

    test('空榜也会清掉对应失败标记，并视为榜单已经返回', () {
      final harness = _Harness();
      final controller = harness.controller
        ..spotRankFailed = true
        ..futuresRankFailed = true;
      const empty = <MSXHomeListWidgetModel>[];

      harness.showRanks(
        hot: empty,
        up: empty,
        down: empty,
        newest: empty,
        hotFutures: empty,
        upFutures: empty,
        downFutures: empty,
        newestFutures: empty,
      );

      expect(controller.spotRankFailed, isFalse);
      expect(controller.futuresRankFailed, isFalse);
      expect(controller.hotSymbols, isEmpty);
      expect(controller.increaseSymbols, isEmpty);
      expect(controller.decreaseSymbols, isEmpty);
      expect(controller.newSymbols, isEmpty);
      expect(controller.hotContractSymbols, isEmpty);
      expect(controller.increaseContractSymbols, isEmpty);
      expect(controller.decreaseContractSymbols, isEmpty);
      expect(controller.newContractSymbols, isEmpty);
      expect(controller.isDataReady, isTrue);
      expect(harness.dataUpdates, 1);
      expect(harness.optionalUpdates, 0);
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
