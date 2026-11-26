import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_metrics.dart';

const _channel = MethodChannel('msx/dev_tool_metrics');
const _metricsKey = ValueKey('metrics');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    ManaPluginManager.instance.setManaPluginManagerVisibility(false);
  });

  testWidgets('samples the visible ball and preserves tap and drag',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var samples = 0;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'sampleCpu');
      return _counters(++samples);
    });

    await tester.pumpWidget(_app());
    await tester.pump();
    expect(samples, 1);
    expect(find.text('CPU —'), findsOneWidget);
    expect(find.text('0 FPS', findRichText: true), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('CPU 10%'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ MiB$')), findsOneWidget);

    final ball = find.byKey(_metricsKey);
    expect(
      find.descendant(of: ball, matching: find.byType(CustomPaint)),
      findsNothing,
    );
    final initial = tester.getCenter(ball);
    await tester.dragFrom(initial, const Offset(-600, 0));
    await tester.pump();
    expect(tester.getCenter(ball).dx, lessThan(initial.dx));

    await tester.tap(ball);
    await tester.pumpAndSettle();
    expect(find.text('测试面板'), findsOneWidget);

    await tester.pumpWidget(_app(enabled: false));
    await tester.pump();
    final beforeDisable = samples;
    await tester.pump(const Duration(seconds: 3));
    expect(samples, beforeDisable);
    expect(ball, findsNothing);
  });

  testWidgets('pauses in the background and resumes with a fresh CPU baseline',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var samples = 0;
    final pending = Completer<Map<String, int>>();
    messenger.setMockMethodCallHandler(_channel, (_) async {
      samples++;
      return samples == 2 ? pending.future : _counters(samples);
    });

    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(samples, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    pending.complete(_counters(2));
    await tester.pump(const Duration(seconds: 3));
    expect(samples, 2);
    expect(find.text('CPU 10%'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(samples, 3);
    expect(find.text('CPU —'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(samples, 4);
    expect(find.text('CPU 10%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('fits FPS, CPU and memory in the existing 50px ball',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var samples = 0;
    messenger.setMockMethodCallHandler(_channel, (_) async {
      samples++;
      return {
        'cpuMicros': samples * 4000000,
        'wallMicros': samples * 1000000,
        'cores': 4,
      };
    });

    await tester.pumpWidget(_standaloneMetrics(textScale: 1.8));
    final report = tester.binding.platformDispatcher.onReportTimings!;
    report(_frameTimings(120, start: 2000000));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    final ball = tester.getRect(find.byKey(_metricsKey));
    expect(ball.size, const Size.square(50));
    final metrics = [
      find.text('120 FPS', findRichText: true),
      find.text('CPU 100%'),
      find.text('1130 MiB'),
    ];
    var previousBottom = ball.top;
    for (final metric in metrics) {
      final rect = tester.getRect(metric);
      expect(rect.top, greaterThanOrEqualTo(previousBottom));
      expect((rect.topLeft - ball.center).distance, lessThan(ball.width / 2));
      expect(
          (rect.bottomRight - ball.center).distance, lessThan(ball.width / 2));
      previousBottom = rect.bottom;
    }
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0 FPS', findRichText: true), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('colors only the FPS number by the 60 FPS thresholds',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(_standaloneMetrics(textScale: 1));
    final report = tester.binding.platformDispatcher.onReportTimings!;

    void expectFpsColor(int fps, Color color) {
      final readout = tester.widget<Text>(
        find.byWidgetPredicate((widget) =>
            widget is Text && widget.textSpan?.toPlainText() == '$fps FPS'),
      );
      final span = readout.textSpan! as TextSpan;
      expect(span.style?.color, color);
      expect(span.children!.single.style?.color, const Color(0xFF475569));
    }

    expectFpsColor(0, const Color(0xFF475569));
    const colors = {
      44: Color(0xFFB91C1C),
      45: Color(0xFF92400E),
      53: Color(0xFF92400E),
      54: Color(0xFF166534),
      120: Color(0xFF166534),
    };
    var start = 2000000;
    for (final entry in colors.entries) {
      report(_frameTimings(entry.key, start: start));
      start += 2000000;
      await tester.pump(const Duration(seconds: 1));
      expectFpsColor(entry.key, entry.value);
    }
    await tester.pump(const Duration(milliseconds: 500));
    expectFpsColor(0, const Color(0xFF475569));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps a minimum visible fill for nonzero CPU', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var cpu = 0;
    var cpuMicros = 0;
    var wallMicros = 0;
    var memory = 1130;
    messenger.setMockMethodCallHandler(_channel, (_) async {
      cpuMicros += cpu * 40000;
      wallMicros += 1000000;
      return {'cpuMicros': cpuMicros, 'wallMicros': wallMicros, 'cores': 4};
    });

    Future<void> sample() async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    await tester.pumpWidget(_standaloneMetrics(
      textScale: 1,
      readResidentBytes: () => memory * 1024 * 1024,
    ));
    final meter = find.descendant(
      of: find.byKey(_metricsKey),
      matching: find.byType(FractionallySizedBox),
    );
    final fill = find.descendant(of: meter, matching: find.byType(ColoredBox));
    expect(meter, findsNothing);
    await sample();
    expect(find.text('CPU 0%'), findsOneWidget);
    expect(meter, findsNothing);

    cpu = 3;
    await sample();
    expect(find.text('CPU 3%'), findsOneWidget);
    final lowLevel = tester.getRect(fill);
    expect(lowLevel.height, closeTo(46 * 0.10, 0.001));
    expect(lowLevel.bottom, tester.getRect(find.byKey(_metricsKey)).bottom - 2);

    memory = 2000;
    await sample();
    expect(find.text('2000 MiB'), findsOneWidget);
    expect(tester.getRect(fill), lowLevel);

    cpu = 10;
    await sample();
    expect(find.text('CPU 10%'), findsOneWidget);
    expect(tester.getRect(fill), lowLevel);

    cpu = 65;
    await sample();
    expect(find.text('CPU 65%'), findsOneWidget);
    final highLevel = tester.getRect(fill);
    expect(highLevel.height, closeTo(46 * 0.65, 0.001));
    expect(highLevel.bottom, lowLevel.bottom);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(fill), highLevel);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

List<FrameTiming> _frameTimings(int fps, {required int start}) =>
    List.generate(fps, (index) {
      final end = start + index * (Duration.microsecondsPerSecond ~/ fps);
      return FrameTiming(
        vsyncStart: end - 4000,
        buildStart: end - 3000,
        buildFinish: end - 2000,
        rasterStart: end - 1000,
        rasterFinish: end,
        rasterFinishWallTime: end,
      );
    });

Map<String, int> _counters(int sample) => {
      'cpuMicros': sample * 400000,
      'wallMicros': sample * 1000000,
      'cores': 4,
    };

Widget _app({bool enabled = true}) => ManaWidget(
      enable: enabled,
      floatingButtonContent: const MSXDevToolMetrics(key: _metricsKey),
      panelFooter: const Text('测试面板'),
      child: const MaterialApp(home: Scaffold()),
    );

Widget _standaloneMetrics({
  required double textScale,
  int Function()? readResidentBytes,
}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: Center(
            child: SizedBox.square(
              dimension: 50,
              child: MSXDevToolMetrics(
                key: _metricsKey,
                readResidentBytes:
                    readResidentBytes ?? () => 1130 * 1024 * 1024,
              ),
            ),
          ),
        ),
      ),
    );
