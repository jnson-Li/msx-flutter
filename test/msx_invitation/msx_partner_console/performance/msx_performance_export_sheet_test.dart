import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_export_sheet.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import '../msx_console_test_app.dart';

final _now = DateTime(2026, 10, 26, 14, 30);

/// 可控的导出任务数据源：记录创建参数和查询次数，按预设返回任务列表。
class _FakeExportSource extends MSXConsolePerformanceMockDataSource {
  final List<MSXConsoleDateRange> created = [];
  List<MSXConsoleExportTask> tasks = [];
  MSXConsoleExportCreateResult result = MSXConsoleExportCreateResult.created;
  int fetchCount = 0;

  /// 非空时首屏查询挂起，便于断言加载态
  Future<List<MSXConsoleExportTask>>? pendingFetch;

  @override
  Future<MSXConsoleExportCreateResult> createExportTask(
    MSXConsoleExportBiz biz,
    MSXConsoleDateRange range,
  ) async {
    created.add(range);
    return result;
  }

  @override
  Future<List<MSXConsoleExportTask>> fetchExportTasks(
    MSXConsoleExportBiz biz,
  ) async {
    fetchCount++;
    if (pendingFetch != null) {
      return pendingFetch!;
    }
    return tasks;
  }
}

MSXConsoleExportTask _task(String id, MSXConsoleExportTaskStatus status) =>
    MSXConsoleExportTask(
      id: id,
      status: status,
      biz: MSXConsoleExportBiz.partner,
      start: DateTime(2026, 10, 20),
      end: DateTime(2026, 10, 26),
      appliedAt: DateTime(2026, 10, 26, 10),
      downloadUrl: 'https://cdn.example.com/$id.xlsx',
    );

Future<void> _pumpPanel(WidgetTester tester, _FakeExportSource source) =>
    pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXPerformanceExportPanel(
          title: '合伙人数据',
          tasks: MSXConsoleExportTasks(source, MSXConsoleExportBiz.partner),
          now: () => _now,
          onClose: () {},
        ),
      ),
    );

/// 卸载浮层，停止轮询定时器
Future<void> _unmount(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox.shrink());

void main() {
  final opened = <Uri>[];
  late MSXConsoleUrlOpener original;

  setUp(() {
    opened.clear();
    original = MSXPerformanceExportPanel.openUrl;
    MSXPerformanceExportPanel.openUrl = (uri) async {
      opened.add(uri);
      return true;
    };
  });

  tearDown(() => MSXPerformanceExportPanel.openUrl = original);

  testWidgets('首屏加载中展示 Logo loading，不使用蓝色转圈', (tester) async {
    await setUpConsoleTest(tester);
    final pending = Completer<List<MSXConsoleExportTask>>();
    final source = _FakeExportSource()..pendingFetch = pending.future;
    await pumpConsoleFrames(
      tester,
      Scaffold(
        body: MSXPerformanceExportPanel(
          title: '合伙人数据',
          tasks: MSXConsoleExportTasks(source, MSXConsoleExportBiz.partner),
          now: () => _now,
          onClose: () {},
        ),
      ),
    );

    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    pending.complete(const []);
    await tester.pumpAndSettle();
    await _unmount(tester);
  });

  testWidgets('默认近 7 天：立即生成提交包含今天的 7 天范围，并刷新生成列表', (tester) async {
    await setUpConsoleTest(tester);
    final source = _FakeExportSource();
    await _pumpPanel(tester, source);
    final l10n = consoleL10n(tester);
    expect(find.byKey(MSXPerformanceExportPanel.emptyKey), findsOneWidget);
    expect(source.fetchCount, 1);

    source.tasks = [_task('1', MSXConsoleExportTaskStatus.success)];
    await tester.tap(find.byKey(MSXPerformanceExportPanel.generateKey));
    await tester.pumpAndSettle();

    final range = source.created.single;
    expect(range.start, DateTime(2026, 10, 20));
    expect(range.end, DateTime(2026, 10, 26));
    expect(source.fetchCount, 2);
    expect(find.text('2026-10-20 ~ 2026-10-26'), findsOneWidget);
    expect(find.text(l10n.partner_console_export_generated), findsOneWidget);

    await tester.tap(find.byKey(MSXPerformanceExportPanel.downloadKey('1')));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse('https://cdn.example.com/1.xlsx')]);
    await _unmount(tester);
  });

  testWidgets('近 30 天提交 30 天范围；次数用尽时不报错并照常刷新列表', (tester) async {
    await setUpConsoleTest(tester);
    final source = _FakeExportSource()
      ..result = MSXConsoleExportCreateResult.limitReached;
    await _pumpPanel(tester, source);
    final l10n = consoleL10n(tester);

    await tester.tap(find.text(l10n.last_month));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXPerformanceExportPanel.generateKey));
    await tester.pumpAndSettle();

    expect(source.created.single.start, DateTime(2026, 9, 27));
    expect(source.created.single.end, DateTime(2026, 10, 26));
    expect(source.fetchCount, 2);
    await _unmount(tester);
  });

  testWidgets('生成中和失败的任务不能下载；浮层打开时每 5 秒刷新，关闭后停止', (tester) async {
    await setUpConsoleTest(tester);
    final source = _FakeExportSource()
      ..tasks = [
        _task('p', MSXConsoleExportTaskStatus.pending),
        _task('f', MSXConsoleExportTaskStatus.failed),
      ];
    await _pumpPanel(tester, source);
    final l10n = consoleL10n(tester);
    expect(find.text(l10n.partner_console_export_generating), findsOneWidget);
    expect(
        find.text(l10n.partner_console_export_generate_failed), findsOneWidget);

    await tester.tap(find.byKey(MSXPerformanceExportPanel.downloadKey('p')));
    await tester.tap(find.byKey(MSXPerformanceExportPanel.downloadKey('f')));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);

    expect(source.fetchCount, 1);
    await tester.pump(MSXPerformanceExportPanel.pollInterval);
    expect(source.fetchCount, 2);
    await tester.pump(MSXPerformanceExportPanel.pollInterval);
    expect(source.fetchCount, 3);

    await _unmount(tester);
    await tester.pump(MSXPerformanceExportPanel.pollInterval * 3);
    expect(source.fetchCount, 3);
  });

  testWidgets('导出按钮打开浮层，标题为对应数据类型', (tester) async {
    await setUpConsoleTest(tester);
    final source = _FakeExportSource();
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXPerformanceExportButton(
          tasks:
              MSXConsoleExportTasks(source, MSXConsoleExportBiz.partnerClient),
        ),
      ),
    );
    final l10n = consoleL10n(tester);

    await tester.tap(find.byKey(MSXPerformanceExportButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text(l10n.partner_console_export_partner_client_data),
        findsOneWidget);
    expect(find.byType(MSXPerformanceExportPanel), findsOneWidget);
    await _unmount(tester);
  });
}
