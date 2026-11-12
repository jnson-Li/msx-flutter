import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';

import 'news_point_test_utils.dart';

void main() {
  const interval = Duration(seconds: 10);
  const coins = [MSXNewsPointCoinRef('AAPL.M-USDT', 1)];

  test('coin-data source polls every 10 seconds', () {
    expect(MSXNewsPointHttpQuoteSource().pollInterval, interval);
  });

  group('MSXNewsPointQuoteController polling', () {
    late FakeQuoteSource source;
    late MSXNewsPointQuoteController controller;

    setUp(() {
      source = FakeQuoteSource()..pollInterval = interval;
      controller = MSXNewsPointQuoteController(source: source);
    });

    /// 轮询用例：testWidgets 在用例体结束时检查未释放的定时器，需在用例体内停止轮询
    void pollingTest(String name, Future<void> Function(WidgetTester) body) {
      testWidgets(name, (tester) async {
        await body(tester);
        controller.pause();
      });
    }

    pollingTest('fetches immediately then every interval while active',
        (tester) async {
      await controller.watchCoins(coins);
      expect(source.fetchCount, 1);
      expect(controller.isPolling, isTrue);

      await tester.pump(const Duration(seconds: 9));
      expect(source.fetchCount, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(source.fetchCount, 2);
      await tester.pump(interval);
      expect(source.fetchCount, 3);
    });

    pollingTest('polled quotes update the watched symbol', (tester) async {
      await controller.watchCoins(coins);
      source.snapshot = const [
        MSXNewsPointQuote(symbolKey: 'aapl.m_usdt', close: '190.5'),
      ];

      await tester.pump(interval);
      expect(controller.quotes['aapl.m_usdt']?.close, '190.5');
    });

    pollingTest('pause stops polling and resume restarts with a fetch',
        (tester) async {
      await controller.watchCoins(coins);
      controller.pause();
      expect(controller.isPolling, isFalse);

      await tester.pump(interval * 3);
      expect(source.fetchCount, 1);

      await controller.resume();
      expect(source.fetchCount, 2);
      expect(controller.isPolling, isTrue);
    });

    pollingTest('skips ticks while the previous request is in flight',
        (tester) async {
      await controller.watchCoins(coins);
      final pending = Completer<List<MSXNewsPointQuote>>();
      source.snapshotCompleter = pending;

      await tester.pump(interval);
      expect(source.fetchCount, 2);
      // 慢请求未返回，后续轮次跳过，避免请求堆积
      await tester.pump(interval * 2);
      expect(source.fetchCount, 2);

      source.snapshotCompleter = null;
      pending.complete(const []);
      await tester.pump();
      await tester.pump(interval);
      expect(source.fetchCount, 3);
    });

    pollingTest('fetch failure keeps polling for the next round',
        (tester) async {
      source.snapshotError = StateError('network');
      await controller.watchCoins(coins);
      expect(source.fetchCount, 1);

      source.snapshotError = null;
      await tester.pump(interval);
      expect(source.fetchCount, 2);
    });

    pollingTest('app background stops polling, foreground refetches',
        (tester) async {
      await controller.watchCoins(coins);

      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(controller.isPolling, isFalse);
      await tester.pump(interval * 2);
      expect(source.fetchCount, 1);

      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(source.fetchCount, 2);
      expect(controller.isPolling, isTrue);
    });

    pollingTest('returning to foreground while paused does not poll',
        (tester) async {
      await controller.watchCoins(coins);
      controller.pause();

      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump(interval);
      expect(source.fetchCount, 1);
      expect(controller.isPolling, isFalse);
    });

    pollingTest('source without interval fetches once and never polls',
        (tester) async {
      source.pollInterval = null;
      await controller.watchCoins(coins);

      await tester.pump(interval * 3);
      expect(source.fetchCount, 1);
      expect(controller.isPolling, isFalse);
    });

    pollingTest('empty watch list stops polling', (tester) async {
      await controller.watchCoins(coins);
      await controller.watchCoins(const []);

      expect(controller.isPolling, isFalse);
      await tester.pump(interval * 2);
      expect(source.fetchCount, 1);
    });
  });

  testWidgets('extended-only change is applied on the next poll',
      (tester) async {
    final source = FakeQuoteSource()..pollInterval = interval;
    final controller = MSXNewsPointQuoteController(source: source);
    MSXNewsPointQuote quote(String extended) => MSXNewsPointQuote(
          symbolKey: 'aapl.m_usdt',
          close: '186.64',
          changeRate: '0.0278',
          marketSession: 'pre_market',
          extendedClose: extended,
          extendedChangeRate: '-0.05',
        );
    source.snapshot = [quote('176.84')];
    await controller.watchCoins(coins);
    expect(controller.quotes['aapl.m_usdt']?.extendedClose, '176.84');

    // 盘前常规价不变、只有扩展价变化时，也要刷新
    source.snapshot = [quote('176.87')];
    await tester.pump(interval);
    expect(controller.quotes['aapl.m_usdt']?.extendedClose, '176.87');
    controller.pause();
  });

  group('quote keys by coin type', () {
    test('us stock spot keeps plain key, other types are prefixed', () {
      expect(msxNewsPointQuoteKey('AAPL.M-USDT', 1), 'aapl.m_usdt');
      expect(msxNewsPointQuoteKey('GOOGL', 3), '3:googl');
      expect(const MSXNewsPointCoinRef('ETHUSDT', 2).quoteKey, '2:ethusdt');
      expect(const MSXNewsPointQuote(symbolKey: 'googl', coinType: 3).quoteKey,
          '3:googl');
    });

    test('coin-data parsing keeps coin_type for the cache key', () {
      final quote = msxNewsPointQuoteFromCoinData(
          {'coin': 'ETHUSDT', 'coin_type': 2, 'current_price': 2102.51});
      expect(quote?.coinType, 2);
      expect(quote?.quoteKey, '2:ethusdt');
    });

    testWidgets('same symbol of different types does not overwrite',
        (tester) async {
      final source = FakeQuoteSource()..pollInterval = interval;
      final controller = MSXNewsPointQuoteController(source: source);
      source.snapshot = const [
        MSXNewsPointQuote(symbolKey: 'googl', close: '170', coinType: 1),
        MSXNewsPointQuote(symbolKey: 'googl', close: '171', coinType: 3),
        MSXNewsPointQuote(symbolKey: 'ethusdt', close: '2102', coinType: 2),
        // 未关注的类型不写入
        MSXNewsPointQuote(symbolKey: 'ethusdt', close: '1', coinType: 5),
      ];
      await controller.watchCoins(const [
        MSXNewsPointCoinRef('GOOGL', 1),
        MSXNewsPointCoinRef('GOOGL', 3),
        MSXNewsPointCoinRef('ETHUSDT', 2),
        MSXNewsPointCoinRef('ETHUSDT', 2),
      ]);

      // 重复标的只请求一次，并按各自类型码请求
      expect(source.lastCoins.map((c) => '${c.symbol}/${c.coinType}'),
          ['GOOGL/1', 'GOOGL/3', 'ETHUSDT/2']);
      expect(controller.quotes['googl']?.close, '170');
      expect(controller.quotes['3:googl']?.close, '171');
      expect(controller.quotes['2:ethusdt']?.close, '2102');
      expect(controller.quotes.containsKey('5:ethusdt'), isFalse);
      controller.pause();
    });
  });

  testWidgets('controller removed from Get stops polling', (tester) async {
    final source = FakeQuoteSource()..pollInterval = interval;
    final controller = Get.put(
      MSXNewsPointQuoteController(source: source),
      tag: 'news_point_polling_test',
    );
    await controller.watchCoins(coins);
    expect(controller.isPolling, isTrue);

    // onClose 释放定时器与生命周期监听
    Get.delete<MSXNewsPointQuoteController>(tag: 'news_point_polling_test');
    expect(controller.isPolling, isFalse);
    await tester.pump(interval * 2);
    expect(source.fetchCount, 1);
  });
}
