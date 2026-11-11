import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_diagnostic_log_confirmation.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  for (final canArchive in [true, false]) {
    testWidgets('归档可用=$canArchive 时发送入口显隐正确', (tester) async {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: DiagnosticLogUploadVisibility(
          canArchive: canArchive,
          child: const Text('Send diagnostic logs'),
        ),
      ));
      expect(find.text('Send diagnostic logs'),
          canArchive ? findsOneWidget : findsNothing);
    });
  }

  Future<void> openConfirmation(
    WidgetTester tester,
    VoidCallback onConfirm,
  ) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDiagnosticLogUploadConfirmation(
                  context: context,
                  onConfirm: onConfirm,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('取消或关闭确认框时不触发诊断日志上传', (tester) async {
    var uploads = 0;
    await openConfirmation(tester, () => uploads++);

    expect(
        find.text(
            'Local diagnostic logs will be sent to MSX to help troubleshoot the issue. Logs may include records of your activity in the app. Before sending, identified account and credential fields are redacted according to filtering rules. Full API response bodies are omitted, but selected trading fields may be included for troubleshooting. Send logs?'),
        findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(uploads, 0);
  });

  testWidgets('用户确认后才触发诊断日志上传回调', (tester) async {
    var uploads = 0;
    await openConfirmation(tester, () => uploads++);

    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(uploads, 1);
    expect(
        find.text(
            'Local diagnostic logs will be sent to MSX to help troubleshoot the issue. Logs may include records of your activity in the app. Before sending, identified account and credential fields are redacted according to filtering rules. Full API response bodies are omitted, but selected trading fields may be included for troubleshooting. Send logs?'),
        findsNothing);
  });

  testWidgets('系统返回关闭确认框时不触发上传', (tester) async {
    var uploads = 0;
    await openConfirmation(tester, () => uploads++);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(uploads, 0);
    expect(find.text('Send'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });
}
