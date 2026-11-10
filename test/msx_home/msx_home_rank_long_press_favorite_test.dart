import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_quota/msx_widgets/msx_edit_optional_page.dart';

void main() {
  test('自选页不提供添加，其他页按是否已收藏决定', () {
    final harness = _Harness()..marks.add('spot:btc_usdt');
    expect(
      harness.controller.longPressOffersAdd(
        isOptionalTab: true,
        symbol: 'eth_usdt',
        isFuture: false,
      ),
      isFalse,
    );
    expect(
      harness.controller.longPressOffersAdd(
        isOptionalTab: false,
        symbol: 'btc_usdt',
        isFuture: false,
      ),
      isFalse,
    );
    expect(
      harness.controller.longPressOffersAdd(
        isOptionalTab: false,
        symbol: 'eth_usdt',
        isFuture: true,
        market: MSXHomeRankingMarket.rwaSpot,
      ),
      isTrue,
    );
  });
  testWidgets('置顶打到对应市场，失败只记录不抛出', (tester) async {
    final context = await _context(tester);
    final harness = _Harness()..pinFails = true;
    for (final market in MSXHomeRankingMarket.values) {
      harness.controller.applyLongPressMenu(
        context: context,
        symbol: 'btc_usdt',
        isFuture: false,
        market: market,
        menuResult: {
          'item': ['btc_usdt', 1, false]
        },
      );
    }
    await tester.pump();
    expect(harness.pins, [
      'spot:btc_usdt',
      'futures:btc_usdt',
      'rwaSpot:btc_usdt',
      'rwaFutures:btc_usdt',
    ]);
    expect(harness.toasts, isEmpty);
    expect(harness.events, isEmpty);
  });
  testWidgets('编辑自选按市场打开对应页，未知选项不操作', (tester) async {
    final context = await _context(tester);
    final harness = _Harness();
    final indexes = <MSXHomeRankingMarket, int>{
      MSXHomeRankingMarket.spot: MSXEditOptionalTabIndex.spot,
      MSXHomeRankingMarket.futures: MSXEditOptionalTabIndex.futures,
      MSXHomeRankingMarket.rwaSpot: MSXEditOptionalTabIndex.rwaSpot,
      MSXHomeRankingMarket.rwaFutures: MSXEditOptionalTabIndex.rwaFutures,
    };
    for (final entry in indexes.entries) {
      harness.controller.applyLongPressMenu(
        context: context,
        symbol: 'btc_usdt',
        isFuture: false,
        market: entry.key,
        menuResult: {
          'item': ['btc_usdt', 3, false]
        },
      );
    }
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: false,
      menuResult: {
        'item': ['btc_usdt', 9, true]
      },
    );
    expect(harness.edits, indexes.values.toList());
    expect(harness.changes, isEmpty);
  });
  testWidgets('已登录时添加合约自选先等合约开通，未开通不发请求', (tester) async {
    final context = await _context(tester);
    final harness = _Harness()..loggedIn = true;
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: true,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
      contractType: 'perpetual',
      cnName: '比特币',
      enName: 'BTC',
    );
    await tester.pump();
    expect(harness.gateCalls, 1);
    expect(harness.changes, isEmpty);
    expect(harness.toasts, isEmpty);
    harness.openFutures = true;
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: true,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
      contractType: 'perpetual',
      cnName: '比特币',
      enName: 'BTC',
    );
    await tester.pump();
    expect(harness.changes.single, 'futures:btc_usdt:true:perpetual:比特币:BTC');
    expect(harness.toasts, [true]);
    expect(harness.events, ['futureList']);
  });

  testWidgets('未登录或退出登录后添加合约自选直接请求，取消收藏不检查开通', (tester) async {
    final context = await _context(tester);
    final harness = _Harness()..loggedIn = true;
    harness.loggedIn = false;
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: true,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
    );
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: true,
      menuResult: {
        'item': ['btc_usdt', 0, false]
      },
    );
    harness.loggedIn = true;
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'eth_usdt',
      isFuture: false,
      menuResult: {
        'item': ['eth_usdt', 0, true]
      },
    );
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'aapl_usdt',
      isFuture: true,
      market: MSXHomeRankingMarket.rwaFutures,
      menuResult: {
        'item': ['aapl_usdt', 0, true]
      },
    );
    await tester.pump();
    expect(harness.gateCalls, 0);
    expect(harness.changes, [
      'futures:btc_usdt:true:::',
      'futures:btc_usdt:false:::',
      'spot:eth_usdt:true:::',
      'rwaFutures:aapl_usdt:true:::',
    ]);
    expect(harness.events, ['futureList', 'futureList', 'spotList']);
  });

  testWidgets('收藏失败不提示成功，也不发币币收藏事件', (tester) async {
    final context = await _context(tester);
    final harness = _Harness()..changeFails = true;
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'btc_usdt',
      isFuture: false,
      menuResult: {
        'item': ['btc_usdt', 0, true]
      },
    );
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'aapl_usdt',
      isFuture: false,
      market: MSXHomeRankingMarket.rwaSpot,
      menuResult: {
        'item': ['aapl_usdt', 0, false]
      },
    );
    await tester.pump();
    expect(harness.changes,
        ['spot:btc_usdt:true:::', 'rwaSpot:aapl_usdt:false:::']);
    expect(harness.toasts, isEmpty);
    expect(harness.events, isEmpty);
  });

  testWidgets('RWA 收藏成功不发币币收藏事件', (tester) async {
    final context = await _context(tester);
    final harness = _Harness();
    harness.controller.applyLongPressMenu(
      context: context,
      symbol: 'aapl_usdt',
      isFuture: false,
      market: MSXHomeRankingMarket.rwaSpot,
      menuResult: {
        'item': ['aapl_usdt', 0, true]
      },
    );
    await tester.pump();
    expect(harness.toasts, [true]);
    expect(harness.events, isEmpty);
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
  final marks = <String>{};
  final changes = <String>[];
  final pins = <String>[];
  final edits = <int>[];
  final toasts = <bool>[];
  final events = <String>[];
  var loggedIn = false;
  var openFutures = false;
  var changeFails = false;
  var pinFails = false;
  var gateCalls = 0;
  late final MSXMarketRankingListController controller;
  late final Stream<MSXCollectEvent> _stream;

  _Harness() {
    _stream = eventBus.on<MSXCollectEvent>();
    _stream.listen((event) => events.add(event.page ?? ''));
    controller = MSXMarketRankingListController.forTest(
      actions: _actions,
      isLoggedIn: () => loggedIn,
      ensureFuturesOpened: (_, doNext) {
        gateCalls += 1;
        if (openFutures) {
          doNext();
        }
      },
      showFavoriteResult: (_, {required add}) => toasts.add(add),
      openEditOptional: (_, index) => edits.add(index),
      favoriteGateway: MSXHomeRankFavoriteGateway(
        isFavorite: (market, symbol) =>
            marks.contains('${market.name}:$symbol'),
        changeFavorite: ({
          required symbol,
          required add,
          required market,
          contractType,
          cnName,
          enName,
        }) async {
          changes.add(
            '${market.name}:$symbol:$add:${contractType ?? ''}:${cnName ?? ''}:${enName ?? ''}',
          );
          if (changeFails) {
            throw StateError('favorite failed');
          }
        },
        pinFavorite: ({required symbol, required market}) async {
          pins.add('${market.name}:$symbol');
          if (pinFails) {
            throw StateError('pin failed');
          }
        },
      ),
    );
  }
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
