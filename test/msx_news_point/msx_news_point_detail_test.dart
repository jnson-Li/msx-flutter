import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_widget/msx_favorite_button.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_detail_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_watch_controller.dart';
import 'package:msx/msx_news_point/views/msx_news_point_detail_page.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_immersive_scaffold.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_related_symbols.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'news_point_test_utils.dart';

/// 内存自选存储：可模拟提交失败与延迟，默认对应美股现货自选
class FakeWatchStore implements MSXNewsPointWatchStore {
  List<String> stored;
  Object? error;
  Object? listError;
  Completer<void>? gate;
  int notifyCount = 0;
  int listCount = 0;

  /// 默认对应美股现货；测试不同类型时显式传入
  @override
  final MSXNewsPointCoinType coinType;

  @override
  String get eventPage {
    switch (coinType) {
      case MSXNewsPointCoinType.usStockSpot:
        return 'rwaSpotList';
      case MSXNewsPointCoinType.usStockFutures:
        return 'rwaFuturesList';
      case MSXNewsPointCoinType.cryptoSpot:
        return 'spotList';
      case MSXNewsPointCoinType.cryptoFutures:
        return 'futureList';
    }
  }

  FakeWatchStore([
    List<String>? initial,
    this.coinType = MSXNewsPointCoinType.usStockSpot,
  ]) : stored = initial ?? [];

  @override
  Future<List<String>> symbols() async {
    listCount++;
    if (listError != null) throw listError!;
    return List.of(stored);
  }

  @override
  Future<void> add(String symbol) async {
    await gate?.future;
    if (error != null) throw error!;
    stored.add(symbol);
  }

  @override
  Future<void> remove(String symbol) async {
    await gate?.future;
    if (error != null) throw error!;
    stored.remove(symbol);
  }

  @override
  void notifyChanged() => notifyCount++;
}

Map<String, dynamic> _detailJson({
  bool extras = true,
  String style = 'standard',
  String? cover,
  List<Map<String, dynamic>>? coins,
}) =>
    {
      'id': 2002,
      'title': [
        {
          'lang_key': 'en',
          'content': 'SBF Posts on X for the First Time Since March'
        }
      ],
      'content': [
        {'lang_key': 'en', 'content': '<p>Body paragraph</p>'}
      ],
      'ctime': 1,
      'publish_time': DateTime(2025, 9, 19, 14, 29).millisecondsSinceEpoch,
      'author': 'MYSTONKS Research',
      'class_name': 'Markets',
      'tags': null,
      'tag_contents': extras
          ? [
              {'tag_key': 't1', 'content': 'Fotbal'},
              {'tag_key': 't2', 'content': 'Solana'},
            ]
          : null,
      // 默认行情模式：价格与涨幅为 0，实时价格来自行情通道
      'coins': extras
          ? coins ??
              [
                {
                  'coin': 'AAPL.M-USDT',
                  'coin_name': 'Apple',
                  'coin_type': 1,
                  'current_price': 0,
                  'current_rate': 0,
                  'market_session': 'regular',
                },
              ]
          : null,
      'detail_style': style,
      if (cover != null) 'immersive_cover_url': cover,
    };

MSXNewsPointRepository _repo({
  Map<String, dynamic> Function()? detail,
  Object? relatedError,
}) =>
    MSXNewsPointRepository(
      requestExecutor: ({required path, data, apiErrorHandler}) async {
        if (path == MSXNewsPointRepository.relatedArticlesPath) {
          if (relatedError != null) throw relatedError;
          return {
            'articles': [
              {'article_id': 7, 'title': 'MYSTONKS Weekly #23'},
            ]
          };
        }
        return (detail ?? _detailJson)();
      },
    );

