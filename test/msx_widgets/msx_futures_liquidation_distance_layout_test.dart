import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart'
    show ProviderScope;
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'))
      ..addFont(rootBundle.load('fonts/Switzer-Medium.otf'));
    await fonts.load();
  });

  setUp(() async => Lokalise.initMock());

  testWidgets('窄屏下价差标题最多两行，数值保持单行并居中', (tester) async {
    const value = '-0.58 % (-0.58 USDT)';
    for (final language in ['en', 'ms', 'tr']) {
      const width = 280.0;
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
              body: Center(
                  child: SizedBox(
            width: width,
            child: Builder(builder: (context) {
              return MSXJCTitleValueRowWidget(
                title: Lt.of(context).liquidate_price_minus_mark_price,
                titleMaxLines: 2,
                value: value,
                titleClickCallBack: () {},
                isCheckLogin: false,
              );
            }),
          ))),
        ),
      ));
      await tester.pumpAndSettle();
      final widget = find.byType(MSXJCTitleValueRowWidget);
      final context = tester.element(widget);
      final title = find.text(Lt.of(context).liquidate_price_minus_mark_price,
          findRichText: true);
      final row = find.descendant(of: widget, matching: find.byType(Row));
      final inkWell =
          find.descendant(of: widget, matching: find.byType(InkWell));
      final titleRect = tester.getRect(title);
      final valueRect = tester.getRect(find.text(value));
      final rowRect = tester.getRect(row);
      expect(titleRect.height, lessThanOrEqualTo(40), reason: language);
      if (language == 'en') {
        expect(titleRect.height, 40);
      }
      expect(tester.getCenter(inkWell).dy, valueRect.center.dy);
      expect(valueRect.height, 20);
      expect(valueRect.right, rowRect.right);
      expect(tester.takeException(), isNull);
    }
  });
}
