import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_uri_routers.dart';

const _retiredPaths = [
  '/p2p/main',
  '/p2p/order-detail?id=10',
  '/p2p-trading/detail',
  '/otc/chat?orderId=10',
  '/quick-buy/p2p-trading',
  '/quick-buy/third-party-payment',
  '/quick-buy/order',
  '/third-pay-order',
  '/strategy-trading/grid/futures?market=btc_usdt',
  '/jucard/recharge?cardId=1',
  '/invitation/partner_console/register_preview',
];

void main() {
  late MSXChannelConfigModel? previousConfig;
  late MSXEventBus previousEventBus;
  late GlobalKey<NavigatorState> previousNavigatorKey;

  setUp(() {
    previousConfig = Global.channelConfigModel;
    previousEventBus = eventBus;
    previousNavigatorKey = Global.navigatorKey;
    eventBus = MSXEventBus();
    Global.navigatorKey = GlobalKey<NavigatorState>();
  });

  tearDown(() {
    eventBus.destroy();
    eventBus = previousEventBus;
    Global.channelConfigModel = previousConfig;
    Global.navigatorKey = previousNavigatorKey;
  });

  test('退役链接不触发专用重定向，即使旧渠道开启法币和 C2C', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideC2C: false, hindLegalTender: false),
    );
    for (final path in _retiredPaths) {
      for (final origin in [
        '',
        'msxpro://app.com',
        'jcappinternal://jcapp.com',
      ]) {
        final location = '$origin$path';
        expect(MSXRedirectRouteHandler.handleInitialRoute(location), isNull,
            reason: location);
      }
    }
    expect(
      MSXRedirectRouteHandler.handleInitialRoute(
        'https://example.com/strategy-trading/grid/futures',
      ),
      isNull,
    );
  });

  test('已清理的 JuPay 和红包链接继续使用普通未匹配处理', () {
    for (final path in [
      '/ju_pay_home',
      '/ju_pay_home/savo_buy',
      '/ju_pay_home/savo_order',
      '/ju_pay_home/savo_bank_card',
      '/ju_pay_home/assets_detail',
      '/ju_pay_home/transfer',
      '/ju_pay_home/deposit_confirm_order?channelCode=ALCHEMY',
      '/ju_pay_home/remittance_home',
      '/ju_pay_home/aeon_enter_amount',
      'msxpro://app.com/ju_pay_home/aeon_pay_confirm',
      'jcappinternal://jcapp.com/ju_pay_home/qr',
      'msxpro://app.com/scanPayOrder?prepayid=1',
      '/red-packet-main?id=42',
      '/red-packet-history',
      '/red-packet-succeed',
      'jcappinternal://jcapp.com/red-packet-history-detail?id=42',
    ]) {
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), isNull,
          reason: path);
    }
  });

  testWidgets('冷启动退役地址进入普通未匹配页面', (tester) async {
    final router = GoRouter(
      initialLocation: '/quick-buy/order',
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      errorBuilder: (_, __) => const Scaffold(body: Text('unmatched-route')),
      routes: [_page('/', 'app-home')],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('unmatched-route'), findsOneWidget);
    expect(find.text('app-home'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('运行中三种分发入口收到退役地址时保留当前页', (tester) async {
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/source',
      routes: [
        _page('/', 'app-home'),
        _page('/source', 'source'),
      ],
    );
    addTearDown(router.dispose);
    final homeEvents = <MSXHomeTabSelectEvent>[];
    final homeSubscription =
        eventBus.onSticky<MSXHomeTabSelectEvent>().listen(homeEvents.add);
    addTearDown(homeSubscription.cancel);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('source'));
    MSXUriRouter().parse(context, '/p2p/main');
    MSXNativeRouteHandler.handleNativeUri(
      context,
      'msxpro://app.com/jucard/authorization?cardId=1&actionNo=2',
    );
    pushTo(
      context,
      uri: 'jcappinternal://jcapp.com/strategy-trading/grid/futures',
    );
    await tester.pumpAndSettle();

    expect(find.text('source'), findsOneWidget);
    expect(find.text('app-home'), findsNothing);
    expect(router.location, '/source');
    expect(homeEvents, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

GoRoute _page(String path, String label) => GoRoute(
      path: path,
      builder: (_, __) => Scaffold(body: Text(label)),
    );
