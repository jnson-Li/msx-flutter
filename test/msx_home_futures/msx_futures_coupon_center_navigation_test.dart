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

  testWidgets('合约卡券列表头部我的卡券入口显示，点击可跳转到卡券中心', (tester) async {
    // 挂载头部组件确认入口显示，点击我的卡券验证跳转到卡券中心路由。
    final router = GoRouter(initialLocation: '/futures', routes: [
      GoRoute(
          path: '/futures',
          builder: (context, state) =>
              const Scaffold(body: MSX_FuturesCouponsHeader())),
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
    expect(find.text('所有卡券'), findsOneWidget);
    expect(find.text('我的卡券'), findsOneWidget);
    expect(find.byType(MSX_FuturesCouponsHeader), findsOneWidget);
    expect(router.canPop(), isFalse);
    await tester.tap(find.text('我的卡券'));
    await tester.pumpAndSettle();
    expect(find.text('app-coupon-center'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MSX_FuturesCouponsHeader), findsOneWidget);
    expect(find.text('我的卡券'), findsOneWidget);
    expect(find.text('app-coupon-center'), findsNothing);
  });
}
