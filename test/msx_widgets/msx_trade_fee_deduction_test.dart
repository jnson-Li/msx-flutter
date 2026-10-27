import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('RWA shows the fee deduction switch while rate is unavailable',
      (tester) async {
    await tester.pumpWidget(_host(const MSXTradeFeeDeduction(
      discountPercent: 0,
      symbol: 'aapl_usdt',
      showWhenNoDiscount: true,
    )));

    await tester.pumpAndSettle();
    expect(find.byType(CupertinoSwitch), findsOneWidget);
    expect(find.text('手续费抵扣'), findsOneWidget);
    expect(find.text('0%折扣'), findsNothing);
    expect(find.text('10%折扣'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('other markets keep hiding the entry until a rate is available',
      (tester) async {
    await tester.pumpWidget(_host(const MSXTradeFeeDeduction(
      discountPercent: 0,
      symbol: 'btc_usdt',
    )));

    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.byType(SizedBox), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
