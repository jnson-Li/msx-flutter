import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';

void main() {
  testWidgets('长按菜单按选项添加或取消，空交易对和关闭菜单不操作', (tester) async {
    final context = await _context(tester);
    final changes = <String>[];
    final toasts = <bool>[];
    final controller = MSXMarketRankingListController.forTest(
      actions: _actions,
      favoriteGateway: _gateway({'spot:btc_usdt'}, changes),
      showFavoriteResult: (_, {required add}) => toasts.add(add),
    );
    controller.applyLongPressMenu(
      context: context,
      symbol: '',
      isFuture: false,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
    );
    controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: false,
    );
    controller.applyLongPressMenu(
      context: context,
      symbol: 'ignored',
      isFuture: false,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
    );
    controller.applyLongPressMenu(
      context: context,
      symbol: 'eth_usdt',
      isFuture: true,
      menuResult: {
        'item': ['eth_usdt', 2, true]
      },
    );
    await tester.pump();
    expect(changes, ['spot:btc_usdt:true', 'futures:eth_usdt:false']);
    expect(toasts, [true, false]);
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

MSXHomeRankFavoriteGateway _gateway(Set<String> marks, List<String> changes) {
  return MSXHomeRankFavoriteGateway(
    isFavorite: (market, symbol) => marks.contains('${market.name}:$symbol'),
    changeFavorite: ({
      required symbol,
      required add,
      required market,
      contractType,
      cnName,
      enName,
    }) async {
      changes.add('${market.name}:$symbol:$add');
    },
    pinFavorite: ({required symbol, required market}) async {},
  );
}

Future<BuildContext> _context(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (current) {
      context = current;
      return const SizedBox.shrink();
    }),
  ));
  return context;
}
