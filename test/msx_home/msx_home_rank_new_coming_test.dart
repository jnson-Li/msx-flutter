import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';

void main() {
  test('新币列表缺失、为空或都不是即将上线时不展示', () {
    final controller = _controller();
    expect(controller.hasNewComing(), isFalse);

    controller
      ..newSymbols = const <MSXHomeListWidgetModel>[]
      ..newRwaSpotSymbols = const <MSXHomeListWidgetModel>[];
    expect(controller.hasNewComing(), isFalse);

    controller
      ..newSymbols = [_row(), _row(upcoming: false)]
      ..newRwaSpotSymbols = [_row(upcoming: false, listing: true)];
    expect(controller.hasNewComing(), isFalse);
  });

  test('现货或 RWA 现货任一即将上线就展示', () {
    final controller = _controller();
    controller.newSymbols = [
      _row(upcoming: false),
      _row(upcoming: true, listing: true),
    ];
    expect(controller.hasNewComing(), isTrue);

    controller
      ..newSymbols = [_row(upcoming: false)]
      ..newRwaSpotSymbols = [_row(), _row(upcoming: true)];
    expect(controller.hasNewComing(), isTrue);

    controller
      ..newSymbols = [_row(upcoming: true)]
      ..newRwaSpotSymbols = [_row(upcoming: true)];
    expect(controller.hasNewComing(), isTrue);
  });

  test('合约新币、热门和集合竞价本身不算即将上线，标记随列表变化', () {
    final controller = _controller();
    controller
      ..newSymbols = [_row(upcoming: false)]
      ..newRwaSpotSymbols = [_row(upcoming: false, listing: true)]
      ..newContractSymbols = [_row(upcoming: true)]
      ..newRwaFuturesSymbols = [_row(upcoming: true)]
      ..hotSymbols = [_row(upcoming: true)]
      ..increaseSymbols = [_row(upcoming: true)]
      ..decreaseSymbols = [_row(upcoming: true)]
      ..hotRwaSpotSymbols = [_row(upcoming: true)]
      ..increaseRwaSpotSymbols = [_row(upcoming: true)]
      ..decreaseRwaSpotSymbols = [_row(upcoming: true)]
      ..hotRwaFuturesSymbols = [_row(upcoming: true)];
    expect(controller.hasNewComing(), isFalse);

    controller.newRwaSpotSymbols = [_row(upcoming: true)];
    expect(controller.hasNewComing(), isTrue);
    controller.newRwaSpotSymbols = [_row(upcoming: false)];
    expect(controller.hasNewComing(), isFalse);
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

MSXMarketRankingListController _controller() {
  return MSXMarketRankingListController.forTest(actions: _actions);
}

MSXHomeListWidgetModel _row({bool? upcoming, bool? listing}) {
  return MSXHomeListWidgetModel(isUpcoming: upcoming, isListing: listing);
}
