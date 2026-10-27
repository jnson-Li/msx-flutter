import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_unavailable_panel.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('connection banner is 36 high with an 8 point icon gap',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXTradeConnectionBanner(isLoading: false, onRetry: () {}),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(MSXTradeConnectionBanner)).height, 36);
    expect(
        find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.width == 8),
        findsOneWidget);
    expect(find.text('Connection failed, please try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
    testWidgets('unavailable panel keeps units and disables orders: $locale',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(
          body: SizedBox(
            width: 360,
            child: Row(children: [
              Expanded(flex: 99, child: MSXSpotUnavailablePanel(height: 375)),
              Expanded(
                  flex: 73,
                  child:
                      MSXSpotUnavailablePanel(height: 375, isOrderBook: true)),
            ]),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('BTC'), findsOneWidget);
      expect(find.text('USDT'), findsNWidgets(2));
      expect(find.text('-- USDT'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(22));
      expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull);
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('RWA unavailable form does not use BTC as the fallback unit: $locale',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(
          body: SizedBox(
            width: 360,
            child: MSXSpotUnavailablePanel(height: 375, isRwa: true),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('BTC'), findsNothing);
      expect(find.text('--'), findsOneWidget);
      final strings = Lt.of(tester.element(find.byType(MSXSpotUnavailablePanel)));
      expect(find.text('${strings.flutter_buy} --'), findsOneWidget);
      expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
