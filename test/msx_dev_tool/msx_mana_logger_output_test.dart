import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_mana/src/plugins/mana_logger/log_item_widget.dart';
import 'package:flutter_mana/src/plugins/mana_logger/log_list_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:msx/msx_common/logger.dart' as app_logging;
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

// 隔离终端输出，同时断言控制台与查看器收到的是真实级别事件，而非文本匹配。
class _MemoryOutput extends LogOutput {
  final events = <OutputEvent>[];
  @override
  void output(OutputEvent event) => events.add(event);
}

void main() {
  setUp(() => ManaLoggerCollector().clear());
  tearDown(() => ManaLoggerCollector().clear());

  test('enabled Logger sends each level once to both console and Mana',
      () async {
    final console = _MemoryOutput();
    final logger = app_logging.createAppLogger(
        collectForMana: true, consoleOutput: console);
    await logger.init;
    addTearDown(logger.close);
    logger.d('debug fixture');
    logger.i('info fixture');
    logger.w('warning fixture');
    logger.e('error fixture');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    expect(console.events.map((e) => e.level),
        [Level.debug, Level.info, Level.warning, Level.error]);
    expect(ManaLoggerCollector().logs.value.map((e) => e.level),
        [Level.debug, Level.info, Level.warning, Level.error]);
    expect(
        identical(console.events.last, ManaLoggerCollector().logs.value.last),
        isTrue);
  });

  test('ordinary Logger keeps console output without collecting into Mana',
      () async {
    final console = _MemoryOutput();
    final logger = app_logging.createAppLogger(consoleOutput: console);
    await logger.init;
    addTearDown(logger.close);
    logger.e('ordinary fixture');
    expect(console.events.single.level, Level.error);
    expect(ManaLoggerCollector().logs.value, isEmpty);
  });

  test(
      'recreating enabled Logger does not register duplicate global collectors',
      () async {
    final first = app_logging.createAppLogger(
        collectForMana: true, consoleOutput: _MemoryOutput());
    final second = app_logging.createAppLogger(
        collectForMana: true, consoleOutput: _MemoryOutput());
    await Future.wait([first.init, second.init]);
    addTearDown(first.close);
    addTearDown(second.close);
    first.e('first fixture');
    second.e('second fixture');
    await Future<void>.delayed(const Duration(milliseconds: 110));
    expect(ManaLoggerCollector().logs.value.map((e) => e.origin.message),
        ['first fixture', 'second fixture']);
  });

  test('invalid WS times reach real error events without injected error sink',
      () async {
    final previous = app_logging.logger;
    final logger = app_logging.createAppLogger(
        collectForMana: true, consoleOutput: _MemoryOutput());
    await logger.init;
    app_logging.logger = logger;
    addTearDown(() async {
      app_logging.logger = previous;
      await logger.close();
    });
    for (final time in [null, 0, -1, 'secret-value']) {
      MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime({
        'symbol': 'btc_usdt',
        'positionSide': 'LONG',
        'positionSize': '0',
        if (time != null) 'updatedTime': time,
        'token': 'fake-secret-token',
      }, socketType: 'futures-u', wsTrace: 'position-ws-test');
    }
    await Future<void>.delayed(const Duration(milliseconds: 110));
    final errors =
        ManaLoggerCollector().logs.value.where((e) => e.level == Level.error);
    expect(errors, hasLength(4));
    for (final event in errors) {
      expect(event.origin.message,
          contains('position.websocket.invalid-updated-time'));
      expect(event.origin.message, contains('wsTrace=position-ws-test'));
      expect(event.origin.message, isNot(contains('secret')));
    }
    MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime({
      'symbol': 'btc_usdt',
      'positionSide': 'LONG',
      'positionSize': '2',
      'updatedTime': 1793419296874,
    }, socketType: 'futures-u');
    expect(
        ManaLoggerCollector().logs.value.where((e) => e.level == Level.error),
        hasLength(4));
  });

  testWidgets('Error view displays invalid-time WS and excludes Debug and Info',
      (tester) async {
    final previousDebugPrint = debugPrint;
    ManaLoggerCollector.redirectDebugPrint();
    try {
      final previous = app_logging.logger;
      final logger = app_logging.createAppLogger(
          collectForMana: true, consoleOutput: _MemoryOutput());
      await logger.init;
      app_logging.logger = logger;
      final scroll = ScrollController();
      addTearDown(() async {
        app_logging.logger = previous;
        scroll.dispose();
        await logger.close();
      });
      // 使用查看器实际的级别筛选组件，验证数据更新后 Error 列表的可见内容。
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Column(children: [
        LogListView(
            scrollController: scroll,
            selectedLevel: 'Error',
            filterKeywords: '',
            filterEnabled: false,
            onLogsUpdated: () {}),
      ]))));
      logger.d('[ERROR] debug text must remain Debug');
      logger.i('ordinary info');
      MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime({
        'symbol': 'btc_usdt',
        'positionSide': 'LONG',
        'positionSize': '500',
      }, socketType: 'futures-u', wsTrace: 'position-ws-ui');
      await tester.pumpAndSettle();
      final rows =
          tester.widgetList<LogItemWidget>(find.byType(LogItemWidget)).toList();
      expect(rows, hasLength(1));
      expect(rows.single.log.level, Level.error);
      expect(rows.single.log.origin.message,
          contains('position.websocket.invalid-updated-time'));
      expect(rows.single.log.origin.message, contains('positionSize=500'));
      expect(find.text('ERROR'), findsOneWidget);
      expect(find.textContaining('debug text must remain'), findsNothing);
      expect(find.text('ordinary info'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      // Widget 测试在 tearDown 前检查全局调试变量，需在测试体结束前还原。
      debugPrint = previousDebugPrint;
    }
  });
}
