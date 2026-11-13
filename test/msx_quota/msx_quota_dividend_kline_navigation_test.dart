import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('派息行按交易对进 K 线，无效交易对不跳转', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => SingleChildScrollView(
            child: MSXQuotaDividendDayList(
              day: DateTime(2026, 11, 2),
              scope: MSXQuotaEarningsScope.all,
              events: const [
                MSXQuotaDividendEvent(
                  displayName: 'AAPL',
                  name: '苹果',
                  pair: '苹果',
                ),
                MSXQuotaDividendEvent(displayName: '苹果公司', name: '苹果公司'),
                MSXQuotaDividendEvent(displayName: 'EOG', name: 'EOG'),
                MSXQuotaDividendEvent(
                  displayName: 'MSFT',
                  name: '微软',
                  pair: 'aapl_usdt',
                ),
              ],
            ),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.kLineMainPath,
          builder: (context, state) => Text(
            '${state.queryParams['marketType']}:${state.queryParams['symbol']}',
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXQuotaDividendDayList.eventKey('AAPL')));
    await tester.pumpAndSettle();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.textContaining('aapl_usdt'), findsNothing);

    await tester.tap(find.byKey(MSXQuotaDividendDayList.eventKey('苹果公司')));
    await tester.pumpAndSettle();
    expect(find.text('苹果公司'), findsNWidgets(2));
    expect(
      find.text('${MSXKlineMarketType.stock.value}:eog_usdt'),
      findsNothing,
    );

    await tester.tap(find.byKey(MSXQuotaDividendDayList.eventKey('EOG')));
    await tester.pumpAndSettle();
    expect(
      find.text('${MSXKlineMarketType.stock.value}:eog_usdt'),
      findsOneWidget,
    );

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXQuotaDividendDayList.eventKey('MSFT')));
    await tester.pumpAndSettle();
    expect(
      find.text('${MSXKlineMarketType.stock.value}:aapl_usdt'),
      findsOneWidget,
    );
  });
}
