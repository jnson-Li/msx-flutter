import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_shared/msx_biometric_enable_dialog.dart';
import 'package:msx/msx_widgets/msx_shared/msx_common_dialog_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  for (final confirm in [true, false]) {
    testWidgets('钱包退役后普通生物识别提示仍可确认或取消 confirm=$confirm', (tester) async {
      bool? result;
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () async {
                          result = await MSXCommonDialogWidget.show<bool>(
                              context: context,
                              child: const MSXBiometricEnableDialog());
                        },
                        child: const Text('open')),
                  )),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MSXBiometricEnableDialog));
      expect(find.text(context.l10n().web3_open_biometric), findsOneWidget);
      if (confirm) {
        await tester.tap(find.text(context.l10n().enable));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(result, confirm ? isTrue : isNull);
      expect(find.byType(MSXBiometricEnableDialog), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
