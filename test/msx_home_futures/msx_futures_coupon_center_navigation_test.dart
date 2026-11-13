import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('合约我的卡券隐藏卡券中心入口，其他入口仍可使用原路由', (tester) async {
    // 挂载真实底部操作区确认入口隐藏，独立调用原路由验证其他入口不受影响。
    final router = GoRouter(initialLocation: '/futures', routes: [
      GoRoute(
          path: '/futures',
          builder: (context, state) =>
              const Scaffold(body: MSX_BottomActions())),
      GoRoute(
          path: MSXCouponCenterRouters.couponCenterPath,
          builder: (context, state) =>
              const Scaffold(body: Text('app-coupon-center'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('卡券中心'), findsNothing);
    expect(find.byType(MSX_BottomButton), findsNothing);
    expect(router.canPop(), isFalse);
    MSXCouponCenterRouters.open(
        tester.element(find.byType(MSX_BottomActions)));
    await tester.pumpAndSettle();
    expect(find.text('app-coupon-center'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MSX_BottomActions), findsOneWidget);
    expect(find.text('卡券中心'), findsNothing);
    expect(find.text('app-coupon-center'), findsNothing);
  });
}
