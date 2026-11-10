import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_unavailable_routes.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_uri_routers.dart';

void main() {
  late MSXChannelConfigModel? previousConfig;
  late MSXEventBus previousEventBus;

  setUp(() {
    previousConfig = Global.channelConfigModel;
    previousEventBus = eventBus;
    Global.channelConfigModel = null;
    eventBus = MSXEventBus();
  });

  tearDown(() {
    eventBus.destroy();
    eventBus = previousEventBus;
    Global.channelConfigModel = previousConfig;
  });

  test('渠道未明确开放时，理财页面及理财资产 Tab 均不可进入', () {
    for (final path in [
      '/saving',
      '/finance/overview',
      '/finance/overview_new',
      '/finance/finance_product_home',
      '/finance/savings_purchase?currency=USDT',
      '/finance/hashrate-kas?productId=1',
      '/finance/shark_fin_detail',
      '/finance/order-list',
      '/finance/record',
      '/wallets/finance/search',
      '/wallets/finance/funding-records',
      '/finance?index=FINANCIAL',
      'msxpro://app.com//finance/?index=financial',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isTrue, reason: path);
    }

    for (final path in [
      '/',
      '/finance',
      '/finance?index=overview',
      '/finance?index=spot',
      '/finance?index=rwa_spot',
      '/finance?index=rwa_contract',
      '/finance?index=new_funding',
      '/wallets/funding-records',
      '/trade/spot',
      '/invalid/%FF',
      '/finance?index=%FF',
      'https://example.com/finance/overview',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
    }
  });

  test('开放理财的渠道保留现有页面，退役页面仍拦截', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideWealthManagement: false),
    );
    expect(MSXUnavailableRoutes.blocks('/finance/overview'), isFalse);
    expect(MSXUnavailableRoutes.blocks('/finance?index=financial'), isFalse);
    for (final path in [
      '/finance/launchpool?index=1',
      '/red-packet-main',
      '/red-packet-history',
      '/red-packet-succeed',
      'jcappinternal://jcapp.com/red-packet-history-detail?id=42',
      '/web3WalletEntry/dAppSearch',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isTrue, reason: path);
    }
  });

  test('隐藏合约跟单时拦截跟单专用地址，保留正常合约地址', () {
    final config = MSXAppConfig(hideFollowOrder: true);
    Global.channelConfigModel = MSXChannelConfigModel(appConfig: config);
    expect(MSXUnavailableRoutes.blocks('/futures/copy-trade-main'), isTrue);
    expect(
      MSXUnavailableRoutes.blocks(
          'msxpro://app.com/futures/copy-trade/leader?accountId=1'),
      isTrue,
    );
    expect(
      MSXUnavailableRoutes.blocks(
          '/futures/copy-trade/leader?type=SPOT&accountId=1'),
      isFalse,
    );
    expect(MSXUnavailableRoutes.blocks('/futures/usd-m'), isFalse);
    config.hideFollowOrder = false;
    expect(MSXUnavailableRoutes.blocks('/futures/copy-trade-main'), isFalse);
  });

  testWidgets('直接 push 理财地址也执行渠道检查，配置明确开放后可重新进入', (tester) async {
    final router = GoRouter(
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      routes: [_page('/', 'app-home'), _page('/finance/savings', 'savings')],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push('/finance/savings');
    await tester.pumpAndSettle();
    expect(find.text('app-home'), findsOneWidget);
    expect(find.text('savings'), findsNothing);

    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideWealthManagement: false),
    );
    router.push('/finance/savings');
    await tester.pumpAndSettle();
    expect(find.text('savings'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('冷启动进入红包旧地址时显示首页', (tester) async {
    final router = GoRouter(
      initialLocation: '/red-packet-main?id=42',
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      routes: [_page('/', 'app-home')],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('app-home'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('原生、旧运营 URI 和路由解析入口在鉴权前返回首页', (tester) async {
    var homeSelections = 0;
    final subscription = eventBus
        .onSticky<MSXHomeTabSelectEvent>()
        .listen((_) => homeSelections++);
    addTearDown(subscription.cancel);
    final router = GoRouter(
      initialLocation: '/source',
      routes: [
        _page('/', 'app-home'),
        _page('/source', 'source'),
        _page('/account/login', 'login'),
        _page('/finance/overview_new', 'finance'),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final actions = <void Function(BuildContext)>[
      (context) => MSXNativeRouteHandler.handleNativeUri(
          context, 'msxpro://app.com/finance/overview'),
      (context) => pushTo(context, uri: 'jcappinternal://jcapp.com/saving'),
      (context) => MSXUriRouter()
          .parse(context, '/finance', queries: {'index': 'financial'}),
    ];
    for (final action in actions) {
      router.go('/source');
      await tester.pumpAndSettle();
      action(tester.element(find.text('source')));
      await tester.pumpAndSettle();
      expect(find.text('app-home'), findsOneWidget);
      expect(find.text('login'), findsNothing);
      expect(find.text('finance'), findsNothing);
      expect(router.canPop(), isFalse);
    }
    expect(homeSelections, actions.length);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });
}

GoRoute _page(String path, String label) => GoRoute(
      path: path,
      builder: (_, __) => Scaffold(body: Text(label)),
    );
