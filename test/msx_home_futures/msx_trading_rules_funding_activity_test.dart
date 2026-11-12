import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_trading_rules_funding_countdown.dart';

void main() {
  const epoch = 1800000000000;
  MSXTradingRulesFundingSnapshot snapshot(int deadline) =>
      MSXTradingRulesFundingSnapshot(
        symbol: 'btc_usdt',
        fundingRate: '0.58',
        nextCollectionTime: deadline,
      );

  // 规则入口覆盖初始加载、隐藏重试与返回结果，接口通过 Future 隔离。
  for (final market in ['ordinary', 'rwa', 'simulation']) {
    testWidgets(
        '$market rules do not initially load in background or hidden tab',
        (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final visible = ValueNotifier(false);
      addTearDown(visible.dispose);
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
          home: ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, selected, child) => MSXFundingVisibility(
          visible: selected,
          child: child!,
        ),
        child: MSXTradingRulesFundingCountdown(
          symbol: 'btc_usdt',
          market: market,
          now: () => DateTime.fromMillisecondsSinceEpoch(epoch),
          load: () async {
            calls++;
            return snapshot(epoch + 5000);
          },
          builder: (_, text) => Text(text),
        ),
      )));
      await tester.pump(const Duration(seconds: 10));
      expect(calls, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(calls, 0);
      visible.value = true;
      await tester.pump();
      await tester.pump();
      expect(calls, 1);
      expect(find.text('58.0000%/00:00:05'), findsOneWidget);
      visible.value = false;
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(calls, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'initial failed load retains retry limit across visibility toggles',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (_, enabled, child) =>
          MSXFundingVisibility(visible: enabled, child: child!),
      child: MSXTradingRulesFundingCountdown(
        symbol: 'btc_usdt',
        market: 'rwa',
        elapsedMilliseconds: elapsed,
        load: () async {
          calls++;
          throw StateError('unavailable');
        },
        builder: (_, text) => Text(text),
      ),
    )));
    await tester.pump();
    expect(calls, 1);
    for (var i = 0; i < 3; i++) {
      visible.value = false;
      await tester.pump();
      visible.value = true;
      await tester.pump();
    }
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 2);
    visible.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
    visible.value = true;
    await tester.pump();
    expect(calls, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pending initial response may finish hidden but starts no retry',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final request = Completer<MSXTradingRulesFundingSnapshot?>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: MSXTradingRulesFundingCountdown(
      symbol: 'btc_usdt',
      market: 'simulation',
      elapsedMilliseconds: elapsed,
      load: () {
        calls++;
        return request.future;
      },
      builder: (_, text) => Text(text),
    )));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    request.complete(null);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'hidden cycle response is retained and resume displays the new cycle',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final next = Completer<MSXTradingRulesFundingSnapshot?>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (_, selected, child) =>
          MSXFundingVisibility(visible: selected, child: child!),
      child: MSXTradingRulesFundingCountdown(
        symbol: 'btc_usdt',
        market: 'rwa',
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        load: () async {
          calls++;
          if (calls == 1) return snapshot(epoch + 1000);
          return next.future;
        },
        builder: (_, text) => Text(text),
      ),
    )));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    visible.value = false;
    await tester.pump();
    next.complete(snapshot(epoch + elapsed() + 60000));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
    visible.value = true;
    await tester.pump();
    expect(find.text('58.0000%/00:00:50'), findsOneWidget);
    expect(calls, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('58.0000%/00:00:49'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('default and explicit tab selection respect an invisible parent',
      (tester) async {
    final controller = TabController(length: 2, vsync: tester);
    addTearDown(controller.dispose);
    final parentVisible = ValueNotifier(false);
    addTearDown(parentVisible.dispose);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: DefaultTabController(
      length: 2,
      child: ValueListenableBuilder<bool>(
        valueListenable: parentVisible,
        builder: (_, selected, child) =>
            MSXFundingVisibility(visible: selected, child: child!),
        child: MSXFundingTabVisibility(
          controller: controller,
          index: 0,
          child: MSXFundingTabVisibility(
            index: 0,
            child: MSXTradingRulesFundingCountdown(
              symbol: 'btc_usdt',
              market: 'u',
              now: () => DateTime.fromMillisecondsSinceEpoch(epoch),
              load: () async {
                calls++;
                return snapshot(epoch + 1000);
              },
              builder: (_, text) => Text(text),
            ),
          ),
        ),
      ),
    )));
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 0);
    controller.index = 1;
    parentVisible.value = true;
    await tester.pump();
    expect(calls, 0);
    controller.index = 0;
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
    expect(find.text('58.0000%/00:00:01'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