void main() {
  group('MSXNewsPointWatchController', () {
    late FakeWatchStore store;
    late MSXNewsPointWatchController controller;

    setUp(() async {
      // 收藏列表与 K 线页、自选列表一致为 `xxx_usdt` 写法
      store = FakeWatchStore(['nvda_usdt']);
      controller = MSXNewsPointWatchController(store: store);
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() => controller.onClose());

    test('loads watched keys normalized', () {
      // 文章接口的 `NVDA`、旧写法 `NVDA.M-USDT` 都与收藏列表的 `nvda_usdt` 匹配
      expect(controller.isWatched('NVDA', MSXNewsPointCoinType.usStockSpot),
          isTrue);
      expect(
          controller.isWatched('NVDA.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isTrue);
      expect(controller.isWatched('AAPL', MSXNewsPointCoinType.usStockSpot),
          isFalse);
    });

    test('legacy stored symbols are normalized when loading', () async {
      store.stored = ['TSLA.M-USDT', 'googl'];
      await controller.load();
      expect(controller.isWatched('TSLA', MSXNewsPointCoinType.usStockSpot),
          isTrue);
      expect(controller.isWatched('GOOGL', MSXNewsPointCoinType.usStockSpot),
          isTrue);
    });

    test('toggle updates optimistically, persists and notifies', () async {
      store.gate = Completer();
      final pending =
          controller.toggle('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot);
      expect(
          controller.isWatched('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isTrue,
          reason: '提交返回前星标已点亮');
      store.gate!.complete();
      expect(await pending, isTrue);
      // 写入与 K 线页相同的 `xxx_usdt`，不再写入 `aapl.m_usdt` / `aapl`
      expect(store.stored, contains('aapl_usdt'));
      expect(store.stored, isNot(contains('aapl.m_usdt')));
      expect(store.notifyCount, 1);

      expect(
          await controller.toggle(
              'aapl.m_usdt', MSXNewsPointCoinType.usStockSpot),
          isFalse);
      expect(
          controller.isWatched('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isFalse);
    });

    test('failure rolls back and returns null', () async {
      store.error = Exception('network');
      expect(
          await controller.toggle(
              'AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isNull);
      expect(
          controller.isWatched('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isFalse);
      expect(
          await controller.toggle(
              'NVDA.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isNull);
      expect(
          controller.isWatched('NVDA.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isTrue);
      expect(store.notifyCount, 0);
    });

    test('repeated tap while submitting is ignored', () async {
      store.gate = Completer();
      final first =
          controller.toggle('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot);
      expect(
          await controller.toggle(
              'AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isNull);
      store.gate!.complete();
      await first;
      expect(
          controller.isWatched('AAPL.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isTrue);
    });

    test('load failure preserves existing cached keys for that type', () async {
      expect(controller.isWatched('NVDA', MSXNewsPointCoinType.usStockSpot),
          isTrue);
      store.listError = Exception('network');
      await controller.load();
      // 读取异常时不覆写为空集合，保留既有缓存
      expect(controller.isWatched('NVDA', MSXNewsPointCoinType.usStockSpot),
          isTrue);

      store.listError = null;
      store.stored = ['aapl_usdt'];
      await controller.load();
      expect(controller.isWatched('NVDA', MSXNewsPointCoinType.usStockSpot),
          isFalse);
      expect(controller.isWatched('AAPL', MSXNewsPointCoinType.usStockSpot),
          isTrue);
    });

    test(
        'toggle allows concurrent operations on same symbol across different coin types',
        () async {
      final spotStore =
          FakeWatchStore(['btc_usdt'], MSXNewsPointCoinType.cryptoSpot);
      final futuresStore =
          FakeWatchStore([], MSXNewsPointCoinType.cryptoFutures);
      final dualController = MSXNewsPointWatchController(
        stores: {
          MSXNewsPointCoinType.cryptoSpot: spotStore,
          MSXNewsPointCoinType.cryptoFutures: futuresStore,
        },
      );
      dualController.onInit();
      await Future<void>.delayed(Duration.zero);

      spotStore.gate = Completer<void>();
      final spotPending =
          dualController.toggle('BTC', MSXNewsPointCoinType.cryptoSpot);
      // 相同类型的防重锁生效
      expect(
          await dualController.toggle('BTC', MSXNewsPointCoinType.cryptoSpot),
          isNull);

      // 不同类型（cryptoFutures）使用独立 pendingKey，不被 spotPending 阻塞
      futuresStore.gate = Completer<void>();
      final futuresPending =
          dualController.toggle('BTC', MSXNewsPointCoinType.cryptoFutures);
      expect(
          dualController.isWatched('BTC', MSXNewsPointCoinType.cryptoFutures),
          isTrue);

      spotStore.gate!.complete();
      futuresStore.gate!.complete();
      expect(await spotPending, isFalse);
      expect(await futuresPending, isTrue);
      dualController.onClose();
    });

    test('login, logout and other pages trigger reload', () async {
      final before = store.listCount;
      store.stored = ['tsla_usdt'];
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(Duration.zero);
      expect(store.listCount, before + 1);
      // 退出登录后展示本地（新账号）自选，不残留上个账号的状态
      expect(
          controller.isWatched('NVDA.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isFalse);
      expect(
          controller.isWatched('TSLA.M-USDT', MSXNewsPointCoinType.usStockSpot),
          isTrue);

      eventBus.fire(MSXCollectEvent(page: 'rwaSpotList'));
      await Future<void>.delayed(Duration.zero);
      expect(store.listCount, before + 2);

      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      await Future<void>.delayed(Duration.zero);
      // FakeWatchStore 的 eventPage 是 rwaSpotList，controller 只监听这一个，
      // futureList 不触发刷新
      expect(store.listCount, before + 2, reason: '其他市场的自选变化不触发刷新');
    });

    test('onClose stops listening to events', () async {
      controller.onClose();
      final before = store.listCount;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await Future<void>.delayed(Duration.zero);
      expect(store.listCount, before);
    });
  });

  group('MSXNewsPointDetailController related articles', () {
    test('loads related articles after detail', () async {
      final controller = MSXNewsPointDetailController(repository: _repo());
      await controller.loadDetail(2002);
      await Future<void>.delayed(Duration.zero);
      expect(controller.relatedArticles.single.articleId, 7);
    });

    test('related failure keeps detail and hides related block', () async {
      final controller = MSXNewsPointDetailController(
          repository: _repo(relatedError: Exception('network')));
      await controller.loadDetail(2002);
      await Future<void>.delayed(Duration.zero);
      expect(controller.isError.value, isFalse);
      expect(controller.detail.value, isNotNull);
      expect(controller.relatedArticles, isEmpty);
    });
  });

  test('quote recognizes pre-market session codes', () {
    expect(
        const MSXNewsPointQuote(symbolKey: 'a', marketSession: 'PRE_MARKET')
            .isPreMarket,
        isTrue);
    expect(
        const MSXNewsPointQuote(symbolKey: 'a', marketSession: 'pre')
            .isPreMarket,
        isTrue);
    expect(
        const MSXNewsPointQuote(symbolKey: 'a', marketSession: 'REGULAR')
            .isPreMarket,
        isFalse);
    expect(const MSXNewsPointQuote(symbolKey: 'a').isPreMarket, isFalse);
  });

  group('MSXNewsPointDetailPage', () {
    setUp(() async => Lokalise.initMock());

    Future<void> pumpDetail(
      WidgetTester tester, {
      required MSXNewsPointRepository repository,
      FakeWatchStore? store,
      FakeQuoteSource? quotes,
    }) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(MSXNewsPointDetailPage(
          articleId: 2002,
          repository: repository,
          watchStore: store ?? FakeWatchStore(),
          quoteSource: quotes ?? FakeQuoteSource(),
        )),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('standard structure renders six parts in order',
        (tester) async {
      final quotes = FakeQuoteSource()
        ..snapshot = const [
          MSXNewsPointQuote(
              symbolKey: 'aapl.m_usdt',
              close: '458.96',
              changeRate: '0.07',
              marketSession: 'PRE_MARKET',
              extendedClose: '459.1',
              extendedChangeRate: '0.0702'),
        ];
      await pumpDetail(tester, repository: _repo(), quotes: quotes);

      expect(find.text('Mpoint'), findsOneWidget, reason: '标准结构导航显示栏目名');
      final title = find.text('SBF Posts on X for the First Time Since March');
      final subtitle = find.text('MYSTONKS Research · 2025-09-19 14:29');
      expect(title, findsOneWidget);
      expect(subtitle, findsOneWidget);
      expect(find.text('Fotbal'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('AAPL.M'), findsOneWidget);
      expect(find.text('458.96'), findsOneWidget);
      expect(find.text('+7.00%'), findsOneWidget);
      // 盘前第二行：扩展时段价格、涨跌幅与时段标签
      expect(find.text('459.1'), findsOneWidget);
      expect(find.text('+7.02% (Pre-market)'), findsOneWidget);
      expect(find.text('Related Articles'), findsOneWidget);
      expect(find.text('MYSTONKS Weekly #23'), findsOneWidget);

      // 顺序：标题 → 副标题 → 标签 → 标的
      double y(Finder f) => tester.getTopLeft(f).dy;
      expect(y(title), lessThan(y(subtitle)));
      expect(y(subtitle), lessThan(y(find.text('Fotbal'))));
      expect(y(find.text('Fotbal')), lessThan(y(find.text('Apple'))));
    });

    testWidgets('missing tags and symbols render nothing', (tester) async {
      await pumpDetail(tester,
          repository: _repo(detail: () => _detailJson(extras: false)));
      expect(find.byType(MSXNewsPointRelatedSymbols), findsNothing);
      expect(find.text('Fotbal'), findsNothing);
    });

    testWidgets('star toggles watch state for the symbol', (tester) async {
      final store = FakeWatchStore();
      await pumpDetail(tester, repository: _repo(), store: store);

      MSXFavoriteButton star() =>
          tester.widget<MSXFavoriteButton>(find.byType(MSXFavoriteButton));
      expect(star().isFavorite, isFalse);
      await tester.tap(find.byType(MSXFavoriteButton));
      await tester.pump();
      expect(star().isFavorite, isTrue);
      // 文章关联标的 `AAPL.M-USDT` 按 K 线页写法收藏为 `aapl_usdt`
      expect(store.stored, ['aapl_usdt']);
    });

    testWidgets('star reflects favorites saved elsewhere as xxx_usdt',
        (tester) async {
      // K 线页或自选列表收藏的 `aapl_usdt`，进入文章详情时星标应点亮
      await pumpDetail(tester,
          repository: _repo(), store: FakeWatchStore(['aapl_usdt']));
      expect(
          tester
              .widget<MSXFavoriteButton>(find.byType(MSXFavoriteButton))
              .isFavorite,
          isTrue);
    });

    testWidgets('all coin types show snapshot quote and star button',
        (tester) async {
      await pumpDetail(tester,
          repository: _repo(
              detail: () => _detailJson(coins: [
                    {
                      'coin': 'AAPL.M-USDT',
                      'coin_name': 'Apple',
                      'coin_type': 1,
                      'current_price': 0,
                      'current_rate': 0,
                    },
                    {
                      'coin': 'BTC',
                      'coin_name': 'Bitcoin',
                      'coin_type': 5,
                      'current_price': 67321.5,
                      'current_rate': -1.25,
                    },
                  ])));
      expect(find.text('Bitcoin'), findsOneWidget);
      expect(find.text('67321.5'), findsOneWidget);
      expect(find.text('-1.25%'), findsOneWidget);
      // 默认行情模式且无推送的美股现货显示占位
      expect(find.text('--'), findsNWidgets(2));
      // 四种类型都渲染自选星标按钮（美股现货 + 币币现货 = 2 个）
      expect(find.byType(MSXFavoriteButton), findsNWidgets(2));
    });

    testWidgets('related symbols always render in full without expand',
        (tester) async {
      // 超过原折叠阈值（5 行）的 7 个标的，进入页面即全部展示
      final coins = [
        for (var i = 1; i <= 7; i++)
          {
            'coin': 'COIN$i',
            'coin_name': 'Coin $i',
            'coin_type': 5,
            'current_price': i,
            'current_rate': 1,
          },
      ];
      await pumpDetail(tester,
          repository: _repo(detail: () => _detailJson(coins: coins)));

      for (var i = 1; i <= 7; i++) {
        expect(find.text('Coin $i', skipOffstage: false), findsOneWidget);
      }
      expect(find.text('Expand', skipOffstage: false), findsNothing);
    });

    testWidgets('regular session shows a single quote line', (tester) async {
      final quotes = FakeQuoteSource()
        ..snapshot = const [
          MSXNewsPointQuote(
              symbolKey: 'aapl.m_usdt',
              close: '458.96',
              changeRate: '-0.27',
              marketSession: 'regular'),
        ];
      await pumpDetail(tester, repository: _repo(), quotes: quotes);

      expect(find.text('458.96'), findsOneWidget);
      expect(find.text('-27.00%'), findsOneWidget);
      expect(find.textContaining('(Pre-market)'), findsNothing);
      expect(find.textContaining('(After-hours)'), findsNothing);
    });

    testWidgets('after-hours shows extended line with placeholder when missing',
        (tester) async {
      final quotes = FakeQuoteSource()
        ..snapshot = const [
          MSXNewsPointQuote(
              symbolKey: 'aapl.m_usdt',
              close: '458.96',
              changeRate: '0.07',
              marketSession: 'after_hours'),
        ];
      await pumpDetail(tester, repository: _repo(), quotes: quotes);

      // 扩展行情未返回时第二行显示占位，标签仍按时段展示
      expect(find.text('-- (After-hours)'), findsOneWidget);
    });

    testWidgets(
        'RWA spot and futures in closed session display extended after-hours quotes',
        (tester) async {
      final repo = _repo(
        detail: () => _detailJson(coins: [
          {
            'coin': 'AAPL',
            'coin_name': 'Apple Inc.',
            'coin_type': 1,
            'current_price': 348.51,
            'current_rate': -0.62,
            'market_session': 'closed',
            'extended_quote': {
              'price': 348.78,
              'rate': 0.08,
              'session': 'after_hours',
              'price_type': 'close',
            },
          },
          {
            'coin': 'AAPL',
            'coin_name': 'Apple Inc.',
            'coin_type': 3,
            'current_price': 348.51,
            'current_rate': -0.62,
            'market_session': 'closed',
            'extended_quote': {
              'price': 348.78,
              'rate': 0.08,
              'session': 'after_hours',
              'price_type': 'close',
            },
          },
        ]),
      );

      final quotes = FakeQuoteSource()
        ..snapshot = const [
          MSXNewsPointQuote(
            symbolKey: 'aapl.m_usdt',
            coinType: 1,
            close: '348.51',
            changeRate: '-0.0062',
            marketSession: 'closed',
            extendedClose: '348.78',
            extendedChangeRate: '0.0008',
            extendedMarketSession: 'after_hours',
          ),
          MSXNewsPointQuote(
            symbolKey: 'aapl.m_usdt',
            coinType: 3,
            close: '348.51',
            changeRate: '-0.0062',
            marketSession: 'closed',
            extendedClose: '348.78',
            extendedChangeRate: '0.0008',
            extendedMarketSession: 'after_hours',
          ),
        ];

      await pumpDetail(tester, repository: repo, quotes: quotes);

      // 常规收盘价与涨跌幅：RWA 现货与 RWA 合约各展示一次
      expect(find.text('348.51'), findsNWidgets(2));
      expect(find.text('-0.62%'), findsNWidgets(2));

      // 盘后扩展价与涨跌幅标签：两行均正确展示盘后信息
      expect(find.text('348.78'), findsNWidgets(2));
      expect(find.text('+0.08% (After-hours)'), findsNWidgets(2));
    });

    testWidgets('related symbol tap opens K line with normalized symbol',
        (tester) async {
      Map<String, String>? captured;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: MSXNewsPointDetailPage(
                articleId: 2002,
                repository: _repo(
                    detail: () => _detailJson(coins: [
                          {
                            'coin': 'AAPL.M-USDT',
                            'coin_name': 'Apple',
                            'coin_type': 1,
                            'current_price': 450.1,
                            'current_rate': 2,
                          },
                          {
                            'coin': 'ETHUSDT',
                            'coin_name': 'ETH Perp',
                            'coin_type': 2,
                            'current_price': 2102.09,
                            'current_rate': -5.96,
                          },
                        ])),
                watchStore: FakeWatchStore(),
                quoteSource: FakeQuoteSource(),
              ),
            ),
          ),
          GoRoute(
            path: MSXRouterManifest.kLineMainPath,
            builder: (context, state) {
              captured = Map.of(state.queryParams);
              return const Scaffold(body: Text('kline'));
            },
          ),
        ],
      );
      await pumpNewsPointApp(
        tester,
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(captured?['symbol'], 'aapl_usdt');

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('ETH Perp'));
      await tester.pumpAndSettle();
      // 合约代码无分隔符时去掉末尾 usdt 再拼接
      expect(captured?['symbol'], 'eth_usdt');
    });

    testWidgets('all related symbol types refresh from polling',
        (tester) async {
      final quotes = FakeQuoteSource()
        ..pollInterval = const Duration(seconds: 10);
      await pumpDetail(tester,
          repository: _repo(
              detail: () => _detailJson(coins: [
                    {
                      'coin': 'GOOGL',
                      'coin_name': 'Google',
                      'coin_type': 1,
                      'current_price': 100,
                      'current_rate': 1,
                    },
                    {
                      'coin': 'GOOGL',
                      'coin_name': 'Google Perp',
                      'coin_type': 3,
                      'current_price': 101,
                      'current_rate': 1,
                    },
                    {
                      'coin': 'ETHUSDT',
                      'coin_name': 'ETH Perp',
                      'coin_type': 2,
                      'current_price': 2102.09,
                      'current_rate': -5.96,
                    },
                  ])),
          quotes: quotes);
      // 全部类型按各自 coin_type 请求 coin-data
      expect(quotes.lastCoins.map((c) => '${c.symbol}/${c.coinType}'),
          ['GOOGL/1', 'GOOGL/3', 'ETHUSDT/2']);
      expect(find.text('2102.09'), findsOneWidget);

      quotes.snapshot = const [
        MSXNewsPointQuote(symbolKey: 'googl', close: '110', coinType: 1),
        MSXNewsPointQuote(symbolKey: 'googl', close: '111', coinType: 3),
        MSXNewsPointQuote(
            symbolKey: 'ethusdt',
            close: '2102.51',
            changeRate: '-0.0591',
            coinType: 2),
      ];
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();

      // 合约行随轮询刷新，同名的美股现货与美股合约各自显示自己的报价
      expect(find.text('2102.51'), findsOneWidget);
      expect(find.text('-5.91%'), findsOneWidget);
      expect(find.text('110'), findsOneWidget);
      expect(find.text('111'), findsOneWidget);
    });

    testWidgets('covered detail page pauses quote polling and resumes',
        (tester) async {
      final quotes = FakeQuoteSource()
        ..pollInterval = const Duration(seconds: 10);
      final enabled = ValueNotifier(true);
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(ValueListenableBuilder<bool>(
          valueListenable: enabled,
          builder: (_, value, child) =>
              TickerMode(enabled: value, child: child!),
          child: MSXNewsPointDetailPage(
            articleId: 2002,
            repository: _repo(
                detail: () => _detailJson(coins: [
                      {
                        'coin': 'AAPL.M-USDT',
                        'coin_name': 'Apple',
                        'coin_type': 1,
                      },
                    ])),
            watchStore: FakeWatchStore(),
            quoteSource: quotes,
          ),
        )),
      );
      await tester.pump();
      await tester.pump();
      expect(quotes.fetchCount, 1);

      // 进入其他页面（被覆盖）后不再轮询
      enabled.value = false;
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(quotes.fetchCount, 1);

      // 返回详情页立即补拉，并恢复 10 秒轮询
      enabled.value = true;
      await tester.pump();
      expect(quotes.fetchCount, 2);
      await tester.pump(const Duration(seconds: 10));
      expect(quotes.fetchCount, 3);
    });

    testWidgets('stock coin falls back to snapshot until polling returns',
        (tester) async {
      final quotes = FakeQuoteSource()
        ..pollInterval = const Duration(seconds: 10);
      await pumpDetail(tester,
          repository: _repo(
              detail: () => _detailJson(coins: [
                    {
                      'coin': 'AAPL.M-USDT',
                      'coin_name': 'Apple',
                      'coin_type': 1,
                      'current_price': 450.1,
                      'current_rate': 2,
                    },
                  ])),
          quotes: quotes);
      expect(find.text('450.1'), findsOneWidget);
      expect(find.text('+2.00%'), findsOneWidget);

      // 轮询返回新报价后覆盖快照
      quotes.snapshot = const [
        MSXNewsPointQuote(
            symbolKey: 'aapl.m_usdt', close: '458.96', changeRate: '0.07'),
      ];
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(find.text('458.96'), findsOneWidget);
      expect(find.text('+7.00%'), findsOneWidget);
    });

    testWidgets('immersive cover failure falls back to standard structure',
        (tester) async {
      var failCover = false;
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(MSXNewsPointDetailPage(
          articleId: 2002,
          repository: _repo(
              detail: () => _detailJson(
                  style: 'immersive', cover: 'https://cdn.example.com/a.jpg')),
          watchStore: FakeWatchStore(),
          quoteSource: FakeQuoteSource(),
          // 首次构建正常展示头图，再次构建时模拟加载失败
          coverBuilder: (context, url, onError) =>
              failCover ? onError() : const ColoredBox(color: Colors.black),
        )),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(MSXNewsPointImmersiveScaffold), findsOneWidget);
      expect(find.text('Mpoint'), findsNothing, reason: '沉浸式导航不显示栏目名');
      expect(find.text('SBF Posts on X for the First Time Since March'),
          findsOneWidget,
          reason: '标题在白色容器内随正文滚动');

      failCover = true;
      tester
          .state(find.byType(MSXNewsPointImmersiveScaffold))
          // ignore: invalid_use_of_protected_member
          .setState(() {});
      await tester.pump();
      await tester.pump();
      expect(find.byType(MSXNewsPointImmersiveScaffold), findsNothing);
      expect(find.text('Mpoint'), findsOneWidget);
    });
  });
}
