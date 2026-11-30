import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_main_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart'
    as futures_account;
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _Repository extends MSXCouponCenterRepository {
  _Repository(this.coupon);
  final MSXCouponCenterCouponModel coupon;

  @override
  Future<List<MSXCouponCenterCouponCountModel>?> welfareUserCouponCount({
    MSXCouponContractScope? contractScope,
  }) async =>
      [];

  @override
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon({
    MSXCouponCenterCouponStatus? status,
    MSXCouponContractScope? contractScope,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) async =>
      MSXCouponCenterCouponPaging(
        hasNext: false,
        items: status == MSXCouponCenterCouponStatus.using ? [coupon] : [],
      );
}

/// 我的卡券中，两种适用市场的体验金都从「待使用」进入 RWA 合约交易。
void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
  });
  tearDown(() => MSXUserInfoCase().setUserInfoCase = null);

  Future<List<String?>> useCoupon(
      WidgetTester tester, MSXCouponCenterCouponModel coupon) async {
    final previousEventBus = eventBus;
    eventBus = MSXEventBus();
    final markets = <String?>[];
    final subscription = eventBus
        .onSticky<MSXFuturesTabSelectEvent>()
        .listen((event) => markets.add(event.type));
    addTearDown(() async {
      await subscription.cancel();
      eventBus.destroy();
      eventBus = previousEventBus;
    });
    final router = GoRouter(
      initialLocation: MSXCouponCenterRouters.couponCenterPath,
      routes: [
        GoRoute(
          path: MSXCouponCenterRouters.couponCenterPath,
          builder: (_, __) =>
              MSXCouponCenterMainPage(repository: _Repository(coupon)),
        ),
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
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
    final l10n = Lt.of(tester.element(find.byType(MSXCouponCenterMainPage)));
    await tester.tap(
      find.widgetWithText(Tab, l10n.coupon_center_coupon_status_active),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MSXCouponCenterCouponWidget), findsOneWidget);
    await tester.tap(find.text(l10n.coupon_center_to_use));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    return markets;
  }

  MSXCouponCenterCouponModel coupon(MSXCouponContractScope scope) =>
      MSXCouponCenterCouponModel(
        couponDistributeRecordId: 'using',
        contractScope: scope,
        userCouponStatus: MSXCouponCenterCouponStatus.using,
      );

  testWidgets('币币合约体验金点击去使用，回到首页并切到 RWA 合约', (tester) async {
    final markets =
        await useCoupon(tester, coupon(MSXCouponContractScope.crypto));
    expect(markets, ['rwa-futures']);
  });

  testWidgets('RWA 合约体验金点击去使用，回到首页并切到 RWA 合约', (tester) async {
    final markets =
        await useCoupon(tester, coupon(MSXCouponContractScope.rwa));
    expect(markets, ['rwa-futures']);
  });

  for (final replace in [false, true]) {
    testWidgets('我的卡券兑换后去交易选中 RWA，并刷新原市场卡券（替换旧体验金=$replace）',
        (tester) async {
      final previousBus = eventBus;
      final bus = MSXEventBus();
      eventBus = bus;
      final marketEvents = <MSXFuturesTabSelectEvent>[];
      final subscription =
          bus.onSticky<MSXFuturesTabSelectEvent>().listen(marketEvents.add);
      final previousOpen = futures_account.hasOpen;
      futures_account.hasOpen = true;
      final previousKycCheck = couponRedeemKycCheckOverride;
      couponRedeemKycCheckOverride = (_) async => true;
      addTearDown(() async {
        await subscription.cancel();
        eventBus = previousBus;
        bus.destroy();
        futures_account.hasOpen = previousOpen;
        couponRedeemKycCheckOverride = previousKycCheck;
      });

      final request = MSXRequest();
      final previousHost = request.host;
      request.host = 'coupon.test';
      var redeemed = false;
      var tradeRequestsAfterRedeem = 0;
      var holdTradeRequest = false;
      VoidCallback? finishOldTradeRequest;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        void reply(Object? result) => handler.resolve(Response(
              requestOptions: options,
              statusCode: 200,
              data: {'rc': 0, 'result': result},
            ));
        switch (options.uri.path) {
          case '/ex/act/welfare/user-coupon/count':
            reply([]);
            break;
          case '/ex/act/welfare/user-coupon':
            expect(options.queryParameters, isNot(contains('contractScope')));
            if (options.queryParameters['limit'] == 100) {
              expect(options.queryParameters['userCouponStatus'], 'ACTIVE');
              if (redeemed) tradeRequestsAfterRedeem++;
              if (holdTradeRequest) {
                holdTradeRequest = false;
                finishOldTradeRequest = () => reply({
                      'items': [
                        {
                          'couponDistributeRecordId': 'stale-coupon',
                          'contractScope': 'CRYPTO',
                          'userCouponStatus': 'ACTIVE',
                        },
                      ],
                    });
                return;
              }
            }
            reply({
              'hasNext': false,
              'items': [
                if (!redeemed)
                  {
                    'couponDistributeRecordId': 'coupon-to-redeem',
                    'contractScope': 'CRYPTO',
                    'userCouponStatus': 'ACTIVE',
                    'currency': 'usdt',
                  },
              ],
            });
            break;
          case '/ex/act/welfare/use-bonus/coupon-to-redeem':
            if (replace && options.uri.queryParameters['replace'] != 'true') {
              handler.resolve(Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'rc': 1,
                  'mc': inconsistentDeductionRatioAndExistenceBonus,
                  'ma': <String>[],
                },
              ));
            } else {
              redeemed = true;
              reply(true);
            }
            break;
          default:
            fail('Unexpected coupon request: ${options.uri.path}');
        }
      });
      request.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        request.dioForTesting.interceptors.remove(interceptor);
        request.host = previousHost;
      });

      final observer = LifecycleObserver();
      final controller = TabController(length: 3, initialIndex: 2, vsync: tester);
      final tradingList = GlobalKey();
      final router = GoRouter(
        observers: [observer],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: MSXJCFuturesTradeTabWidget(
                      coinType: MSXKlineMarketType.uType,
                      tabController: controller,
                    ),
                  ),
                  MSXFuturesCouponsTabSliver(
                    key: tradingList,
                    coinType: MSXKlineMarketType.uType,
                  ),
                ],
              ),
            ),
          ),
          ...MSXCouponCenterRouters.routersList,
        ],
      );
      addTearDown(observer.dispose);
      addTearDown(controller.dispose);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            builder: EasyLoading.init(),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            locale: const Locale('zh', 'CN'),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final originalState = tradingList.currentState;
      final card = find.byType(MSXCouponCenterCouponWidget);
      final header = find.byType(MSX_FuturesCouponsHeader);
      final l10n = Lt.of(tester.element(header));
      Finder couponCountTab(int count) => find.byWidgetPredicate((widget) {
            if (widget is! Tab) return false;
            final tabFinder = find.byWidget(widget);
            return find
                    .descendant(
                        of: tabFinder,
                        matching: find.text(l10n.futures_my_coupons))
                    .evaluate()
                    .isNotEmpty &&
                find
                    .descendant(of: tabFinder, matching: find.text('($count)'))
                    .evaluate()
                    .isNotEmpty;
          });
      expect(originalState, isNotNull);
      expect(card, findsOneWidget);
      expect(couponCountTab(1), findsOneWidget);
      await tester.tap(find.descendant(
        of: header,
        matching: find.text(l10n.futures_my_coupons),
      ));
      await tester.pumpAndSettle();
      // 在卡券中心打开期间保留一个交易区旧请求，模拟兑换前的快照迟到。
      holdTradeRequest = true;
      bus.fire(MSXFuturesCouponsRefreshEvent(coinType: MSXKlineMarketType.uType));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(finishOldTradeRequest, isNotNull);
      await tester.tap(find.text(l10n.go_redeem));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.redeem_now));
      await tester.pump();
      if (replace) {
        await tester.pumpAndSettle();
        expect(tradeRequestsAfterRedeem, 0);
        await tester.tap(find.text(l10n.confirm_removal));
      }
      // 等成功弹窗开始绘制，在 500ms 刷新延迟内交付旧响应。
      final success = find.text(l10n.redemption_successful);
      for (var frame = 0; frame < 25 && success.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(success, findsOneWidget);
      expect(redeemed, isTrue);
      expect(marketEvents, isEmpty);
      expect(tradeRequestsAfterRedeem, 0);
      finishOldTradeRequest!();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byWidgetPredicate(
        (widget) => widget is MSXCouponCenterCouponWidget &&
            widget.model.couponDistributeRecordId == 'stale-coupon',
        skipOffstage: false,
      ), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.frozen_go_trade));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(marketEvents.single.type, 'rwa-futures');
      expect(tradingList.currentState, same(originalState));
      expect(tradeRequestsAfterRedeem, 1);
      expect(card, findsNothing);
      expect(find.widgetWithText(Tab, l10n.futures_my_coupons), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(Tab, l10n.futures_my_coupons),
          matching: find.text('(1)'),
        ),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('去使用返回合约后，切换持仓和当前委托时仍能绘制页签', (tester) async {
    // 合约页签会查询待兑换卡券数量，切页测试使用固定响应。
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'coupon.test';
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.method, 'GET');
      expect(options.uri.path, '/ex/act/welfare/user-coupon');
      expect(options.queryParameters['userCouponStatus'],
          MSXCouponCenterCouponStatus.active.value);
      expect(options.queryParameters, isNot(contains('contractScope')));
      expect(options.queryParameters, isNot(contains('couponType')));
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'rc': 0,
          'result': {'items': <Object>[], 'hasNext': false},
        },
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
    });

    final previousNavigatorKey = Global.navigatorKey;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    addTearDown(() => Global.navigatorKey = previousNavigatorKey);
    final controller = TabController(length: 3, initialIndex: 2, vsync: tester);
    addTearDown(controller.dispose);
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: Column(children: [
            MSXJCFuturesTradeTabWidget(
              coinType: MSXKlineMarketType.uType,
              tabController: controller,
            ),
            // 在开始切换动画的同一帧移除导航树，复现绘制前已失效的上下文。
            AnimatedBuilder(
              animation: controller,
              builder: (_, __) => controller.index == 2
                  ? Offstage(
                      child: Navigator(
                        key: navigatorKey,
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => const SizedBox.shrink(),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const MSX_FuturesCouponsHeader(),
          ]),
        ),
      ),
      GoRoute(
        path: MSXCouponCenterRouters.couponCenterPath,
        builder: (_, __) => Scaffold(
          body: MSXCouponCenterMyCouponPage(
            status: MSXCouponCenterCouponStatus.using,
            repository: _Repository(coupon(MSXCouponContractScope.crypto)),
          ),
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          locale: const Locale('zh', 'CN'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final couponHeader = find.byType(MSX_FuturesCouponsHeader);
    final l10n = Lt.of(tester.element(couponHeader));
    await tester.tap(find.descendant(
      of: couponHeader,
      matching: find.text(l10n.futures_my_coupons),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.coupon_center_to_use));
    await tester.pumpAndSettle();

    final tabs = find.descendant(
      of: find.byType(TabBar),
      matching: find.byType(Tab),
    );
    for (final index in [0, 1]) {
      expect(navigatorKey.currentState, isNotNull);
      await tester.tap(tabs.at(index));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(controller.index, index);
      expect(navigatorKey.currentState, isNull);
      expect(tabs.hitTestable(), findsNWidgets(3));
      await tester.tap(tabs.at(2));
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
