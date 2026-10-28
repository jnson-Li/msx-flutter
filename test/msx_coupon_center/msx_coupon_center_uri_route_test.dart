import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_uri_routers.dart';

/// 测试装配结果：持有多用例共享的 GoRouter 与首页 BuildContext
class _RouterSetup {
  _RouterSetup(this.router, this.homeContext);

  final GoRouter router;
  final BuildContext homeContext;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 构建只包含首页和卡券中心占位页的路由，避免加载真实页面的接口依赖
  Future<_RouterSetup> pumpRouter(WidgetTester tester) async {
    BuildContext? homeContext;
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) {
            homeContext = context;
            return const Scaffold(body: Text('HomePage'));
          },
        ),
        GoRoute(
          path: MSXCouponCenterRouters.couponCenterPath,
          builder: (context, state) =>
              const Scaffold(body: Text('CouponCenterPage')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);
    return _RouterSetup(router, homeContext!);
  }

  testWidgets('MSXUriRouter 解析 /coupon-center 跳转到卡券中心', (tester) async {
    final setup = await pumpRouter(tester);

    MSXUriRouter().parse(setup.homeContext, '/coupon-center');
    await tester.pumpAndSettle();

    expect(find.text('CouponCenterPage'), findsOneWidget);
    expect(setup.router.canPop(), isTrue);
  });

  testWidgets('MSXUriRouter 旧深链 /card-center 已下线不跳转卡券中心', (tester) async {
    final setup = await pumpRouter(tester);

    MSXUriRouter().parse(setup.homeContext, '/card-center');
    await tester.pumpAndSettle();

    expect(find.text('CouponCenterPage'), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('MSXUriRouter 对拼写错误的路径不跳转卡券中心', (tester) async {
    final setup = await pumpRouter(tester);

    MSXUriRouter().parse(setup.homeContext, '/coupon-cente');
    await tester.pumpAndSettle();

    expect(find.text('CouponCenterPage'), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('H5 appRoute 拼出的内部 URI 经原生路由处理器跳转到卡券中心', (tester) async {
    final setup = await pumpRouter(tester);

    // 与 MSXWebViewBridge.appRoute 拼接方式一致：baseUri + path
    MSXNativeRouteHandler.handleNativeUri(
      setup.homeContext,
      '${MSXRouteScheme.baseUri}/coupon-center',
    );
    await tester.pumpAndSettle();

    expect(find.text('CouponCenterPage'), findsOneWidget);
  });
}
