import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

void main() {
  const epoch = 1800000000000;
  // 所有业务入口共享该门禁；用测试时钟和可控 Future 隔离接口及实际系统时间。
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached
  ]) {
    testWidgets(
        '$state stops ticks and resumes immediately without duplicate calls',
        (tester) async {
      final started = tester.binding.clock.now();
      int elapsed() =>
          tester.binding.clock.now().difference(started).inMilliseconds;
      final request = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
          home: MSXPerpetualFundingCountdown(
        symbol: 'btc_usdt',
        nextCollectionTime: epoch + 2000,
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        refresh: () {
          calls++;
          return request.future;
        },
        builder: (_, text) => Text(text),
      )));
      expect(find.text('00:00:02'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('00:00:02'), findsOneWidget);
      expect(calls, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('00:00:00'), findsOneWidget);
      expect(calls, 1);
      for (var i = 0; i < 3; i++) {
        tester.binding.handleAppLifecycleStateChanged(state);
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
      }
      expect(calls, 1);
      request.complete();
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('TickerMode cache stops and resumes a still-mounted countdown',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    var calls = 0;
    final request = Completer<void>();
    await tester.pumpWidget(MaterialApp(
        home: ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (_, enabled, child) =>
          TickerMode(enabled: enabled, child: child!),
      child: MSXPerpetualFundingCountdown(
        symbol: 'btc_usdt',
        nextCollectionTime: epoch + 2000,
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        refresh: () {
          calls++;
          return request.future;
        },
        builder: (_, text) => Text(text),
      ),
    )));
    visible.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 0);
    visible.value = true;
    await tester.pump();
    expect(calls, 1);
    expect(find.text('00:00:00'), findsOneWidget);
    request.complete();
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('route push stops funding until pop and uses current local time',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final navigator = GlobalKey<NavigatorState>();
    var calls = 0;
    final request = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: MSXPerpetualFundingCountdown(
        symbol: 'btc_usdt',
        nextCollectionTime: epoch + 2000,
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        refresh: () {
          calls++;
          return request.future;
        },
        builder: (_, text) => Text(text),
      ),
    ));
    unawaited(navigator.currentState!.push(PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => const Scaffold(body: Text('covered')),
    )));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 0);
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
    expect(find.text('00:00:00'), findsOneWidget);
    request.complete();
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('real lifecycle PageView cache pauses the unselected page',
      (tester) async {
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    final controller = PageController();
    addTearDown(controller.dispose);
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final calls = [0, 0];
    final requests = [Completer<void>(), Completer<void>()];
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [observer],
      home: PageViewLifecycleWrapper(
          child: PageView(
        controller: controller,
        children: [
          for (var i = 0; i < 2; i++)
            ChildPageLifecycleWrapper(
              index: i,
              wantKeepAlive: true,
              child: MSXPerpetualFundingCountdown(
                symbol: 'symbol_$i',
                nextCollectionTime: epoch + 2000,
                now: () =>
                    DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
                elapsedMilliseconds: elapsed,
                refresh: () {
                  calls[i]++;
                  return requests[i].future;
                },
                builder: (_, text) => Text('page$i:$text'),
              ),
            )
        ],
      )),
    ));
    await tester.pump();
    controller.jumpToPage(1);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(calls, [0, 1]);
    controller.jumpToPage(0);
    await tester.pump();
    expect(calls, [1, 1]);
    for (final request in requests) {
      request.complete();
    }
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    expect(calls, [1, 1]);
    expect(tester.takeException(), isNull);
  });
}
