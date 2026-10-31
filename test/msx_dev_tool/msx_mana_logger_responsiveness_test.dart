import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_mana/src/plugins/mana_logger/log_item_widget.dart';
import 'package:flutter_mana/src/plugins/mana_logger/log_list_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

OutputEvent _event(dynamic message, [Level level = Level.error]) =>
    OutputEvent(LogEvent(level, message), []);

void main() {
  setUp(() => ManaLoggerCollector().clear());
  tearDown(() => ManaLoggerCollector().clear());

  testWidgets(
      'Error rows accept FlutterErrorDetails, exceptions, maps and null',
      (tester) async {
    // Logger 支持对象消息；Error 页不能因 length/substring 类型错误再触发自身错误日志。
    final messages = <dynamic>[
      FlutterErrorDetails(exception: StateError('fixture error details')),
      StateError('fixture state error'),
      {'kind': 'fixture-map'},
      42,
      null,
    ];
    for (final message in messages) {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LogItemWidget(
                  key: UniqueKey(), index: 0, log: _event(message)))));
      expect(tester.takeException(), isNull);
      expect(find.text('ERROR'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'burst logging coalesces notifications and clear cancels pending batch',
      (tester) async {
    final collector = ManaLoggerCollector();
    var notifications = 0;
    void listener() => notifications++;
    collector.logs.addListener(listener);
    addTearDown(() => collector.logs.removeListener(listener));
    for (var i = 0; i < 3000; i++) {
      collector.output(_event('fixture-$i'));
    }
    // 采集不应逐条同步通知 UI，否则在错误报告/构建期间可能形成递归反馈。
    expect(notifications, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(notifications, 1);
    expect(collector.logs.value, hasLength(2500));
    expect(collector.logs.value.first.origin.message, 'fixture-500');
    expect(collector.logs.value.last.origin.message, 'fixture-2999');
    collector.output(_event('pending fixture'));
    collector.clear();
    final afterClear = notifications;
    await tester.pump(const Duration(milliseconds: 200));
    expect(collector.logs.value, isEmpty);
    expect(notifications, afterClear);
  });

  testWidgets(
      'unrelated debug floods do not auto-scroll Error list and disposed callback is safe',
      (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var updates = 0;
    Widget view() => MaterialApp(
            home: Scaffold(
                body: Column(children: [
          LogListView(
              scrollController: scroll,
              selectedLevel: 'Error',
              filterKeywords: '',
              filterEnabled: false,
              onLogsUpdated: () => updates++),
        ])));
    await tester.pumpWidget(view());
    final initial = updates;
    for (var i = 0; i < 1000; i++) {
      ManaLoggerCollector().output(_event('debug-$i', Level.debug));
    }
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(updates, initial);
    ManaLoggerCollector().output(_event('visible error'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('visible error'), findsOneWidget);
    expect(updates, initial + 1);
    await tester.pumpWidget(const SizedBox.shrink());
    ManaLoggerCollector().output(_event('after dispose'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(updates, initial + 1);
  });
  testWidgets(
      'full viewer switches Error during a burst, clears and closes without error feedback',
      (tester) async {
    final previousDebugPrint = debugPrint;
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    try {
      // 使用实际 Error 标签与父层滚动回调，覆盖此前仅测列表组件遗漏的页面链路。
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: ManaLogger())));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Error'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      ManaLoggerCollector().output(_event(
          FlutterErrorDetails(exception: StateError('fixture details'))));
      ManaLoggerCollector().output(_event({'kind': 'fixture error map'}));
      for (var i = 0; i < 3000; i++) {
        ManaLoggerCollector().output(_event('debug-$i', Level.debug));
      }
      ManaLoggerCollector().output(_event(StateError('fixture final error')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('fixture final error'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Debug'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Error'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.block_flipped));
      await tester.pumpAndSettle();
      expect(ManaLoggerCollector().logs.value, isEmpty);
      expect(tester.takeException(), isNull);
      ManaLoggerCollector().output(_event('pending before close'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      ManaLoggerCollector().clear();
      debugPrint = previousDebugPrint;
    }
  });
}
