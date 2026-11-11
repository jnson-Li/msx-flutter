import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import '../msx_console_test_app.dart';

void main() {
  group('导出状态机', () {
    test('任务成功后进入完成状态', () async {
      final exporter = MSXConsoleExporter();
      final completer = Completer<void>();
      final future = exporter.run(() => completer.future);
      expect(exporter.status.value, MSXConsoleExportStatus.processing);

      completer.complete();
      expect(await future, isTrue);
      expect(exporter.status.value, MSXConsoleExportStatus.done);
    });

    test('任务失败后进入失败状态', () async {
      final exporter = MSXConsoleExporter();
      await exporter.run(() async => throw StateError('io'));
      expect(exporter.status.value, MSXConsoleExportStatus.failed);
    });

    test('生成中再次导出会被忽略，失败后可以重新导出', () async {
      final exporter = MSXConsoleExporter();
      final completer = Completer<void>();
      var calls = 0;
      final first = exporter.run(() {
        calls++;
        return completer.future;
      });
      expect(await exporter.run(() async => calls++), isFalse);
      completer.completeError(StateError('io'));
      await first;
      expect(calls, 1);

      expect(await exporter.run(() async => calls++), isTrue);
      expect(calls, 2);
      expect(exporter.status.value, MSXConsoleExportStatus.done);
    });
  });

  testWidgets('点击导出依次提示生成中和完成，生成中按钮为加载态', (tester) async {
    await setUpConsoleTest(tester);
    final exporter = MSXConsoleExporter();
    final completer = Completer<void>();
    final notified = <MSXConsoleExportStatus>[];
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleExportButton(
          exporter: exporter,
          task: () => completer.future,
          notifier: (_, status) => notified.add(status),
        ),
      ),
    );
    final l10n = consoleL10n(tester);
    expect(find.text(l10n.partner_console_export), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleExportButton.buttonKey));
    await tester.pump();
    expect(notified, [MSXConsoleExportStatus.processing]);
    expect(
      tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).loading,
      isTrue,
    );

    await tester.tap(find.byKey(MSXConsoleExportButton.buttonKey));
    await tester.pump();
    expect(notified, [MSXConsoleExportStatus.processing]);

    completer.complete();
    await tester.pump();
    await tester.pump();
    expect(notified, [
      MSXConsoleExportStatus.processing,
      MSXConsoleExportStatus.done,
    ]);
    expect(
      tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).loading,
      isFalse,
    );
  });

  testWidgets('导出失败时提示失败', (tester) async {
    await setUpConsoleTest(tester);
    final notified = <MSXConsoleExportStatus>[];
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleExportButton(
          exporter: MSXConsoleExporter(),
          task: () async => throw StateError('io'),
          notifier: (_, status) => notified.add(status),
        ),
      ),
    );
    await tester.tap(find.byKey(MSXConsoleExportButton.buttonKey));
    await tester.pumpAndSettle();
    expect(notified.last, MSXConsoleExportStatus.failed);
  });
}
