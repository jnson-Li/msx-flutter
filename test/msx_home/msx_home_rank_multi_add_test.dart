import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

void main() {
  test('空态勾选再次点击会取消，空交易对不处理', () {
    final selected = <String>['btc_usdt'];
    msxToggleHomeOptionalSymbol(selected, 'btc_usdt');
    msxToggleHomeOptionalSymbol(selected, 'eth_usdt');
    msxToggleHomeOptionalSymbol(selected, 'eth_usdt');
    msxToggleHomeOptionalSymbol(selected, null);
    msxToggleHomeOptionalSymbol(selected, '');
    expect(selected, isEmpty);
  });

  test('一键添加按页签提交币币或 RWA，股票和链上暂不提交', () async {
    final coin = <String>[];
    final rwa = <String>[];
    var dismisses = 0;
    final controller = _controller(
      coin: coin,
      rwa: rwa,
      onDismiss: () => dismisses++,
    );
    var updates = 0;
    controller.addListenerId(
      MSXMarketRankingListController.multiAddButtonStatusUpdate,
      () => updates++,
    );
    controller.addToOptionalSymbolList.addAll(['btc_usdt', 'btc_usdt']);
    controller.addFutureToOptionalSymbolList.add('eth_usdt');
    controller.addStockToOptionalSymbolList.add('aapl');
    controller.addRwaSpotToOptionalSymbolList.addAll(['jpm_usdt', 'gs_usdt']);
    controller.addRwaFutureToOptionalSymbolList.add('aapl_usdt');

    controller.multiAddFavorite(0);
    controller.multiAddFavorite(1);
    controller.multiAddFavorite(2);
    controller.multiAddFavorite(3);
    controller.multiAddFavorite(9);
    expect(coin, ['spot:btc_usdt,btc_usdt', 'futures:eth_usdt']);
    expect(rwa, isEmpty);
    expect(dismisses, 0);

    controller.addToOptionalSymbolList.clear();
    controller.addFutureToOptionalSymbolList.clear();
    controller.multiAddFavorite(0);
    controller.multiAddFavorite(1);
    expect(coin, ['spot:btc_usdt,btc_usdt', 'futures:eth_usdt']);

    controller.multiAddFavorite(4);
    await Future<void>.delayed(Duration.zero);
    expect(rwa, ['spot:jpm_usdt,gs_usdt']);
    expect(dismisses, 1);

    controller.addRwaSpotToOptionalSymbolList.clear();
    controller.multiAddFavorite(4);
    expect(rwa, ['spot:jpm_usdt,gs_usdt']);
    expect(dismisses, 2);

    controller.multiAddFavorite(5);
    await Future<void>.delayed(Duration.zero);
    expect(rwa, ['spot:jpm_usdt,gs_usdt', 'futures:aapl_usdt']);
    expect(dismisses, 3);

    controller.updateMultiAddButtonStatus();
    expect(updates, 1);
    expect(controller.addRwaFutureToOptionalSymbolList, ['aapl_usdt']);
  });

  test('RWA 一键添加失败后仍关闭加载，不再提交第二次', () async {
    final rwa = <String>[];
    var dismisses = 0;
    final controller = _controller(
      coin: [],
      rwa: rwa,
      onDismiss: () => dismisses++,
      failRwa: true,
    );
    controller.addRwaFutureToOptionalSymbolList.add('aapl_usdt');
    controller.multiAddFavorite(5);
    await Future<void>.delayed(Duration.zero);
    expect(rwa, ['futures:aapl_usdt']);
    expect(dismisses, 1);
    expect(controller.addRwaFutureToOptionalSymbolList, ['aapl_usdt']);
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

MSXMarketRankingListController _controller({
  required List<String> coin,
  required List<String> rwa,
  required void Function() onDismiss,
  bool failRwa = false,
}) {
  return MSXMarketRankingListController.forTest(
    actions: _actions,
    dismissLoading: onDismiss,
    multiAddCoin: (symbols, futures) {
      coin.add('${futures ? 'futures' : 'spot'}:${symbols.join(',')}');
    },
    addRwaBatch: (symbols, {required futures}) async {
      rwa.add('${futures ? 'futures' : 'spot'}:${symbols.join(',')}');
      if (failRwa) {
        throw StateError('rwa batch failed');
      }
    },
  );
}
