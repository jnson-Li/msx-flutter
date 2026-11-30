import 'dart:async';

import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:get/get.dart' show Get, Inst;
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart'
    as futures_account;
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  Finder findTradeTab(String title, [int? count]) {
    return find.byWidgetPredicate((widget) {
      if (widget is! Tab) return false;
      final tabFinder = find.byWidget(widget);
      final hasTitle = find
          .descendant(of: tabFinder, matching: find.text(title))
          .evaluate()
          .isNotEmpty;
      if (!hasTitle) return false;
      if (count == null) {
        return find
            .descendant(of: tabFinder, matching: find.textContaining('('))
            .evaluate()
            .isEmpty;
      }
      return find
          .descendant(of: tabFinder, matching: find.text('($count)'))
          .evaluate()
          .isNotEmpty;
    });
  }

  setUp(() async {
    await Lokalise.initMock();
    couponRedeemKycCheckOverride = (_) async => true;
  });
  tearDown(() => couponRedeemKycCheckOverride = null);
  test('顶部持仓数量只统计有效持仓', () {
    final positions = [
      MSXFuturesPositionModel.fromMap({'positionSize': '2'}),
      MSXFuturesPositionModel.fromMap({'positionSize': '0'}),
      MSXFuturesPositionModel.fromMap({'positionSize': '-1'}),
    ];

    expect(countActiveFuturesPositions(positions), 1);
  });

  test('底部列表清空后顶部持仓数量为零', () {
    expect(countActiveFuturesPositions(const []), 0);
  });

  testWidgets('RWA 持仓记录不依赖交易币对或开户缓存，首次点击即进入仓位历史',
      (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    session.setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
    addTearDown(() => session.setUserInfoCase = previousUser);
    final previousNavigatorKey = Global.navigatorKey;
    final previousLoginFlag = MSXLoginRouters.hasInLoginPage;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    MSXLoginRouters.hasInLoginPage = false;
    addTearDown(() {
      Global.navigatorKey = previousNavigatorKey;
      MSXLoginRouters.hasInLoginPage = previousLoginFlag;
    });
    final tabs = TabController(length: 3, vsync: tester);
    addTearDown(tabs.dispose);
    final http = MSXRequest();
    final previousHost = http.host;
    http.host = 'fixture.invalid';
    final paths = <String>[];
    final interceptor = InterceptorsWrapper(onRequest: (request, handler) {
      paths.add(request.uri.path);
      handler.resolve(Response(
        requestOptions: request,
        statusCode: 200,
        data: '{"rc":0,"result":{"items":[]}}',
      ));
    });
    http.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      http.dioForTesting.interceptors.remove(interceptor);
      http.host = previousHost;
    });
    final router = GoRouter(navigatorKey: navigatorKey, routes: [
      GoRoute(path: '/', builder: (_, __) => Scaffold(
        body: MSXJCFuturesTradeTabWidget(coinType: market, tabController: tabs),
      )),
      GoRoute(
        path: MSXJCFuturesRouters.futuresHistoryRecordPage,
        builder: (_, state) => Scaffold(
          body: Text('${state.queryParams['coinType']}:${state.queryParams['index']}'),
        ),
      ),
      GoRoute(
        path: MSXLoginRouters.loginPage,
        builder: (_, __) => const Scaffold(body: Text('Login route')),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          theme: MSXJCThemeData.light,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final records = find.byWidgetPredicate((widget) {
      if (widget is! SvgPicture) return false;
      final loader = widget.bytesLoader;
      return loader is SvgAssetLoader &&
          loader.assetName == MsximageAsset.assetSvgMsxSpotOrder;
    });
    await tester.tap(records);
    await tester.pumpAndSettle();
    expect(find.text('${market.value}:2'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    tabs.index = 1;
    await tester.pumpAndSettle();
    await tester.tap(records);
    await tester.pumpAndSettle();
    expect(find.text('${market.value}:0'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    session.setUserInfoCase = null;
    await tester.tap(records);
    await tester.pumpAndSettle();
    expect(find.text('Login route'), findsOneWidget);
    expect(find.text('${market.value}:0'), findsNothing);
    expect(paths, isNot(contains('/ex/future-u/user/account/info')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Future<void> verifyCouponFlow(
    WidgetTester tester,
    MSXKlineMarketType market,
    String scope,
  ) async {
    final isRwa = scope == 'RWA';
    MSXLoading.config(false);
    const balancePath = '/ex/future-u/user/balance/detail';
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.reset);
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    final previousKey = Global.navigatorKey;
    final previousAccountStatus = futures_account.hasOpen;
    futures_account.hasOpen = !isRwa;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'fixture-session');
    final http = MSXRequest();
    final previousHost = http.host;
    http.host = 'fixture.invalid';
    void Function(Object?)? completeRule;
    const limit = '9007199254740992.0002';
    var walletBalance = '9007199254740992.0001';
    final redeemed = <String>[];
    var listRequests = 0;
    var rwaAccountRequests = 0;
    bool? rwaAccountOpen;
    Completer<void>? pendingBalance;
    var balanceRequests = 0;
    // 为 true 时列表在最前面多返回一张券，用于模拟校验期间卡片位置变化。
    var prependCoupon = false;

    // 拦截真实列表、余额和规则请求，规则响应由测试决定何时返回。
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) async {
      void replyRaw(String data) => handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: data,
          ));
      void reply(Object? data) => handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: {'rc': 0, 'result': data},
          ));

      if (options.uri.path.endsWith('/coupon-task/rule-fixture')) {
        expect(options.responseType, ResponseType.plain);
        completeRule = reply;
      } else if (options.uri.path.endsWith('/coupon-task/bonus-fixture')) {
        reply({'taskItemTypeConditions': []});
      } else if (options.uri.path.endsWith('/user-coupon')) {
        listRequests++;
        expect(options.responseType, ResponseType.plain);
        expect(options.queryParameters, isNot(contains('contractScope')));
        expect(options.queryParameters, isNot(contains('couponType')));
        expect(options.queryParameters['userCouponStatus'], 'ACTIVE');
        replyRaw('''{"rc":0,"result":{"items":[
            ${prependCoupon ? '''{
              "couponDistributeRecordId":"prepended-fixture",
              "contractScope":"$scope",
              "userCouponStatus":"ACTIVE",
              "currency":"USDT",
              "distributeAmount":1,
              "underlyingType":"U_BASED"
            },''' : ''}
            {
              "couponDistributeRecordId":"rule-fixture",
              "contractScope":"$scope",
              "userCouponStatus":"ACTIVE",
              "currency":"USDT",
              "distributeAmount":2.67505,
              "deductionRatio":0.58,
              "underlyingType":"U_BASED",
              "balanceLowerLimit":$limit
            },
            ${redeemed.isEmpty ? '''{
              "couponDistributeRecordId":"bonus-fixture",
              "contractScope":"$scope",
              "userCouponStatus":"ACTIVE",
              "currency":"USDT",
              "distributeAmount":10.12345,
              "underlyingType":"U_BASED"
            },''' : ''}
            {
              "couponDistributeRecordId":"other-market-bonus",
              "contractScope":"${isRwa ? 'CRYPTO' : 'RWA'}",
              "userCouponStatus":"ACTIVE"
            },
            {
              "couponDistributeRecordId":"unexpected-grant",
              "couponType":"FUTURE_EXPERIENCE",
              "userCouponStatus":"ACTIVE",
              "symbols":["btc_usdt"]
            },
            {
              "couponDistributeRecordId":"unexpected-deduction",
              "couponType":"DEDUCTION",
              "userCouponStatus":"ACTIVE"
            }
          ]}}''');
      } else if (options.uri.path.endsWith('/use-bonus/bonus-fixture')) {
        expect(options.method, 'POST');
        redeemed.add(options.uri.pathSegments.last);
        reply(true);
      } else if (options.uri.path == '/ex/future-u/user/account/info' && isRwa) {
        rwaAccountRequests++;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'code': 200, 'data': {'open': rwaAccountOpen}},
        ));
      } else if (options.uri.path == balancePath) {
        balanceRequests++;
        expect(options.queryParameters['coin'], 'usdt');
        await pendingBalance?.future;
        reply({'bonus': '1.005', 'walletBalance': walletBalance});
      } else {
        fail('Unexpected request path: ${options.uri.path}');
      }
    });
    http.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      http.dioForTesting.interceptors.remove(interceptor);
      http.host = previousHost;
      session.setUserInfoCase = previousUser;
      Global.navigatorKey = previousKey;
      futures_account.hasOpen = previousAccountStatus;
    });

    final container = ProviderContainer();
    final tabs = TabController(length: 3, initialIndex: 2, vsync: tester);
    addTearDown(container.dispose);
    addTearDown(tabs.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          navigatorKey: navigatorKey,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          builder: EasyLoading.init(builder: (_, child) => Overlay(initialEntries: [
            OverlayEntry(builder: (_) => child!),
          ])),
          home: Scaffold(
            body: Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return Column(children: [
                MSXJCFuturesTradeTabWidget(coinType: market, tabController: tabs),
                Expanded(child: CustomScrollView(slivers: [
                  MSXFuturesCouponsTabSliver(coinType: market),
                ])),
              ]);
            }),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    Finder couponCard(String id) => find.byWidgetPredicate(
          (widget) => widget is MSXCouponCenterCouponWidget &&
              widget.model.couponDistributeRecordId == id,
        );
    Finder cardText(Finder card, String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(find.byType(MSXCouponCenterCouponWidget), findsNWidgets(3));
    expect(couponCard('other-market-bonus'), findsOneWidget);
    expect(couponCard('unexpected-grant'), findsNothing);
    expect(couponCard('unexpected-deduction'), findsNothing);
    final card = couponCard('rule-fixture');
    final cardContext = tester.element(card);
    final l10n = Lt.of(cardContext);
    for (final id in ['rule-fixture', 'bonus-fixture', 'other-market-bonus']) {
      expect(cardText(couponCard(id), '合约体验金'), findsOneWidget);
    }
    expect(MediaQuery.sizeOf(cardContext).width, 320);
    final cardSurface = find.descendant(of: card, matching: find.byType(Material));
    expect(tester.getTopLeft(cardSurface.first).dx, 16);
    expect(find.byType(MSX_SummaryRow), findsNothing);
    expect(find.text('1.01 USDT'), findsNothing);
    expect(find.text('9007199254740993.01 USDT'), findsNothing);
    expect(find.text(l10n.futures_coupons_list_title), findsOneWidget);
    expect(find.byType(MSX_FuturesCouponsHeader), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(MSX_FuturesCouponsHeader),
            matching: find.text(l10n.futures_my_coupons)),
        findsOneWidget);
    expect(findTradeTab(l10n.futures_my_coupons, 3), findsOneWidget);
    expect(cardText(card, '2.67505'), findsOneWidget);
    expect(cardText(card, 'USDT'), findsOneWidget);
    expect(cardText(card, l10n.coupon_center_validity_label.trimRight()),
        findsOneWidget);
    if (isRwa) {
      await tester.tap(cardText(card, l10n.go_redeem));
      await tester.pumpAndSettle();
      expect(find.text(l10n.futures_account_status_unavailable), findsOneWidget);
      expect(EasyLoading.isShow, isFalse);
      expect(find.byType(BottomSheet), findsNothing);
      expect(redeemed, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      rwaAccountOpen = true;
    }
    expect(find.descendant(
      of: card,
      matching: find.textContaining(l10n.futures_balance_own_funds),
    ), findsNothing);
    final ruleLink = cardText(card, l10n.coupon_center_coupon_usage_rules);
    await tester.tap(ruleLink);
    await tester.pumpAndSettle();
    expect(completeRule, isNotNull);
    completeRule!({'taskItemTypeConditions': []});
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(find.byType(MSX_CouponRuleContent), findsOneWidget);
    expect(find.text('58%'), findsOneWidget);
    expect(find.text(l10n.futures_balance_own_funds), findsOneWidget);
    expect(cardText(sheet, l10n.type), findsNothing);
    expect(cardText(sheet, l10n.futures_coupons_u_contract), findsNothing);
    pendingBalance = Completer<void>();
    await tester.tap(find.descendant(of: sheet, matching: find.text(l10n.go_redeem)));
    await tester.pump();
    expect(EasyLoading.isShow, isTrue);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    pendingBalance.complete();
    pendingBalance = null;
    await tester.pumpAndSettle();
    expect(find.text(l10n.i_know), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    expect(find.textContaining(limit), findsWidgets);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    // 两个入口在大额近似相等时都应准确拦截，余额恰好达标时显示兑换说明。
    final redeem = find.descendant(of: card, matching: find.text(l10n.go_redeem));
    await tester.tap(redeem);
    await tester.pumpAndSettle();
    expect(find.text(l10n.i_know), findsOneWidget);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    walletBalance = limit;
    final pendingKyc = Completer<bool>();
    var kycChecks = 0;
    couponRedeemKycCheckOverride = (_) {
      kycChecks++;
      return pendingKyc.future;
    };
    pendingBalance = Completer<void>();
    await tester.tap(redeem);
    for (var frame = 0; frame < 20 && balanceRequests < 3; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(balanceRequests, 3);
    expect(EasyLoading.isShow, isTrue);
    expect(kycChecks, 0);
    await tester.tapAt(tester.getCenter(redeem));
    await tester.pump();
    expect(balanceRequests, 3);
    pendingBalance.complete();
    pendingBalance = null;
    for (var frame = 0; frame < 20 && kycChecks == 0; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(kycChecks, 1);
    expect(EasyLoading.isShow, isTrue);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    // 实名校验期间列表刷新会换成新的券对象，且前面插入新券使卡片下移，
    // 同一张券仍应继续弹出兑换说明。
    final cardIndexBefore = tester
        .widgetList<MSXCouponCenterCouponWidget>(
            find.byType(MSXCouponCenterCouponWidget))
        .toList()
        .indexWhere((w) => w.model.couponDistributeRecordId == 'rule-fixture');
    final requestsBeforeRefresh = listRequests;
    prependCoupon = true;
    eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: market));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(listRequests, greaterThan(requestsBeforeRefresh));
    expect(couponCard('prepended-fixture'), findsOneWidget);
    expect(
        tester
            .widgetList<MSXCouponCenterCouponWidget>(
                find.byType(MSXCouponCenterCouponWidget))
            .toList()
            .indexWhere(
                (w) => w.model.couponDistributeRecordId == 'rule-fixture'),
        cardIndexBefore + 1);
    expect(EasyLoading.isShow, isTrue);
    pendingKyc.complete(true);
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isFalse);
    expect(redeemed, isEmpty);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    prependCoupon = false;

    // 券面使用统一的金额和币种展示，卡券限制从规则入口查看。
    final bonus = couponCard('bonus-fixture');
    expect(cardText(bonus, '10.12345'), findsOneWidget);
    expect(cardText(bonus, 'USDT'), findsOneWidget);
    final bonusSurface =
        find.descendant(of: bonus, matching: find.byType(Material)).first;
    expect(tester.getTopLeft(bonusSurface).dy -
        tester.getBottomLeft(cardSurface.first).dy, 12);
    expect(tester.takeException(), isNull);

    // 窄屏断言覆盖列表，随后用正常宽度验证兑换流程。
    tester.view.physicalSize = const Size(480, 844);
    await tester.pumpAndSettle();

    // 体验金券兑换使用该券的记录并刷新列表。
    final redeemAction = cardText(bonus, l10n.go_redeem);
    await tester.ensureVisible(redeemAction);
    await tester.tap(redeemAction);
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    await tester.tap(find.text(l10n.redeem_now));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(redeemed, ['bonus-fixture']);
    // 首次加载、校验期间的主动刷新、兑换成功后的刷新各一次。
    expect(listRequests, 3);
    expect(find.text(l10n.redemption_successful), findsOneWidget);
    expect(bonus, findsNothing);
    if (isRwa) {
      expect(rwaAccountRequests, greaterThan(0));
      expect(futures_account.hasOpen, isFalse);
    }
    expect(findTradeTab(l10n.futures_my_coupons, 2), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));

    completeRule = null;
    await tester.ensureVisible(ruleLink);
    await tester.tap(ruleLink);
    await tester.pumpAndSettle();
    expect(completeRule, isNotNull);
    final kycBeforeLogout = Completer<bool>();
    var logoutKycChecks = 0;
    couponRedeemKycCheckOverride = (_) {
      logoutKycChecks++;
      return kycBeforeLogout.future;
    };
    await tester.tap(redeem);
    for (var frame = 0; frame < 20 && logoutKycChecks == 0; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(logoutKycChecks, 1);
    expect(EasyLoading.isShow, isTrue);
    final pendingCardContext = tester.element(card);
    final tab = find.byType(MSXFuturesCouponsTabSliver);
    final tabState = tester.state(tab);
    session.setUserInfoCase = null;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(pendingCardContext.mounted, isFalse);
    expect(tester.state(tab), same(tabState));
    expect(EasyLoading.isShow, isFalse);

    completeRule!(null);
    kycBeforeLogout.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(redeemed, ['bonus-fixture']);
    expect(find.text(l10n.network_error_and_retry), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }

  testWidgets('普通合约展示两种体验金，按 RWA 券校验账户并兑换', (tester) async {
    await verifyCouponFlow(tester, MSXKlineMarketType.uType, 'RWA');
  });

  testWidgets('RWA 合约展示两种体验金，按币币券校验账户并兑换', (tester) async {
    await verifyCouponFlow(tester, MSXKlineMarketType.rwaFutures, 'CRYPTO');
  });

  testWidgets('合约卡券数量按需更新，交易对、持仓和委托更新不查卡券', (tester) async {
    const market = MSXKlineMarketType.uType;
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'fixture-session');
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'fixture.invalid';
    final queries = <Map<String, dynamic>>[];
    final paths = <String>[];
    var redeemed = false;
    var recordId = 'initial-trial';
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      paths.add(options.uri.path);
      queries.add(options.queryParameters);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: redeemed ? '{"rc":0,"result":{"items":[]}}'
            : '{"rc":0,"result":{"items":['
            '{"couponType":"FUTURE_BONUS","couponDistributeRecordId":"$recordId",'
            '"userCouponStatus":"ACTIVE","symbols":["eth_usdt"]},'
            '{"contractScope":"RWA","couponDistributeRecordId":"rwa-trial",'
            '"userCouponStatus":"ACTIVE"},'
            '{"couponType":"FUTURE_EXPERIENCE","symbols":["btc_usdt"]},'
            '{"couponType":"DEDUCTION"}]}}',
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
      session.setUserInfoCase = previousUser;
    });
    final container = ProviderContainer();
    final controller = TabController(length: 3, vsync: tester);
    addTearDown(container.dispose);
    addTearDown(controller.dispose);
    final state = container.read(futuresStateProvider(type: market).notifier);
    state.updateSymbol(MSXFuturesSymbolModel.fromMap({'symbol': 'btc_usdt'}));
    final badge = Get.put(MSXFutureCouponBadgeService(
      loadCouponBalances: () async => [],
      readTipClosedDate: () async => null,
    ));
    addTearDown(() => Get.delete<MSXFutureCouponBadgeService>(force: true));
    var refreshVersion = 0;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: StatefulBuilder(builder: (_, setState) {
            // 与合约页一致，只挂载当前列表，并将同一页签再次点击传给现有列表。
            return Column(children: [
              MSXJCFuturesTradeTabWidget(
                coinType: market,
                tabController: controller,
                onCouponsTabTap: () => setState(() => refreshVersion++),
              ),
              Expanded(child: AnimatedBuilder(
                animation: controller,
                builder: (_, __) => CustomScrollView(slivers: [
                  if (controller.index == 2)
                    MSXFuturesCouponsTabSliver(
                      coinType: market,
                      refreshVersion: refreshVersion,
                    ),
                ]),
              )),
            ]);
          })),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(queries.single, isNot(contains('contractScope')));
    expect(queries.single, isNot(contains('couponType')));
    expect(queries.single, containsPair('userCouponStatus', 'ACTIVE'));
    expect(findTradeTab('我的卡券', 2), findsOneWidget);
    state.updateSymbol(MSXFuturesSymbolModel.fromMap({'symbol': 'eth_usdt'}));
    await tester.pumpAndSettle();
    expect(queries, hasLength(1));
    expect(findTradeTab('我的卡券', 2), findsOneWidget);

    // 模拟持仓和委托轮询写入 Provider，两个页签仍更新各自的数量。
    state.updateAllPositionList([
      MSXFuturesPositionModel.fromMap({'positionSize': '2'}),
    ]);
    state.updateAllLimitMarketEntrustList([
      MSXFuturesOrderModel.fromMap({'symbol': 'eth_usdt'}),
    ]);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MSXJCFuturesTradeTabWidget));
    final l10n = Lt.of(context);
    expect(findTradeTab(l10n.futures_position_name, 1), findsOneWidget);
    expect(findTradeTab(l10n.current_ordering, 1), findsOneWidget);
    badge.availableCoupons.refresh();
    await tester.pumpAndSettle();
    expect(queries, hasLength(1));

    final oldSession = session.sessionGeneration;
    session.setUserInfoCase = null;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(find.text('我的卡券'), findsOneWidget);
    expect(queries, hasLength(1));

    session.setUserInfoCase = MSXUserInfoModel(userId: 2, token: 'fixture-session');
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(queries, hasLength(2));
    expect(queries.last, isNot(contains('contractScope')));
    expect(findTradeTab('我的卡券', 2), findsOneWidget);

    // 当前是持仓页签，卡券列表未挂载，页签数独立刷新。
    eventBus.fire(MSXFuturesCouponRedeemedEvent(
        coinType: market, session: oldSession));
    await tester.pumpAndSettle();
    expect(queries, hasLength(2));

    // 其他市场发生兑换后，当前市场的统一券数也要刷新。
    redeemed = true;
    eventBus.fire(MSXFuturesCouponRedeemedEvent(
        coinType: MSXKlineMarketType.rwaFutures,
        session: session.sessionGeneration));
    await tester.pumpAndSettle();
    expect(queries, hasLength(3));
    expect(queries.last, isNot(contains('contractScope')));
    expect(find.text('我的卡券'), findsOneWidget);

    final couponTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.byType(Tab),
    ).at(2);
    final positionTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.byType(Tab),
    ).first;
    final cards = find.byType(MSXCouponCenterCouponWidget);
    redeemed = false;
    recordId = 'opened';
    await tester.tap(couponTab);
    await tester.pumpAndSettle();
    expect(queries, hasLength(4));
    expect(tester.widgetList<MSXCouponCenterCouponWidget>(cards)
        .map((card) => card.model.couponDistributeRecordId),
        ['opened', 'rwa-trial']);
    expect(findTradeTab('我的卡券', 2), findsOneWidget);

    redeemed = true;
    await tester.tap(couponTab);
    // 已选中的页签没有切换动画，先绘制一帧让列表接收本次点击。
    await tester.pump();
    await tester.pumpAndSettle();
    expect(queries, hasLength(5));
    expect(cards, findsNothing);
    expect(find.widgetWithText(Tab, '我的卡券'), findsOneWidget);

    await tester.tap(positionTab);
    await tester.pumpAndSettle();
    expect(queries, hasLength(5));
    redeemed = false;
    recordId = 'reopened';
    await tester.tap(couponTab);
    await tester.pumpAndSettle();
    expect(queries, hasLength(6));
    expect(tester.widgetList<MSXCouponCenterCouponWidget>(cards)
        .map((card) => card.model.couponDistributeRecordId),
        ['reopened', 'rwa-trial']);

    // 卡券页已打开时，登录只通过列表更新卡片和页签数。
    session.setUserInfoCase = null;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(queries, hasLength(6));
    expect(cards, findsNothing);
    session.setUserInfoCase = MSXUserInfoModel(userId: 3, token: 'fixture-session');
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(queries, hasLength(7));
    expect(cards, findsNWidgets(2));

    await tester.tap(positionTab);
    await tester.pumpAndSettle();
    redeemed = true;
    eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: market));
    await tester.pumpAndSettle();
    expect(queries, hasLength(8));
    expect(find.widgetWithText(Tab, '我的卡券'), findsOneWidget);

    expect(paths, everyElement('/ex/act/welfare/user-coupon'));
    expect(queries, everyElement(isNot(contains('contractScope'))));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // 挂载真实 TabBar，验证两种合约均提供持仓、委托和卡券三个页签。
  // 使用默认未登录 Provider 状态，不访问账号接口或初始化外部服务。
  for (final market in [MSXKlineMarketType.rwaFutures, MSXKlineMarketType.uType]) {
    testWidgets('trade header coupon visibility for ${market.name}', (tester) async {
      const count = 3;
      final controller = TabController(length: count, vsync: tester);
      addTearDown(controller.dispose);
      await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(body: MSXJCFuturesTradeTabWidget(
              coinType: market, tabController: controller,
            )),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(count));
      expect(find.text('我的卡券'), findsOneWidget);
      await tester.tap(find.byType(Tab).at(1));
      await tester.pumpAndSettle();
      expect(controller.index, 1);
      await tester.tap(find.text('我的卡券'));
      await tester.pumpAndSettle();
      expect(controller.index, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('底部页签标题文字底部对齐、14px 字号 W500 字重，且与括号间距为 2',
      (tester) async {
    const market = MSXKlineMarketType.uType;
    final container = ProviderContainer();
    final controller = TabController(length: 3, vsync: tester);
    addTearDown(container.dispose);
    addTearDown(controller.dispose);
    container
        .read(futuresStateProvider(type: market).notifier)
        .updateAllPositionList([
      MSXFuturesPositionModel.fromMap({'positionSize': '2'}),
    ]);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXJCFuturesTradeTabWidget(
              coinType: market,
              tabController: controller,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final l10n =
        Lt.of(tester.element(find.byType(MSXJCFuturesTradeTabWidget)));
    final positionTab = findTradeTab(l10n.futures_position_name, 1);
    expect(positionTab, findsOneWidget);

    final titleFinder = find.descendant(
      of: positionTab,
      matching: find.text(l10n.futures_position_name),
    );
    final countFinder = find.descendant(
      of: positionTab,
      matching: find.text('(1)'),
    );
    final titleRect = tester.getRect(titleFinder);
    final countRect = tester.getRect(countFinder);
    final tabRect = tester.getRect(positionTab);
    final tabBarRect = tester.getRect(find.byType(TabBar));

    // 标题与括号间距为 2，且在 3px 下划线指示条上方保留 6px 间距
    expect(countRect.left - titleRect.right, closeTo(2.0, 0.1));
    expect(tabRect.bottom - titleRect.bottom, closeTo(6.0, 0.5));
    expect(tabBarRect.bottom - titleRect.bottom, closeTo(9.0, 0.5));
    expect(titleRect.bottom, closeTo(countRect.bottom, 0.1));

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.labelStyle?.fontSize, 14);
    expect(tabBar.labelStyle?.fontWeight, FontWeight.w500);
    expect(tabBar.unselectedLabelStyle?.fontSize, 14);
    expect(tabBar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
    expect(
      DefaultTextStyle.of(tester.element(titleFinder)).style.fontSize,
      14,
    );
    expect(
      DefaultTextStyle.of(tester.element(titleFinder)).style.fontWeight,
      FontWeight.w500,
    );
  });
}
