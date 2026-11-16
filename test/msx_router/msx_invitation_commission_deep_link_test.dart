import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_invitation/msx_invitation_jc_partner.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';
import 'package:msx/msx_uri_routers.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_routers_host.dart';

void main() {
  setUp(() {
    final previous = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  // 使用真实 URI 桥接、分发和冷启动重定向；确认注册目标为邀请主页后，
  // 用占位 Widget 隔离目标页的网络、原生回调和返佣数据计算。
  Future<GoRouter> pumpRouter(
    WidgetTester tester, {
    String initialLocation = '/',
  }) async {
    final target =
        routers.routeConfiguration.routes.whereType<GoRoute>().singleWhere(
              (route) =>
                  route.path == MSXRouterManifest.invitationCommissionPath,
            );
    final superPartner = routers.routeConfiguration.routes
        .whereType<GoRoute>()
        .singleWhere((route) => route.path == '/super-partner');
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: initialLocation,
      redirect: (_, state) {
        final target =
            MSXRedirectRouteHandler.handleInitialRoute(state.location);
        return target == state.location ? null : target;
      },
      routes: [
        GoRoute(
            path: '/account/login', builder: (_, __) => const Text('login')),
        GoRoute(
          path: superPartner.path,
          redirect: superPartner.redirect,
          builder: (context, state) {
            expect(superPartner.builder!(context, state),
                isA<MSXInvitationJCParterner>());
            return const Text('super partner');
          },
        ),
        GoRoute(
          path: MSXRouterManifest.jcPlanPath,
          builder: (_, __) => const Text('partner'),
        ),
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: target.path,
          builder: (context, state) {
            expect(
                target.builder!(context, state), isA<MSXInvitationMainPage>());
            return const Scaffold(body: Text('invitation'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  for (final loggedIn in [false, true]) {
    for (final scheme in MSXRouteScheme.acceptedSchemes) {
      final link = '$scheme://app.com/invitation_commission';
      testWidgets('热启动邀请深链 $scheme，loggedIn=$loggedIn', (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
        final router = await pumpRouter(tester);
        expect(await MSXUriRouterBridge.handleInternalUri(link, false), isTrue);
        await tester.pumpAndSettle();
        expect(router.location, MSXRouterManifest.invitationCommissionPath);
        expect(find.text('invitation'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('冷启动邀请深链 $scheme，loggedIn=$loggedIn', (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
        final router = await pumpRouter(tester, initialLocation: link);
        expect(router.location, MSXRouterManifest.invitationCommissionPath);
        expect(find.text('invitation'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('应用内 pushTo 打开邀请深链，登录刷新和退出后仍能访问公开主页', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final router = await pumpRouter(tester);
    for (final user in [
      null,
      MSXUserInfoModel(token: 'fixture'),
      MSXUserInfoModel(token: 'refreshed-fixture'),
      null,
    ]) {
      MSXUserInfoCase().setUserInfoCase = user;
      pushTo(
        Global.navigatorKey.currentContext!,
        uri: 'msxpro://app.com/invitation_commission',
      );
      await tester.pumpAndSettle();
      expect(router.location, MSXRouterManifest.invitationCommissionPath);
      expect(find.text('invitation'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  for (final loggedIn in [false, true]) {
    for (final cold in [false, true]) {
      testWidgets('超级合伙人与邀请好友分离，loggedIn=$loggedIn，cold=$cold', (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
        const link = 'msxpro://app.com/super-partner';
        final router =
            await pumpRouter(tester, initialLocation: cold ? link : '/');
        if (!cold) {
          await MSXUriRouterBridge.handleInternalUri(link, false);
          await tester.pumpAndSettle();
        }
        if (loggedIn) {
          expect(router.location, '/super-partner');
          expect(find.text('super partner'), findsOneWidget);
        } else {
          final location = Uri.parse(router.location);
          expect(location.path, '/account/login');
          expect(location.queryParameters['redirect'], '/super-partner');
        }
        expect(find.text('invitation'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('直接分发超级合伙人携参路径仍走登录鉴权', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final router =
        await pumpRouter(tester, initialLocation: '/super-partner?source=web');
    expect(Uri.parse(router.location).path, '/account/login');
    router.go('/');
    await tester.pumpAndSettle();
    MSXUriRouter().parse(Global.navigatorKey.currentContext!, '/super-partner');
    await tester.pumpAndSettle();
    expect(Uri.parse(router.location).path, '/account/login');
    expect(find.text('invitation'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('移除 referral 映射及降级分发，旧链接不再进入邀请页或登录页', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final router = await pumpRouter(tester);
    expect(MSXRouteMapping.getRouteConfig('/referral'), isNull);
    MSXUriRouter().parse(Global.navigatorKey.currentContext!, '/referral');
    await tester.pumpAndSettle();
    expect(router.location, '/');
    await MSXUriRouterBridge.handleInternalUri(
        'msxpro://app.com/referral', false);
    await tester.pumpAndSettle();
    expect(router.location, '/');
    expect(find.text('invitation'), findsNothing);
    expect(find.text('login'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('普通页面路径不重复重定向，错误域名不接受', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final router = await pumpRouter(
      tester,
      initialLocation: MSXRouterManifest.invitationCommissionPath,
    );
    expect(router.location, MSXRouterManifest.invitationCommissionPath);
    expect(
      MSXRedirectRouteHandler.handleInitialRoute(
        MSXRouterManifest.invitationCommissionPath,
      ),
      isNull,
    );
    router.go('/');
    await tester.pumpAndSettle();
    expect(
      await MSXUriRouterBridge.handleInternalUri(
        'msxpro://app.com.evil/invitation_commission',
        false,
      ),
      isFalse,
    );
    await tester.pumpAndSettle();
    expect(router.location, '/');
    expect(tester.takeException(), isNull);
  });
}
