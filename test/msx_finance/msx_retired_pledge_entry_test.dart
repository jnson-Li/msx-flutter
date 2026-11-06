import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tab_controller.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_product_home.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('产品页仅显示理财宝，不再提供质押赚币 Tab', (tester) async {
    // 保留真实产品页、主题、本地化和生命周期，仅替换有外部依赖的理财宝内容。
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const MSXFinanceProductHomePage(
          savingsPageOverride: Text('savings-content'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final tabs = tester.widget<MSXFinanceTabController>(
      find.byType(MSXFinanceTabController),
    );
    final context = tester.element(find.byType(MSXFinanceProductHomePage));
    expect(tabs.titles, [Lt.of(context).finance_saving]);
    expect(tabs.tabPages, hasLength(1));
    expect(find.text(Lt.of(context).jc_new_coin_mine), findsNothing);
    expect(find.text('savings-content'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final query in ['', '?index=0', '?index=1', '?index=invalid']) {
    testWidgets('旧质押入口回到理财产品页 query=$query', (tester) async {
      final retiredRoute = MSXFinanceRouters.routerList
          .whereType<GoRoute>()
          .singleWhere(
              (route) => route.path == MSXFinanceRouters.financePledgePage);
      expect(retiredRoute.redirect, isNotNull);
      // 真实旧路由负责重定向，目标页用标记隔离网络，验证旧参数不会重新打开质押页面。
      final router = GoRouter(
        initialLocation: '${MSXFinanceRouters.financePledgePage}$query',
        routes: [
          retiredRoute,
          GoRoute(
            path: MSXFinanceRouters.financeProductHomePage,
            builder: (_, __) => const Scaffold(body: Text('finance-products')),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('finance-products'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
    });
  }
}
