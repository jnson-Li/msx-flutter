import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  test('空推荐去掉空交易对后全选，相同名单保留用户取消的勾选', () {
    final harness = _Harness();
    harness.receiveSpot(
      [_spot('btc_usdt'), _spot(null), _spot('')],
      true,
    );
    harness.receiveFutures(
      [_future('eth_usdt'), _future(null), _future('')],
      true,
    );

    expect(harness.controller.addRwaSpotToOptionalSymbolList, ['btc_usdt']);
    expect(harness.controller.addRwaFutureToOptionalSymbolList, ['eth_usdt']);
    expect(harness.controller.isRwaSpotOptionalEmpty, isTrue);
    expect(harness.controller.isRwaFutureOptionalEmpty, isTrue);
    expect(harness.controller.rwaSpotFavoriteReady, isTrue);
    expect(harness.controller.rwaFutureFavoriteReady, isTrue);
    expect(harness.optionalUpdates, 2);
    expect(harness.dataUpdates, 0);

    harness.controller.addRwaSpotToOptionalSymbolList.clear();
    harness.controller.addRwaFutureToOptionalSymbolList.clear();
    harness.receiveSpot(
      [_spot('btc_usdt'), _spot(''), _spot(null)],
      true,
    );
    harness.receiveFutures([_future('eth_usdt')], true);

    expect(harness.controller.addRwaSpotToOptionalSymbolList, isEmpty);
    expect(harness.controller.addRwaFutureToOptionalSymbolList, isEmpty);
    expect(harness.controller.rwaSpotOptionListData.last.symbol, isNull);
    expect(harness.optionalUpdates, 4);
  });

  test('名单顺序、数量或重复次数变了才重新全选', () {
    final harness = _Harness();
    harness.receiveSpot([_spot('btc_usdt'), _spot('eth_usdt')], true);
    harness.receiveFutures([_future('btc_usdt'), _future('btc_usdt')], true);
    harness.controller.addRwaSpotToOptionalSymbolList.remove('eth_usdt');
    harness.controller.addRwaFutureToOptionalSymbolList.remove('btc_usdt');

    harness.receiveSpot([_spot('eth_usdt'), _spot('btc_usdt')], true);
    harness.receiveFutures([_future('btc_usdt')], true);

    expect(
      harness.controller.addRwaSpotToOptionalSymbolList,
      ['eth_usdt', 'btc_usdt'],
    );
    expect(harness.controller.addRwaFutureToOptionalSymbolList, ['btc_usdt']);

    harness.controller.addRwaFutureToOptionalSymbolList.clear();
    harness.receiveFutures([_future('btc_usdt')], true);
    expect(harness.controller.addRwaFutureToOptionalSymbolList, isEmpty);

    harness.controller.addRwaSpotToOptionalSymbolList.remove('btc_usdt');
    harness.receiveSpot(
      [_spot('eth_usdt'), _spot(''), _spot('btc_usdt')],
      true,
    );
    expect(harness.controller.addRwaSpotToOptionalSymbolList, ['eth_usdt']);

    harness.receiveSpot(
        [_spot('eth_usdt'), _spot('btc_usdt'), _spot('sol_usdt')], true);
    expect(
      harness.controller.addRwaSpotToOptionalSymbolList,
      ['eth_usdt', 'btc_usdt', 'sol_usdt'],
    );
  });

  test('已有自选会清空勾选，两边互不影响，并清掉失败态', () {
    final harness = _Harness();
    harness.controller
      ..addRwaSpotToOptionalSymbolList.addAll(['keep-spot', ' '])
      ..addRwaFutureToOptionalSymbolList.add('keep-future')
      ..rwaSpotFavoriteFailed = true
      ..rwaFutureFavoriteFailed = true;

    harness.receiveSpot([_spot('btc_usdt')], false);
    expect(harness.controller.addRwaSpotToOptionalSymbolList, isEmpty);
    expect(
        harness.controller.addRwaFutureToOptionalSymbolList, ['keep-future']);
    expect(harness.controller.isRwaSpotOptionalEmpty, isFalse);
    expect(harness.controller.rwaSpotFavoriteFailed, isFalse);
    expect(harness.controller.rwaFutureFavoriteFailed, isTrue);
    expect(harness.controller.rwaSpotOptionListData.single.symbol, 'btc_usdt');

    harness.receiveFutures(const <MSXFuturesQuotaListBean>[], false);
    expect(harness.controller.addRwaFutureToOptionalSymbolList, isEmpty);
    expect(harness.controller.addRwaSpotToOptionalSymbolList, isEmpty);
    expect(harness.controller.isRwaFutureOptionalEmpty, isFalse);
    expect(harness.controller.rwaFutureFavoriteFailed, isFalse);
    expect(harness.controller.rwaFutureOptionListData, isEmpty);
  });

  test('空格交易对会保留，空推荐再变回相同名单时不补回已取消的勾选', () {
    final harness = _Harness();
    harness.receiveSpot([_spot(' '), _spot('btc_usdt')], true);
    expect(
        harness.controller.addRwaSpotToOptionalSymbolList, [' ', 'btc_usdt']);

    harness.controller.addRwaSpotToOptionalSymbolList.remove(' ');
    harness.receiveSpot([_spot('btc_usdt'), _spot(' ')], true);
    expect(
        harness.controller.addRwaSpotToOptionalSymbolList, ['btc_usdt', ' ']);

    harness.controller.addRwaSpotToOptionalSymbolList.remove(' ');
    harness.receiveSpot([_spot('btc_usdt'), _spot(''), _spot(' ')], true);
    expect(harness.controller.addRwaSpotToOptionalSymbolList, ['btc_usdt']);
  });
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

class _Harness {
  _Harness() {
    controller = MSXMarketRankingListController.forTest(actions: _actions);
    controller.addListenerId(
      MSXMarketRankingListController.rankingListDataUpdate,
      () => dataUpdates++,
    );
    controller.addListenerId(
      MSXMarketRankingListController.rankingListOptionalDataUpdate,
      () => optionalUpdates++,
    );
  }

  late final MSXMarketRankingListController controller;
  int dataUpdates = 0;
  int optionalUpdates = 0;

  void receiveSpot(List<MSXSpotQuotaListModel> list, bool empty) {
    controller.didReceiveRwaSpotFavorites(list, empty);
  }

  void receiveFutures(List<MSXFuturesQuotaListBean> list, bool empty) {
    controller.didReceiveRwaFuturesFavorites(list, empty);
  }
}

MSXSpotQuotaListModel _spot(String? symbol) {
  return MSXSpotQuotaListModel(symbol: symbol);
}

MSXFuturesQuotaListBean _future(String? symbol) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    deliveryDate: 0,
    labels: const <String>[],
  );
}
