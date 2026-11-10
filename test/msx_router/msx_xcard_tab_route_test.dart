import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';
import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_uri_routers.dart';

/// 持有测试用 GoRouter 与动态更新的 WebView 占位来源页 BuildContext
class _RouterSetup {
  _RouterSetup(this.router);

  final GoRouter router;
  BuildContext? sourceContext;

  Future<BuildContext> enterWebView(WidgetTester tester) async {
    router.go('/webview');
    await tester.pumpAndSettle();
    expect(find.text('WebViewPage'), findsOneWidget);
    return sourceContext!;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MSXEventBus previousEventBus;
  late MSXUserInfoModel? previousUserInfo;

  setUp(() {
    previousEventBus = eventBus;
    previousUserInfo = MSXUserInfoCase().getUserInfoCase;
    eventBus = MSXEventBus();
    MSXLoginRouters.hasInLoginPage = false;
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    eventBus.destroy();
    eventBus = previousEventBus;
    MSXLoginRouters.hasInLoginPage = false;
    MSXUserInfoCase().setUserInfoCase = previousUserInfo;
  });

  Future<_RouterSetup> pumpRouter(WidgetTester tester) async {
    late final _RouterSetup setup;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Text('MainTabHost')),
        ),
        GoRoute(
          path: '/webview',
          builder: (context, state) {
            setup.sourceContext = context;
            return const Scaffold(body: Text('WebViewPage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => const Scaffold(body: Text('LoginPage')),
        ),
      ],
    );
    setup = _RouterSetup(router);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return setup;
  }

  test('/xcard 与 /xcard/main 不注册为独立压栈路由，统一走底部 Tab 切换逻辑', () {
    expect(MSXRouteMapping.getRouteConfig('/xcard'), isNull);
    expect(MSXRouteMapping.getRouteConfig('/xcard/main'), isNull);
  });

  testWidgets('已登录时通过 MSXUriRouter 解析 /xcard 与 /xcard/main 退栈回主容器并发送粘性切换事件',
      (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'mock_token');
    final receivedEvents = <MSXXcardTabSelectEvent>[];
    final sub =
        eventBus.onSticky<MSXXcardTabSelectEvent>().listen(receivedEvents.add);
    addTearDown(sub.cancel);
    final setup = await pumpRouter(tester);

    for (final path in ['/xcard', '/xcard/main']) {
      final context = await setup.enterWebView(tester);

      MSXUriRouter().parse(context, path);
      await tester.pumpAndSettle();

      expect(find.text('MainTabHost'), findsOneWidget, reason: path);
      expect(find.text('WebViewPage'), findsNothing, reason: path);
      expect(find.text('LoginPage'), findsNothing, reason: path);
      expect(setup.router.canPop(), isFalse, reason: path);
      expect(
        eventBus.replaySubject.values.last,
        isA<MSXXcardTabSelectEvent>(),
        reason: path,
      );
    }
    expect(receivedEvents, hasLength(2));

    await tester.pumpWidget(const SizedBox());
    setup.router.dispose();
  });

  testWidgets(
      '已登录时 H5 appRoute 拼接的内部 URI (/xcard 与 /xcard/main) 经原生路由桥接切回主容器底部钱包 Tab',
      (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'mock_token');
    var xcardTabSelectCount = 0;
    final sub = eventBus
        .onSticky<MSXXcardTabSelectEvent>()
        .listen((_) => xcardTabSelectCount++);
    addTearDown(sub.cancel);
    final setup = await pumpRouter(tester);

    for (final path in ['/xcard', '/xcard/main']) {
      await setup.enterWebView(tester);

      MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}$path');
      await tester.pumpAndSettle();

      expect(find.text('MainTabHost'), findsOneWidget, reason: path);
      expect(find.text('WebViewPage'), findsNothing, reason: path);
      expect(setup.router.canPop(), isFalse, reason: path);
    }
    expect(xcardTabSelectCount, 2);

    await tester.pumpWidget(const SizedBox());
    setup.router.dispose();
  });

  testWidgets('未登录时调用 /xcard 或 /xcard/main 跳转登录页且不发送底部钱包 Tab 切换事件',
      (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final receivedEvents = <MSXXcardTabSelectEvent>[];
    final sub =
        eventBus.onSticky<MSXXcardTabSelectEvent>().listen(receivedEvents.add);
    addTearDown(sub.cancel);
    final setup = await pumpRouter(tester);

    for (final path in ['/xcard', '/xcard/main']) {
      MSXLoginRouters.hasInLoginPage = false;
      final context = await setup.enterWebView(tester);

      MSXNativeRouteHandler.handleNativeUri(
        context,
        '${MSXRouteScheme.baseUri}$path',
      );
      await tester.pumpAndSettle();

      expect(find.text('LoginPage'), findsOneWidget, reason: path);
      expect(receivedEvents, isEmpty, reason: path);
    }

    await tester.pumpWidget(const SizedBox());
    setup.router.dispose();
  });

  testWidgets(
      '冷启动或重定向处理器处理 /xcard、/xcard/main 及对应内部 URI 时返回根路径并触发 MSXXcardTabSelectEvent',
      (tester) async {
    final receivedEvents = <MSXXcardTabSelectEvent>[];
    final sub =
        eventBus.onSticky<MSXXcardTabSelectEvent>().listen(receivedEvents.add);
    addTearDown(sub.cancel);

    final locations = [
      '/xcard',
      '/xcard/main',
      '${MSXRouteScheme.baseUri}/xcard',
      '${MSXRouteScheme.baseUri}/xcard/main',
    ];
    for (final location in locations) {
      final redirectPath = MSXRedirectRouteHandler.handleInitialRoute(location);
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(redirectPath, '/', reason: location);
    }
    expect(receivedEvents, hasLength(locations.length));
  });
}
