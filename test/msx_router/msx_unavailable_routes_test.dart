import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_router/msx_unavailable_routes.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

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

  test('即使旧渠道开启法币和 C2C，退役链接也回到首页', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideC2C: false, hindLegalTender: false),
    );
    for (final path in [
      '/p2p/main',
      '/p2p/order-detail?id=10',
      '/otc/chat?orderId=10',
      'jcappinternal://jcapp.com/otc/chat?orderId=10',
      'msxpro://app.com/p2p/appeal-page',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isTrue, reason: path);
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), '/', reason: path);
    }
    for (final path in [
      '/p2p',
      '/xcard/main',
      'https://example.com/p2p/main',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
    }
  });

  test('旧 JuPay 地址不触发专用跳转，现有入口继续正常处理', () {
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
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), isNull,
          reason: path);
    }
    for (final path in [
      '/transfer_main?fromAccount=JU_PAY&toAccount=SPOT',
      '/transfer_currency?fromAccount=SPOT&toAccount=JU_PAY',
      '/transfer_market?fromAccount=SPOT&toAccount=JU_PAY',
      '/xcard',
      '/xcard/main',
      '/global-transfer',
      '/transfer?from=FUND&to=SPOT',
      '/transfer_main?fromAccount=SPOT&toAccount=FUND',
      '/transfer_currency?fromAccount=FUND&toAccount=RWA_SPOT',
      'https://example.com/ju_pay_home',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
    }
  });

  test('旧 JuCard 入口退役，新版 XCard 和独立国际汇款仍可访问', () {
    for (final path in [
      '/jucard',
      '/jucard/landing',
      '/jucard/main',
      '/jucard/apply',
      '/jucard/records',
      '/jucard/capital_records?cardId=1',
      '/jucard/apply_success',
      '/jucard/apply_compelte',
      '/jucard/recharge?cardId=1',
      '/jucard/question',
      'msxpro://app.com/jucard/authorization?cardId=1&actionNo=2',
      'jcappinternal://jcapp.com/jucard/landing',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isTrue, reason: path);
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), '/',
          reason: path);
    }
    for (final path in [
      '/xcard',
      '/xcard/main',
      '/xcard/apply-card',
      '/xcard/bind-card',
      '/xcard/pay-setting',
      '/global-transfer',
      'https://example.com/jucard/landing',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
    }
  });

  testWidgets('冷启动和运行中打开旧 JuCard 链接都回到首页', (tester) async {
    final router = GoRouter(
      initialLocation: '/jucard/main',
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      routes: [
        _page('/', 'app-home'),
        _page('/source', 'source'),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('app-home'), findsOneWidget);

    router.go('/source');
    await tester.pumpAndSettle();
    MSXNativeRouteHandler.handleNativeUri(
      tester.element(find.text('source')),
      'msxpro://app.com/jucard/authorization?cardId=1&actionNo=2',
    );
    await tester.pumpAndSettle();
    expect(find.text('app-home'), findsOneWidget);
    expect(router.canPop(), isFalse);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  test('旧红包路径及内部链接均不触发专用重定向', () {
    for (final path in [
      '/red-packet-main?id=42',
      '/red-packet-history',
      '/red-packet-succeed',
      'jcappinternal://jcapp.com/red-packet-history-detail?id=42',
    ]) {
      expect(MSXUnavailableRoutes.blocks(path), isFalse, reason: path);
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), isNull,
          reason: path);
    }
  });

  testWidgets('旧合约网格和旧注册页预览回到首页', (tester) async {
    const grid = '/strategy-trading/grid/futures';
    const preview = '/invitation/partner_console/register_preview';
    for (final path in [grid, '$grid?market=btc_usdt', preview]) {
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), '/');
    }
    expect(MSXUnavailableRoutes.blocks('/invitation/partner_console'), isFalse);
    expect(MSXUnavailableRoutes.blocks('https://example.com$grid'), isFalse);

    final router = GoRouter(
      initialLocation: '/source',
      routes: [_page('/', 'app-home'), _page('/source', 'source')],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    MSXNativeRouteHandler.handleNativeUri(
      tester.element(find.text('source')),
      'jcappinternal://jcapp.com$grid?market=btc_usdt',
    );
    await tester.pumpAndSettle();
    expect(find.text('app-home'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('冷启动旧红包地址进入普通未匹配路由处理', (tester) async {
    final router = GoRouter(
      initialLocation: '/red-packet-main?id=42',
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      errorBuilder: (_, __) => const Scaffold(body: Text('unmatched-route')),
      routes: [_page('/', 'app-home')],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('unmatched-route'), findsOneWidget);
    expect(find.text('app-home'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

}

GoRoute _page(String path, String label) => GoRoute(
      path: path,
      builder: (_, __) => Scaffold(body: Text(label)),
    );
