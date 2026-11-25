import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  test(
      'all futures markets share the funding rule and delivery dates stay separate',
      () {
    const futuresMarkets = {
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
      MSXKlineMarketType.deUType,
      MSXKlineMarketType.deCType,
      MSXKlineMarketType.forceType,
      MSXKlineMarketType.rwaFutures,
    };
    for (final market in MSXKlineMarketType.values) {
      expect(usesFuturesFundingCountdown(market, isDelivery: false),
          futuresMarkets.contains(market),
          reason: market.name);
      expect(usesFuturesFundingCountdown(market, isDelivery: true), isFalse,
          reason: 'delivery date: ${market.name}');
    }
  });

  // 挂载生产倒计时组件并使用 Flutter 测试时钟；请求用 Future 控制，无外部网络。
  Future<void> show(
    WidgetTester tester, {
    required int deadline,
    required Future<void> Function() refresh,
    String symbol = 'BTCUSDT',
    DateTime Function()? now,
  }) =>
      tester.pumpWidget(MaterialApp(
        home: MSXPerpetualFundingCountdown(
          symbol: symbol,
          nextCollectionTime: deadline,
          refresh: refresh,
          now: now ?? tester.binding.clock.now,
          elapsedMilliseconds: () =>
              tester.binding.clock.now().millisecondsSinceEpoch,
          builder: (context, text) => Text(text),
        ),
      ));

  testWidgets(
      'display floors seconds but refresh waits for the actual deadline',
      (tester) async {
    final deadline = tester.binding.clock.now().millisecondsSinceEpoch + 1500;
    final request = Completer<void>();
    var calls = 0;
    await show(tester, deadline: deadline, refresh: () {
      calls++;
      return request.future;
    });
    expect(find.text('00:00:01'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('00:00:01'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 998));
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 1); // 不再固定等待两秒才发请求。
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 1); // 慢响应期间每秒计时不会创建并发请求。
    request.complete();
    await tester.pump(Duration.zero);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'subsecond initial display waits until expiry and retries failure',
      (tester) async {
    final deadline = tester.binding.clock.now().millisecondsSinceEpoch + 800;
    var calls = 0;
    await show(tester, deadline: deadline, refresh: () async {
      calls++;
      throw StateError('offline');
    });
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 799));
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 1);
    expect(find.text('00:00:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 2);
    expect(find.text('00:00:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'new period response updates display without waiting another tick',
      (tester) async {
    final deadline = ValueNotifier<int>(
        tester.binding.clock.now().millisecondsSinceEpoch + 1000);
    addTearDown(deadline.dispose);
    final request = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: ValueListenableBuilder<int>(
        valueListenable: deadline,
        builder: (context, value, child) => MSXPerpetualFundingCountdown(
          symbol: 'BTCUSDT',
          nextCollectionTime: value,
          now: tester.binding.clock.now,
          elapsedMilliseconds: () =>
              tester.binding.clock.now().millisecondsSinceEpoch,
          refresh: () => request.future,
          builder: (context, text) => Text(text),
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:00'), findsOneWidget);
    deadline.value =
        tester.binding.clock.now().millisecondsSinceEpoch + 28800000;
    request.complete();
    await tester.pump(Duration.zero);
    expect(find.text('08:00:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('07:59:59'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('long-lived page has no accumulated tick subtraction',
      (tester) async {
    final deadline =
        tester.binding.clock.now().millisecondsSinceEpoch + 3602000;
    await show(tester, deadline: deadline, refresh: () async {});
    await tester.pump(const Duration(hours: 1));
    expect(find.text('00:00:02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('old-cycle response retries at a bounded rate', (tester) async {
    var calls = 0;
    await show(tester,
        deadline: tester.binding.clock.now().millisecondsSinceEpoch,
        refresh: () async {
      calls++;
    });
    await tester.pump(Duration.zero);
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    expect(find.text('00:00:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed refresh does not throw or block retry', (tester) async {
    var calls = 0;
    await show(tester,
        deadline: tester.binding.clock.now().millisecondsSinceEpoch,
        refresh: () async {
      calls++;
      throw StateError('offline');
    });
    await tester.pump(Duration.zero);
    expect(calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('missing data retries real snapshots without fabricating a cycle',
      (tester) async {
    var calls = 0;
    for (final deadline in [0, -1]) {
      final before = calls;
      await show(tester, deadline: deadline, refresh: () async {
        calls++;
      });
      expect(find.text('--:--:--'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(calls, greaterThan(before));
      expect(find.text('--:--:--'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('switching symbols ignores the old request lifecycle',
      (tester) async {
    final oldRequest = Completer<void>();
    final newRequest = Completer<void>();
    var newCalls = 0;
    await show(tester,
        deadline: tester.binding.clock.now().millisecondsSinceEpoch,
        refresh: () => oldRequest.future);
    await tester.pump(Duration.zero);
    await show(tester,
        symbol: 'ETHUSDT',
        deadline: tester.binding.clock.now().millisecondsSinceEpoch + 1000,
        refresh: () {
      newCalls++;
      return newRequest.future;
    });
    oldRequest.complete();
    await tester.pump(Duration.zero);
    expect(find.text('00:00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(newCalls, 1);
    expect(find.text('00:00:00'), findsOneWidget);
    newRequest.complete();
    await tester.pump(Duration.zero);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('foreground resume recalculates elapsed time immediately',
      (tester) async {
    final request = Completer<void>();
    var clockJump = Duration.zero;
    var calls = 0;
    await show(tester,
        deadline: tester.binding.clock.now().millisecondsSinceEpoch + 10000,
        now: () => tester.binding.clock.now().add(clockJump),
        refresh: () {
          calls++;
          return request.future;
        });
    expect(find.text('00:00:10'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clockJump = const Duration(seconds: 20);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(Duration.zero);
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 1);
    request.complete();
    await tester.pump(Duration.zero);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dispose releases timer and ignores pending refresh completion',
      (tester) async {
    var calls = 0;
    final request = Completer<void>();
    await show(tester,
        deadline: tester.binding.clock.now().millisecondsSinceEpoch,
        refresh: () {
      calls++;
      return request.future;
    });
    await tester.pump(Duration.zero);
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    request.complete();
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });
}
