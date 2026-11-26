import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  test('RWA 合约体验金前往交易切到 RWA 合约页', () {
    final event = futuresTradeEventForCoupon(MSXCouponContractScope.rwa);
    expect(event.type, MSXKlineMarketType.rwaFutures.futuresMarketKey());
    expect(event.type, 'rwa-futures');
  });

  test('币币合约体验金前往交易切到 U 本位合约页', () {
    final event = futuresTradeEventForCoupon(MSXCouponContractScope.crypto);
    expect(event.type, kFuturesU);
  });

  test('未指定适用合约时默认切到 U 本位合约页', () {
    expect(futuresTradeEventForCoupon(null).type, kFuturesU);
  });

  void testRedemptionNavigation(
    MSXCouponContractScope scope,
    String market, {
    bool tapImmediately = false,
  }) {
    testWidgets('兑换成功弹窗打开 $market，立即点击=$tapImmediately', (tester) async {
      await Lokalise.initMock();
      couponRedeemKycCheckOverride = (_) async => true;
      addTearDown(() => couponRedeemKycCheckOverride = null);

      final previousBus = eventBus;
      final testBus = MSXEventBus();
      eventBus = testBus;
      final tradeEvents = <MSXFuturesTabSelectEvent>[];
      final subscription =
          testBus.onSticky<MSXFuturesTabSelectEvent>().listen(tradeEvents.add);
      addTearDown(() async {
        await subscription.cancel();
        testBus.destroy();
        eventBus = previousBus;
      });

      final request = MSXRequest();
      final previousHost = request.host;
      request.host = 'coupon.test';
      var redemptions = 0;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        expect(options.method, 'POST');
        expect(options.uri.path, '/ex/act/welfare/use-bonus/1');
        redemptions++;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': true},
        ));
      });
      request.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        request.dioForTesting.interceptors.remove(interceptor);
        request.host = previousHost;
      });

      var refreshes = 0;
      final router = GoRouter(
        initialLocation: '/coupon-center',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(body: Text('home')),
          ),
          GoRoute(
            path: '/coupon-center',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => showRedemptionInstructionsDialog(
                  context: context,
                  couponDistributeRecordId: '1',
                  contractScope: scope,
                  onRefresh: () => refreshes++,
                ),
                child: const Text('redeem'),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ));
      await tester.pumpAndSettle();
      final l10n = Lt.of(tester.element(find.text('redeem')));
      await tester.tap(find.text('redeem'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.redeem_now));
      final goTrade = find.text(l10n.frozen_go_trade).hitTestable();
      if (tapImmediately) {
        // 在 500ms 节流窗口内等待真实弹窗按钮可以接收点击。
        for (var frame = 0; frame < 18 && goTrade.evaluate().isEmpty; frame++) {
          await tester.pump(const Duration(milliseconds: 25));
        }
      } else {
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.text(l10n.redemption_successful), findsOneWidget);
      expect(refreshes, 1);

      expect(goTrade, findsOneWidget);
      await tester.tap(goTrade);
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(find.text(l10n.redemption_successful), findsNothing);
      expect(tradeEvents.single.type, market);
      expect(tradeEvents.single.side, 'open');
      expect(tradeEvents.single.symbol, isNull);
      expect(redemptions, 1);
    });
  }

  testRedemptionNavigation(MSXCouponContractScope.crypto, kFuturesU,
      tapImmediately: true);
  testRedemptionNavigation(MSXCouponContractScope.crypto, kFuturesU);
  testRedemptionNavigation(MSXCouponContractScope.rwa, 'rwa-futures');
}
