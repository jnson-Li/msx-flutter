import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_application_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  const link = 'msxpro://app.com/xcard/application';
  late List<MSXXcardTabSelectEvent> tabEvents;

  setUp(() async {
    await Lokalise.initMock();
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    final previousBus = eventBus;
    eventBus = MSXEventBus();
    tabEvents = [];
    final subscription =
        eventBus.onSticky<MSXXcardTabSelectEvent>().listen(tabEvents.add);
    addTearDown(() async {
      await subscription.cancel();
      eventBus.destroy();
      eventBus = previousBus;
      MSXUserInfoCase().setUserInfoCase = previousUser;
    });
  });

  // 挂载生产注册的真实申请介绍页，走原生桥接和冷启动分发；
  // 该页仅展示本地资源，测试不点击外部申请按钮，不依赖网络或原生插件。
  Future<GoRouter> pumpRouter(
    WidgetTester tester, {
    String initialLocation = '/',
  }) async {
    final applicationRoute =
        routers.routeConfiguration.routes.whereType<GoRoute>().singleWhere(
              (route) => route.path == MSXRouterManifest.xcardApplicationPath,
            );
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: initialLocation,
      redirect: (_, state) {
        final target =
            MSXRedirectRouteHandler.handleInitialRoute(state.location);
        return target == state.location ? null : target;
      },
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('home')),
        GoRoute(
            path: '/account/login', builder: (_, __) => const Text('login')),
        applicationRoute,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: MSXJCThemeData.light,
        locale: const Locale('en'),
        localizationsDelegates: MSXLocalizations.localizationsDelegates,
        supportedLocales: MSXLocalizations.supported,
      ),
    ));
    await tester.pumpAndSettle();
    return router;
  }

  void expectApplication(WidgetTester tester, GoRouter router) {
    expect(router.location, MSXRouterManifest.xcardApplicationPath);
    expect(find.byType(MSXXCardApplicationPage), findsOneWidget);
    expect(find.text('login'), findsNothing);
    expect(tabEvents, isEmpty, reason: '申请介绍页不能被当作 Xcard 底部 Tab');
    expect(tester.takeException(), isNull);
  }

  for (final loggedIn in [false, true]) {
    for (final source in ['cold', 'bridge', 'push', 'in-app']) {
      testWidgets('Xcard 申请深链 source=$source，loggedIn=$loggedIn',
          (tester) async {
        MSXUserInfoCase().setUserInfoCase =
            loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
        final router = await pumpRouter(
          tester,
          initialLocation: source == 'cold' ? link : '/',
        );
        switch (source) {
          case 'bridge':
            expect(await MSXUriRouterBridge.handleInternalUri(link, false),
                isTrue);
            break;
          case 'push':
            expect(await MSXUriRouterBridge.handlePushLink(link), isTrue);
            break;
          case 'in-app':
            pushTo(Global.navigatorKey.currentContext!, uri: link);
            break;
        }
        await tester.pumpAndSettle();
        expectApplication(tester, router);
      });
    }
  }

  testWidgets('登录、资料刷新和退出后再次打开仍进入公开申请页', (tester) async {
    final router = await pumpRouter(tester);
    for (final user in [
      null,
      MSXUserInfoModel(token: 'fixture'),
      MSXUserInfoModel(token: 'refreshed-fixture'),
      null,
    ]) {
      MSXUserInfoCase().setUserInfoCase = user;
      await MSXUriRouterBridge.handleInternalUri(link, false);
      await tester.pumpAndSettle();
      expectApplication(tester, router);
      router.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('普通路径直接打开且不重复重定向，错误域名不接受', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final router = await pumpRouter(
      tester,
      initialLocation: MSXRouterManifest.xcardApplicationPath,
    );
    expectApplication(tester, router);
    expect(
      MSXRedirectRouteHandler.handleInitialRoute(
        MSXRouterManifest.xcardApplicationPath,
      ),
      isNull,
    );
    router.go('/');
    await tester.pumpAndSettle();
    expect(
      await MSXUriRouterBridge.handleInternalUri(
        'msxpro://app.com.evil/xcard/application',
        false,
      ),
      isFalse,
    );
    await tester.pumpAndSettle();
    expect(router.location, '/');
    expect(find.byType(MSXXCardApplicationPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
