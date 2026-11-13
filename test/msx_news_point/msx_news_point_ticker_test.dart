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
      // 跑马灯标的按美股现货请求 coin-data
      expect(symbol.coinRef.symbol, 'AAPL.M-USDT');
      expect(symbol.coinRef.coinType, 1);
      expect(symbol.logoUrl, isNull);
      expect(MSXNewsPointTickerSymbol.fromJson({'symbol': ' '}), isNull);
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
      expect(symbols.map((e) => e.displaySymbol), ['AAPL', 'NVDA', 'MSFT']);

      final aapl = symbols.first;
      expect(aapl.nameFor(chinese: true), '苹果');
      expect(aapl.nameFor(chinese: false), 'Apple Inc.');
      expect(aapl.logoFor(dark: false), 'https://x/aapl_light.png');
      expect(aapl.logoFor(dark: true), 'https://x/aapl_dark.png');
      // 快照价格保留接口十进制文本，涨幅百分数用 Decimal 转为比值
      expect(aapl.snapshot?.close, '350.53');
      expect(aapl.snapshot?.changeRate, '0.018479239910509215');
      expect(aapl.snapshot?.changeRateText, '+1.84%');
      // 跑马灯按美股现货请求 coin-data
      expect(aapl.coinRef.symbol, 'AAPL');
      expect(aapl.coinRef.coinType, 1);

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

    const symbols = [
      MSXNewsPointTickerSymbol(symbol: 'GOOGL.M-USDT'),
      MSXNewsPointTickerSymbol(symbol: 'AAPL.M-USDT'),
    ];

    testWidgets('shows prices with trend colors and taps symbol',
        (tester) async {
      final source = FakeQuoteSource()
        ..snapshot = [
          _quote('googl.m_usdt', '1175638.09', '-0.01'),
          _quote('aapl.m_usdt', '458.96', '0.07'),
        ];
      final controller = MSXNewsPointQuoteController(source: source);
      MSXNewsPointTickerSymbol? tapped;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: symbols,
            quoteController: controller,
            onTap: (symbol) => tapped = symbol,
          )));
      await tester.pump();

      final colors = MSXAppThemeData.light().colors;
      // 设计稿：价格前用 +/- 表示涨跌并按涨跌色着色，不再显示趋势图标
      final down = tester.widget<Text>(find.text('-1175638.09').first);
      final up = tester.widget<Text>(find.text('+458.96').first);
      expect(down.style?.color, colors.negative);
      expect(up.style?.color, colors.positive);
      expect(find.byType(SvgPicture), findsNothing);

      await tester.tap(find.text('AAPL.M').first);
      expect(tapped?.symbolKey, 'aapl.m_usdt');
      controller.onClose();
    });

    testWidgets('falls back to hot_us snapshot until polling returns',
        (tester) async {
      final source = FakeQuoteSource();
      final controller = MSXNewsPointQuoteController(source: source);
      final symbol = MSXNewsPointTickerSymbol.fromJson({
        'symbol': 'MSFT',
        'price': 543.99,
        'todaysChangePerc': 1.5,
      })!;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: [symbol],
            quoteController: controller,
            onTap: (_) {},
          )));
      await tester.pump();
      // coin-data 未返回该标的（如返回全 0 被丢弃），展示接口快照
      expect(find.text('+543.99'), findsWidgets);

      source.snapshot = [_quote('msft', '544.1', '0.016')];
      await controller.resume();
      await tester.pump();
      expect(find.text('+544.1'), findsWidgets);
      expect(find.text('+543.99'), findsNothing);
      controller.onClose();
    });

    testWidgets('covered page pauses quotes and resumes when visible',
        (tester) async {
      final source = FakeQuoteSource();
      final controller = MSXNewsPointQuoteController(source: source);
      final enabled = ValueNotifier(true);
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(ValueListenableBuilder<bool>(
            valueListenable: enabled,
            builder: (_, value, child) =>
                TickerMode(enabled: value, child: child!),
            child: MSXNewsPointTickerBar(
              symbols: symbols,
              quoteController: controller,
              onTap: (_) {},
            ),
          )));
      expect(source.fetchCount, 1);

      // 被覆盖后暂停：恢复激活前不再请求
      enabled.value = false;
      await tester.pump();
      expect(source.fetchCount, 1);

      // 恢复可见时立即补拉
      enabled.value = true;
      await tester.pump();
      expect(source.fetchCount, 2);
      controller.onClose();
    });

    testWidgets('empty symbols render nothing', (tester) async {
      final controller = MSXNewsPointQuoteController(source: FakeQuoteSource());
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: const [],
            quoteController: controller,
            onTap: (_) {},
          )));
      expect(find.byType(SingleChildScrollView), findsNothing);
    });

    testWidgets('long content scrolls with a duplicated copy', (tester) async {
      final many = [
        for (var i = 0; i < 12; i++)
          MSXNewsPointTickerSymbol(symbol: 'S$i.M-USDT'),
      ];
      final controller = MSXNewsPointQuoteController(source: FakeQuoteSource());
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointTickerBar(
            symbols: many,
            quoteController: controller,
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
      controller.onClose();
    });

    testWidgets('disabled animations keep a single manual list',
        (tester) async {
      final many = [
        for (var i = 0; i < 12; i++)
          MSXNewsPointTickerSymbol(symbol: 'S$i.M-USDT'),
      ];
      final controller = MSXNewsPointQuoteController(source: FakeQuoteSource());
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MSXNewsPointTickerBar(
              symbols: many,
              quoteController: controller,
              onTap: (_) {},
            ),
          )));
      await tester.pump();
      expect(find.text('S0.M'), findsOneWidget);
      controller.onClose();
    });
  });
}
