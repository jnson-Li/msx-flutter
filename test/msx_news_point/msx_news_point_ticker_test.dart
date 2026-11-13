import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_ticker_bar.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

import 'news_point_test_utils.dart';

MSXNewsPointQuote _quote(String key, String close, String rate) =>
    MSXNewsPointQuote(symbolKey: key, close: close, changeRate: rate);

void main() {
  group('MSXNewsPointQuote', () {
    test('trend uses decimal sign, zero and invalid are flat', () {
      expect(_quote('a', '1', '0.07').trend, MSXNewsPointTrend.up);
      expect(_quote('a', '1', '-0.27').trend, MSXNewsPointTrend.down);
      expect(_quote('a', '1', '0').trend, MSXNewsPointTrend.flat);
      expect(_quote('a', '1', '0.000').trend, MSXNewsPointTrend.flat);
      expect(const MSXNewsPointQuote(symbolKey: 'a').trend,
          MSXNewsPointTrend.flat);
      expect(_quote('a', '1', 'abc').trend, MSXNewsPointTrend.flat);
    });

    test('price keeps raw decimal string, invalid shows placeholder', () {
      expect(_quote('a', '1175638.09', '0').priceText, '1175638.09');
      expect(_quote('a', '0.00000123', '0').priceText, '0.00000123');
      expect(_quote('a', '', '0').priceText, '--');
      expect(_quote('a', 'NaN', '0').priceText, '--');
    });

    test('signed price prefixes +/- by trend, flat and missing unsigned', () {
      expect(_quote('a', '458.96', '0.07').signedPriceText, '+458.96');
      expect(_quote('a', '1175638.09', '-0.01').signedPriceText, '-1175638.09');
      expect(_quote('a', '12.5', '0').signedPriceText, '12.5');
      expect(
          const MSXNewsPointQuote(symbolKey: 'a', changeRate: '0.1')
              .signedPriceText,
          '--');
      expect(
          const MSXNewsPointQuote(symbolKey: 'a', close: '9').signedPriceText,
          '9');
    });

    test('change rate is formatted from ratio with sign', () {
      expect(_quote('a', '1', '0.07').changeRateText, '+7.00%');
      expect(_quote('a', '1', '-0.27').changeRateText, '-27.00%');
      expect(_quote('a', '1', 'x').changeRateText, '--');
      expect(const MSXNewsPointQuote(symbolKey: 'a').changeRateText, '--');
    });

    test('display symbol and ticker symbol parsing', () {
      expect(msxNewsPointDisplaySymbol('AAPL.M-USDT'), 'AAPL.M');
      expect(msxNewsPointDisplaySymbol('googl.m_usdt'), 'GOOGL.M');
      expect(msxNewsPointDisplaySymbol('NVDA.M'), 'NVDA.M');

      final symbol =
          MSXNewsPointTickerSymbol.fromJson({'symbol': 'AAPL.M-USDT'})!;
      expect(symbol.symbolKey, 'aapl.m_usdt');
      expect(symbol.logoUrl, isNull);
      expect(MSXNewsPointTickerSymbol.fromJson({'symbol': ' '}), isNull);
    });

    test('ticker display symbol always ends with .M without duplicating', () {
      String shown(String raw) =>
          MSXNewsPointTickerSymbol.fromJson({'symbol': raw})!.displaySymbol;
      // hot_us 返回不带后缀的现货代码，统一补 .M
      expect(shown('MSFT'), 'MSFT.M');
      expect(shown('msft'), 'MSFT.M');
      // 已带 .M 的写法不重复追加
      expect(shown('AAPL.M-USDT'), 'AAPL.M');
      expect(shown('googl.m_usdt'), 'GOOGL.M');
      expect(shown('NVDA.M'), 'NVDA.M');
    });

    test('repository parses hot_us items and de-duplicates by symbol',
        () async {
      String? requestedPath;
      final repo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedPath = path;
          // 结构取自 hot_us 真实返回
          return [
            {
              'symbol': 'AAPL',
              'zh_name': '苹果',
              'en_name': 'Apple Inc.',
              'icon': 'https://x/aapl.png',
              'icons': {
                'light': 'https://x/aapl_light.png',
                'dark': 'https://x/aapl_dark.png',
              },
              'open_status': 1,
              'price': 350.53,
              'todaysChange': 6.359999999999957,
              'todaysChangePerc': 1.8479239910509215,
            },
            {'symbol': 'aapl'},
            {
              'symbol': 'NVDA',
              'icon': 'https://x/nvda.png',
              'price': 180.49,
              'todaysChangePerc': -0.6112334801762033,
            },
            {'symbol': 'MSFT', 'price': 0, 'todaysChangePerc': 0},
            {'symbol': ''},
          ];
        },
      );
      final symbols = await repo.getTickerSymbols();
      expect(
          MSXNewsPointRepository.tickerSymbolsPath, '/api/v1/stockhome/hot_us');
      expect(requestedPath, MSXNewsPointRepository.tickerSymbolsPath);
      expect(
          symbols.map((e) => e.displaySymbol), ['AAPL.M', 'NVDA.M', 'MSFT.M']);

      final aapl = symbols.first;
      expect(aapl.nameFor(chinese: true), '苹果');
      expect(aapl.nameFor(chinese: false), 'Apple Inc.');
      expect(aapl.logoFor(dark: false), 'https://x/aapl_light.png');
      expect(aapl.logoFor(dark: true), 'https://x/aapl_dark.png');
      // 快照价格保留接口十进制文本，涨幅百分数用 Decimal 转为比值
      expect(aapl.snapshot?.close, '350.53');
      expect(aapl.snapshot?.changeRate, '0.018479239910509215');
      expect(aapl.snapshot?.changeRateText, '+1.84%');

      // 缺少主题图标时回退默认图标；价格与涨幅全 0 视为无快照
      expect(symbols[1].logoFor(dark: true), 'https://x/nvda.png');
      expect(symbols[1].snapshot?.changeRateText, '-0.61%');
      expect(symbols[2].snapshot, isNull);
    });

    test('MSXNewsPointTickerSymbol sameContentAs compares symbol and snapshot',
        () {
      const s1 = MSXNewsPointTickerSymbol(
        symbol: 'AAPL',
        zhName: '苹果',
        snapshot: MSXNewsPointQuote(
          symbolKey: 'aapl_usdt',
          close: '350.53',
          changeRate: '0.018',
        ),
      );
      const s2 = MSXNewsPointTickerSymbol(
        symbol: 'AAPL',
        zhName: '苹果',
        snapshot: MSXNewsPointQuote(
          symbolKey: 'aapl_usdt',
          close: '350.53',
          changeRate: '0.018',
        ),
      );
      const s3 = MSXNewsPointTickerSymbol(
        symbol: 'AAPL',
        zhName: '苹果',
        snapshot: MSXNewsPointQuote(
          symbolKey: 'aapl_usdt',
          close: '355.00',
          changeRate: '0.02',
        ),
      );
      const s4 = MSXNewsPointTickerSymbol(
        symbol: 'NVDA',
        zhName: '英伟达',
      );
      expect(s1.sameContentAs(s2), isTrue);
      expect(s1.sameContentAs(s3), isFalse);
      expect(s1.sameContentAs(s4), isFalse);
    });

    test('MSXNewsPointHttpQuoteSource fetches quotes via coin-data HTTP',
        () async {
      String? requestedPath;
      Map? requestedData;
      final repo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedPath = path;
          requestedData = data as Map?;
          return [
            {
              'coin': 'AAPL.M-USDT',
              'current_price': 175.25,
              'current_rate': 1.5,
              'market_session': 'regular',
            }
          ];
        },
      );

      final httpSource = MSXNewsPointHttpQuoteSource(repository: repo);
      final quotes = await httpSource.fetchQuotes(const [
        MSXNewsPointCoinRef('AAPL.M-USDT', 1),
        MSXNewsPointCoinRef('ETHUSDT', 2),
        MSXNewsPointCoinRef(' ', 5),
      ]);
      expect(requestedPath, MSXNewsPointRepository.coinDataPath);
      // 按各自类型码请求，空代码不提交
      expect(requestedData, {
        'coins': [
          {'coin': 'AAPL.M-USDT', 'coin_type': 1},
          {'coin': 'ETHUSDT', 'coin_type': 2},
        ]
      });
      expect(quotes.length, 1);
      expect(quotes.first.symbolKey, 'aapl.m_usdt');
      expect(quotes.first.close, '175.25');
    });
  });

  group('MSXNewsPointQuoteController', () {
    late FakeQuoteSource source;
    late MSXNewsPointQuoteController controller;

    setUp(() {
      source = FakeQuoteSource();
      controller = MSXNewsPointQuoteController(source: source);
    });

    const aapl = [MSXNewsPointCoinRef('AAPL.M-USDT', 1)];

    test('keeps only watched symbols from the snapshot', () async {
      source.snapshot = [
        _quote('aapl.m_usdt', '1', '0.1'),
        _quote('tsla.m_usdt', '2', '0.2'),
      ];
      await controller.watchCoins(aapl);
      expect(controller.quotes.keys, ['aapl.m_usdt']);

      source.snapshot = [
        _quote('aapl.m_usdt', '3', '-0.1'),
        _quote('nvda.m_usdt', '4', '0.4'),
      ];
      await controller.resume();
      expect(controller.quotes['aapl.m_usdt']!.close, '3');
      expect(controller.quotes.containsKey('nvda.m_usdt'), isFalse);
      controller.pause();
    });

    test('identical quotes do not notify listeners', () async {
      source.snapshot = [_quote('aapl.m_usdt', '1', '0.1')];
      await controller.watchCoins(aapl);
      var notifications = 0;
      final subscription = controller.quotes.listen((_) => notifications++);
      await controller.resume();
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 0);
      source.snapshot = [_quote('aapl.m_usdt', '2', '0.1')];
      await controller.resume();
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 1);
      await subscription.cancel();
      controller.pause();
    });

    test('pause drops a late snapshot, resume fetches again', () async {
      source.snapshotCompleter = Completer();
      final pending = controller.watchCoins(aapl);
      controller.pause();
      source.snapshotCompleter!.complete([_quote('aapl.m_usdt', '1', '0.1')]);
      await pending;
      expect(controller.quotes, isEmpty);

      source.snapshotCompleter = null;
      source.snapshot = [_quote('aapl.m_usdt', '2', '0.1')];
      await controller.resume();
      expect(source.fetchCount, 2);
      expect(controller.quotes['aapl.m_usdt']!.close, '2');
      controller.pause();
    });

    test('fetch failure keeps existing quotes', () async {
      source.snapshot = [_quote('aapl.m_usdt', '5', '0.1')];
      await controller.watchCoins(aapl);
      source.snapshotError = Exception('network');
      await controller.resume();
      expect(controller.quotes['aapl.m_usdt']!.close, '5');
      controller.pause();
    });

    test('watching nothing stops and removed symbols are dropped', () async {
      source.snapshot = [
        _quote('aapl.m_usdt', '1', '0.1'),
        _quote('tsla.m_usdt', '2', '0.2'),
      ];
      await controller.watchCoins(const [
        MSXNewsPointCoinRef('aapl.m_usdt', 1),
        MSXNewsPointCoinRef('tsla.m_usdt', 1),
      ]);
      await controller
          .watchCoins(const [MSXNewsPointCoinRef('tsla.m_usdt', 1)]);
      expect(controller.quotes.keys, ['tsla.m_usdt']);

      await controller.watchCoins(const []);
      await controller.resume();
      // 关注列表为空时不再请求
      expect(source.fetchCount, 2);
    });
  });

  group('MSXNewsPointTickerBar', () {
    setUp(() async => Lokalise.initMock());

    // 价格与涨跌全部来自 hot_us 快照：涨幅为百分数值，1.5 表示 +1.5%
    final symbols = [
      MSXNewsPointTickerSymbol.fromJson(
          {'symbol': 'GOOGL', 'price': 175.5, 'todaysChangePerc': -0.01})!,
      MSXNewsPointTickerSymbol.fromJson(
          {'symbol': 'AAPL', 'price': 458.96, 'todaysChangePerc': 0.07})!,
    ];

    testWidgets('shows hot_us prices with trend colors and taps symbol',
        (tester) async {
      MSXNewsPointTickerSymbol? tapped;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: symbols,
            onTap: (symbol) => tapped = symbol,
          )));
      await tester.pump();

      final colors = MSXAppThemeData.light().colors;
      // 设计稿：价格前用 +/- 表示涨跌并按涨跌色着色，不再显示趋势图标
      final down = tester.widget<Text>(find.text('-175.5').first);
      final up = tester.widget<Text>(find.text('+458.96').first);
      expect(down.style?.color, colors.negative);
      expect(up.style?.color, colors.positive);
      expect(find.byType(SvgPicture), findsNothing);

      await tester.tap(find.text('AAPL.M').first);
      expect(tapped?.symbolKey, 'aapl');
    });

    testWidgets('missing snapshot shows placeholder', (tester) async {
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: const [MSXNewsPointTickerSymbol(symbol: 'MSFT')],
            onTap: (_) {},
          )));
      await tester.pump();
      expect(find.text('--'), findsWidgets);
    });

    testWidgets('re-polled snapshot replaces displayed price', (tester) async {
      Widget bar(double price) => wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: [
              MSXNewsPointTickerSymbol.fromJson({
                'symbol': 'MSFT',
                'price': price,
                'todaysChangePerc': 1.5,
              })!,
            ],
            onTap: (_) {},
          ));

      await pumpNewsPointApp(tester, bar(543.99));
      await tester.pump();
      expect(find.text('+543.99'), findsWidgets);

      // 下一次 10 秒轮询返回新价格后，页面传入新的标的快照
      await tester.pumpWidget(bar(544.1));
      await tester.pump();
      expect(find.text('+544.1'), findsWidgets);
      expect(find.text('+543.99'), findsNothing);
    });

    testWidgets('empty symbols render nothing', (tester) async {
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: const [],
            onTap: (_) {},
          )));
      expect(find.byType(SingleChildScrollView), findsNothing);
    });

    testWidgets('long content scrolls with a duplicated copy', (tester) async {
      final many = [
        for (var i = 0; i < 12; i++)
          MSXNewsPointTickerSymbol(symbol: 'S$i.M-USDT'),
      ];
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: many,
            onTap: (_) {},
          )));
      await tester.pump();
      // 超出屏宽后渲染两份内容实现无缝循环
      expect(find.text('S0.M'), findsNWidgets(2));

      final scrollable = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
      final before = scrollable.controller!.offset;
      await tester.pump(const Duration(seconds: 1));
      expect(scrollable.controller!.offset, greaterThan(before));
    });

    testWidgets('disabled animations keep a single manual list',
        (tester) async {
      final many = [
        for (var i = 0; i < 12; i++)
          MSXNewsPointTickerSymbol(symbol: 'S$i.M-USDT'),
      ];
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MSXNewsPointTickerBar(
              symbols: many,
              onTap: (_) {},
            ),
          )));
      await tester.pump();
      expect(find.text('S0.M'), findsOneWidget);
    });
  });
}
