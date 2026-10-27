import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('custom content is not interactive until its schedule is loaded',
      (tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXMarketSessionTag(
            session: MSXMarketSession.nonTrading,
            child: Text('涨跌幅 +1.00%'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('涨跌幅 +1.00%'), findsOneWidget);
    expect(find.text('美股交易时间段'), findsNothing);
  });

  testWidgets('tapping custom change-rate content opens the session sheet',
      (tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXMarketSessionTag(
            session: MSXMarketSession.closed,
            schedule: MSXMarketSessionSchedule(
              periods: [
                MSXMarketSessionPeriod(
                  session: MSXMarketSession.preMarket,
                  start: Duration(hours: 9),
                  end: Duration(hours: 14, minutes: 30),
                  liquidity: 3,
                ),
                MSXMarketSessionPeriod(
                  session: MSXMarketSession.regular,
                  start: Duration(hours: 14, minutes: 30),
                  end: Duration(hours: 21),
                  liquidity: 4,
                ),
                MSXMarketSessionPeriod(
                  session: MSXMarketSession.afterHours,
                  start: Duration(hours: 21),
                  end: Duration(hours: 1),
                  liquidity: 2,
                ),
                MSXMarketSessionPeriod(
                  session: MSXMarketSession.closed,
                  start: Duration(hours: 1),
                  end: Duration(hours: 9),
                ),
              ],
            ),
            child: Text('涨跌幅 +1.00%'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('涨跌幅 +1.00%'), findsOneWidget);
    await tester.tap(find.byKey(MSXMarketSessionTag.rootKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('美股交易时间段'), findsOneWidget);
    expect(find.text('盘前交易'), findsOneWidget);
  });
}
