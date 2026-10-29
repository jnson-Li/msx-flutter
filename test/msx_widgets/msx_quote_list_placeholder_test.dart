import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('断网重试按钮按文案宽度居中，不会拉满屏幕', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(
            body: SizedBox(
              width: 400,
              child: MSXQuoteListPlaceholder(
                failed: true,
                onRetry: _noop,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.byKey(MSXEmpty.buttonKey);
    expect(button, findsOneWidget);
    final buttonBox = tester.getRect(button);
    final parentBox = tester.getRect(find.byType(MSXQuoteListPlaceholder));
    expect(buttonBox.width, lessThan(160));
    expect(buttonBox.center.dx, closeTo(parentBox.center.dx, 1));
  });
}

void _noop() {}
