import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

void main() {
  const epoch = 1800000000000;

  // 纯本地模式首次挂载直接显示；本机改时后重新计算，不等待校时或 RTT。
  testWidgets(
      'local time displays immediately and recomputes after device clock changes',
      (tester) async {
    final started = tester.binding.clock.now();
    var offset = 0;
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final request = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: MSXPerpetualFundingCountdown(
      symbol: 'BTCUSDT',
      nextCollectionTime: epoch + 10000,
      now: () =>
          DateTime.fromMillisecondsSinceEpoch(epoch + elapsed() + offset),
      elapsedMilliseconds: elapsed,
      refresh: () {
        calls++;
        return request.future;
      },
      builder: (context, text) => Text(text),
    )));
    expect(find.text('00:00:10'), findsOneWidget);
    offset = -6000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:15'), findsOneWidget);
    offset = 90000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00:00'), findsOneWidget);
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
    request.complete();
    await tester.pump(Duration.zero);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'device clock jump cannot bypass the two-second request retry interval',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    var offset = 0;
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: MSXPerpetualFundingCountdown(
      symbol: 'BTCUSDT',
      nextCollectionTime: epoch + 1000,
      now: () =>
          DateTime.fromMillisecondsSinceEpoch(epoch + elapsed() + offset),
      elapsedMilliseconds: elapsed,
      refresh: () async {
        calls++;
      },
      builder: (context, text) => Text(text),
    )));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    offset = const Duration(hours: 1).inMilliseconds;
    await tester.pump(const Duration(milliseconds: 1999));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'new short period is not delayed by the previous period retry deadline',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    final deadline = ValueNotifier(epoch + 1000);
    addTearDown(deadline.dispose);
    var calls = 0;
    final secondRequest = Completer<void>();
    await tester.pumpWidget(MaterialApp(
        home: ValueListenableBuilder<int>(
      valueListenable: deadline,
      builder: (context, value, child) => MSXPerpetualFundingCountdown(
        symbol: 'BTCUSDT',
        nextCollectionTime: value,
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        refresh: () async {
          calls++;
          if (calls == 1) {
            deadline.value = epoch + elapsed() + 1000;
          } else {
            await secondRequest.future;
          }
        },
        builder: (context, text) => Text(text),
      ),
    )));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    expect(find.text('00:00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    expect(find.text('00:00:00'), findsOneWidget);
    secondRequest.complete();
    await tester.pump(Duration.zero);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
