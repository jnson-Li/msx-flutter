import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_wallets/msx_index.dart';

void main() {
  test('钱包资金记录深链继续打开对应标签', () {
    final withdraw = Uri.parse(
      MSXRedirectRouteHandler.handleInitialRoute(
        'msxpro://app.com/wallets/funding-records?index=Withdraw',
      )!,
    );
    expect(withdraw.path, MSXRouterManifest.spotFundsHistoryPath);
    expect(withdraw.queryParameters, {'type': 'Withdraw'});

    final deposit = Uri.parse(
      MSXRedirectRouteHandler.handleInitialRoute('/wallets/funding-records')!,
    );
    expect(deposit.path, MSXRouterManifest.spotFundsHistoryPath);
    expect(deposit.queryParameters, {'type': 'Deposit'});
  });


  test('提币缺少币种时进入选币，非法类型回退为 0', () {
    final missing = Uri.parse(
      MSXRedirectRouteHandler.handleInitialRoute('/withdraw')!,
    );
    expect(missing.path, MSXWalletsRouters.withdrawCoinPath);

    final invalid = Uri.parse(
      MSXRedirectRouteHandler.handleInitialRoute(
        'msxpro://app.com/withdraw?currency=USDT&type=bad',
      )!,
    );
    expect(invalid.path, MSXWalletsRouters.withdrawMainPath);
    expect(invalid.queryParameters, {'coin': 'USDT', 'type': '0'});
  });

  test('划转缺参使用默认值，查询值中的分隔符保留在原字段', () {
    final target = Uri.parse(
      MSXRedirectRouteHandler.handleInitialRoute(
        '/transfer?symbol=RWA%26currencyName%3DOTHER',
      )!,
    );
    expect(target.path, MSXRouterManifest.transferMainPath);
    expect(target.queryParameters, {
      'fromAccount': 'SPOT',
      'toAccount': 'FUTURES_U',
      'currencyName': 'USDT',
      'symbolName': 'RWA&currencyName=OTHER',
    });
  });

  testWidgets('同帧重复派发交易链接只发送一次，并保留 RWA 产品和交易对', (
    tester,
  ) async {
    final events = <MSXTradeTabSelectEvent>[];
    final subscription =
        eventBus.onSticky<MSXTradeTabSelectEvent>().listen(events.add);
    addTearDown(subscription.cancel);
    const location = '/trade/spot?market=AAPL_USDT&side=buy&product=rwa';
    expect(MSXRedirectRouteHandler.handleInitialRoute(location), '/');
    expect(MSXRedirectRouteHandler.handleInitialRoute(location), '/');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(events, hasLength(1));
    expect(events.single.symbol, 'AAPL_USDT');
    expect(events.single.spotProduct, MSXSpotProduct.rwa);
    expect(MSXRedirectRouteHandler.handleInitialRoute(location), '/');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(events, hasLength(2));
  });

  testWidgets('冷启动打开已退役钱包地址时进入普通未匹配页面', (tester) async {
    final router = GoRouter(
      initialLocation: '/web3WalletEntry/home',
      redirect: (_, state) =>
          MSXRedirectRouteHandler.handleInitialRoute(state.location),
      errorBuilder: (_, __) => const Text('unmatched-route'),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('Home')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('unmatched-route'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });
}
