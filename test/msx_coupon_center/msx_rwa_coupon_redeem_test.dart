import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  const recordId = '1234567890123456789';
  final card = find.byType(MSXCouponCenterCouponWidget);
  final sheet = find.byType(BottomSheet);

  var accountQueries = 0;
  var exchangeRequests = 0;
  var listQueries = 0;
  var kycChecks = 0;
  var accountStatusAvailable = true;
  var accountOpened = true;
  var regionQueries = 0;
  var openingRequests = 0;
  Completer<void>? pendingAccountResponse;
  Completer<void>? pendingRegionResponse;
  Completer<bool>? pendingKycResponse;
  String? redeemError;
  late GoRouter testRouter;
  late Map<String, String> transferQuery;
  late List<MSXFuturesTabSelectEvent> tradeEvents;
  late List<MSXFuturesCouponRedeemedEvent> redeemedEvents;

  setUp(() async {
    await Lokalise.initMock();
    MSXLoading.config(false);
    accountQueries = exchangeRequests = listQueries = kycChecks = 0;
    accountStatusAvailable = true;
    accountOpened = true;
    regionQueries = openingRequests = 0;
    pendingAccountResponse = null;
    pendingRegionResponse = null;
    pendingKycResponse = null;
    redeemError = null;
    transferQuery = {};
    tradeEvents = [];
    redeemedEvents = [];
    final bus = MSXEventBus();
    final previousBus = eventBus;
    eventBus = bus;
    final tradeSubscription =
        bus.onSticky<MSXFuturesTabSelectEvent>().listen(tradeEvents.add);
    final redeemedSubscription =
        bus.on<MSXFuturesCouponRedeemedEvent>().listen(redeemedEvents.add);
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    session.setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'coupon-test-session');
    final previousKycCheck = couponRedeemKycCheckOverride;
    couponRedeemKycCheckOverride = (_) async {
      kycChecks++;
      return pendingKycResponse?.future ?? Future<bool>.value(true);
    };
    addTearDown(() async {
      await tradeSubscription.cancel();
      await redeemedSubscription.cancel();
      bus.destroy();
      eventBus = previousBus;
      session.setUserInfoCase = previousUser;
      couponRedeemKycCheckOverride = previousKycCheck;
    });
  });

  Future<Lt> mount(
    WidgetTester tester, {
    MSXCouponCenterCouponStatus status = MSXCouponCenterCouponStatus.active,
    MSXCouponCenterTaskItemType activationTask =
        MSXCouponCenterTaskItemType.futuresFirstTradeVolume,
    String contractScope = 'RWA',
  }) async {
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'coupon.test';
    var redeemed = false;
    final interceptor =
        InterceptorsWrapper(onRequest: (options, handler) async {
      void reply(Map<String, dynamic> data) => handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: data,
          ));
      switch (options.uri.path) {
        case '/ex/act/welfare/user-coupon':
          listQueries++;
          reply({
            'rc': 0,
            'result': {
              'items': [
                if (!redeemed)
                  {
                    'couponDistributeRecordId': recordId,
                    'contractScope': contractScope,
                    'userCouponStatus': status.value,
                    'currency': 'usdt',
                    'balanceLowerLimit': '10',
                  },
              ],
            },
          });
          break;
        case '/ex/act/welfare/coupon-task/$recordId':
          reply({
            'rc': 0,
            'result': {
              'taskItemTypeConditions': [
                {
                  'taskItemType': activationTask.value,
                  'taskItemTypeConditions': '10',
                  'isFinished': false,
                },
              ],
            },
          });
          break;
        case '/ex/future-u/user/rwa/account/info':
          accountQueries++;
          await pendingAccountResponse?.future;
          reply({
            'code': 200,
            'data': accountStatusAvailable
                ? {'open': accountOpened}
                : {'unexpected': true},
          });
          break;
        case '/ex/future-u/user/account/region':
          regionQueries++;
          await pendingRegionResponse?.future;
          reply({'rc': 0, 'result': false});
          break;
        case '/ex/future-u/user/rwa/account/open':
          expectSync(options.method, 'POST');
          openingRequests++;
          accountOpened = true;
          reply({'rc': 0, 'result': true});
          break;
        case '/ex/act/welfare/use-bonus/$recordId':
          expectSync(options.method, 'POST');
          exchangeRequests++;
          if (redeemError == null) {
            redeemed = true;
            reply({'rc': 0, 'result': true});
          } else {
            reply({'rc': 1, 'mc': redeemError, 'ma': <String>[]});
          }
          break;
        default:
          fail('Unexpected coupon request: ${options.uri.path}');
      }
    });
    request.dioForTesting.interceptors.insert(0, interceptor);

    final previousKey = Global.navigatorKey;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    final router = GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: '/coupons',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/coupons',
          builder: (_, __) => Scaffold(
            body: MSXCouponCenterMyCouponPage(status: status),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.transferMainPath,
          builder: (_, state) {
            transferQuery = state.queryParams;
            return const Scaffold(body: Text('transfer'));
          },
        ),
      ],
    );
    testRouter = router;
    addTearDown(() {
      router.dispose();
      Global.navigatorKey = previousKey;
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
    });
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (_, ref, __) {
        kGlobalRef = ref;
        return MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            builder: EasyLoading.init(),
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    return Lt.of(tester.element(card));
  }

  for (final fromRules in [false, true]) {
    testWidgets('RWA 待兑换卡券可兑换并前往 RWA 交易，来自规则=$fromRules', (tester) async {
      final l10n = await mount(tester);
      expect(accountQueries, 1);
      expect(kycChecks, 0);
      expect(exchangeRequests, 0);
      expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
      expect(find.text(l10n.coupon_center_use_coming_soon), findsNothing);
      if (fromRules) {
        await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(
          of: sheet,
          matching: find.text(l10n.go_redeem),
        ));
        // 等兑换确认按钮可点击，保留规则确认与立即兑换之间的短时间窗口。
        final redeem = find.text(l10n.redeem_now).hitTestable();
        for (var frame = 0; frame < 18 && redeem.evaluate().isEmpty; frame++) {
          await tester.pump(const Duration(milliseconds: 25));
        }
      } else {
        await tester.tap(find.text(l10n.go_redeem));
        await tester.pumpAndSettle();
      }
      expect(accountQueries, 1);
      expect(kycChecks, 1);
      expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
      await tester.tap(find.text(l10n.redeem_now).hitTestable());
      await tester.pumpAndSettle();

      expect(exchangeRequests, 1);
      expect(listQueries, 2);
      expect(card, findsNothing);
      expect(redeemedEvents.single.coinType, MSXKlineMarketType.rwaFutures);
      await tester.tap(find.text(l10n.frozen_go_trade));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(tradeEvents.single.type, 'rwa-futures');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('普通合约待兑换列表不会预查 RWA 开户状态', (tester) async {
    await mount(tester, contractScope: 'CRYPTO');
    expect(accountQueries, 0);
    expect(kycChecks, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('开户和实名校验期间显示全局加载，通过后关闭并弹出说明', (tester) async {
    pendingAccountResponse = Completer<void>();
    pendingKycResponse = Completer<bool>();
    final l10n = await mount(tester);
    expect(accountQueries, 1);
    expect(EasyLoading.isShow, isFalse);

    await tester.tap(find.text(l10n.go_redeem));
    await tester.pump();
    expect(accountQueries, 1);
    expect(kycChecks, 0);
    expect(EasyLoading.isShow, isTrue);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.text(l10n.go_redeem), findsOneWidget);
    expect(
        find.descendant(
            of: card, matching: find.byType(CircularProgressIndicator)),
        findsNothing);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);

    pendingAccountResponse!.complete();
    await tester.pump(const Duration(milliseconds: 600));
    expect(EasyLoading.isShow, isTrue);
    expect(accountQueries, 1);
    expect(kycChecks, 1);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);

    await tester.tapAt(tester.getCenter(find.text(l10n.go_redeem)));
    await tester.pump();
    expect(kycChecks, 1);

    pendingKycResponse!.complete(true);
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isFalse);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    expect(exchangeRequests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('实名校验未通过时恢复兑换按钮，可再次点击', (tester) async {
    pendingKycResponse = Completer<bool>();
    final l10n = await mount(tester);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pump();
    expect(EasyLoading.isShow, isTrue);

    pendingKycResponse!.complete(false);
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isFalse);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    expect(exchangeRequests, 0);

    pendingKycResponse = null;
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pumpAndSettle();
    expect(kycChecks, 2);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('实名校验期间切换账号，旧请求完成后清理加载且不弹出说明', (tester) async {
    pendingKycResponse = Completer<bool>();
    final l10n = await mount(tester);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pump();
    expect(EasyLoading.isShow, isTrue);

    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 2, token: 'other-coupon-test-session');
    pendingKycResponse!.complete(true);
    await tester.pumpAndSettle();

    expect(EasyLoading.isShow, isFalse);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    expect(exchangeRequests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('实名校验期间离开卡券页，全局加载随页面关闭', (tester) async {
    pendingKycResponse = Completer<bool>();
    final l10n = await mount(tester);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pump();
    expect(EasyLoading.isShow, isTrue);

    testRouter.go('/');
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(card, findsNothing);
    expect(EasyLoading.isShow, isFalse);

    pendingKycResponse!.complete(true);
    await tester.pumpAndSettle();
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);
    expect(EasyLoading.isShow, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('预查发现未开户，点击兑换后才引导开户并继续实名校验', (tester) async {
    accountOpened = false;
    pendingRegionResponse = Completer<void>();
    pendingKycResponse = Completer<bool>();
    final l10n = await mount(tester);
    expect(accountQueries, 1);
    expect(regionQueries, 0);
    expect(find.text(l10n.open_rwa_futures_account), findsNothing);

    await tester.tap(find.text(l10n.go_redeem));
    for (var frame = 0; frame < 20 && regionQueries == 0; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(EasyLoading.isShow, isTrue);
    expect(regionQueries, 1);
    expect(find.text(l10n.open_rwa_futures_account), findsNothing);
    pendingRegionResponse!.complete();
    await tester.pumpAndSettle();
    expect(accountQueries, 2);
    expect(regionQueries, 1);
    expect(openingRequests, 0);
    expect(kycChecks, 0);
    expect(find.text(l10n.open_rwa_futures_account), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);

    await tester.tap(find.text(l10n.jc_sure));
    for (var frame = 0; frame < 30 && kycChecks == 0; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(EasyLoading.isShow, isTrue);
    expect(kycChecks, 1);
    pendingKycResponse!.complete(true);
    await tester.pumpAndSettle();
    expect(openingRequests, 1);
    expect(kycChecks, 1);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    expect(exchangeRequests, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('RWA 待激活卡券的交易任务前往 RWA 合约', (tester) async {
    final l10n = await mount(tester, status: MSXCouponCenterCouponStatus.init);
    expect(accountQueries, 0);
    await tester.tap(find.text(l10n.coupon_center_to_active));
    await tester.pumpAndSettle();
    expect(accountQueries, 1);
    expect(tradeEvents.single.type, 'rwa-futures');
    expect(exchangeRequests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('RWA 待激活卡券从使用规则前往 RWA 账户划转', (tester) async {
    final previousConfig = Global.channelConfigModel;
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig()..hideTransfer = false,
    );
    addTearDown(() => Global.channelConfigModel = previousConfig);
    final l10n = await mount(
      tester,
      status: MSXCouponCenterCouponStatus.init,
      activationTask: MSXCouponCenterTaskItemType.futuresFirstTransferInAssets,
    );
    await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: sheet,
      matching: find.text(l10n.coupon_center_to_active),
    ));
    await tester.pumpAndSettle();

    expect(accountQueries, 1);
    expect(find.text('transfer'), findsOneWidget);
    expect(transferQuery['toAccount'], MSXTransferAccountTag.RwaContract.value);
    expect(exchangeRequests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('RWA 账户状态未知时不发起兑换', (tester) async {
    accountStatusAvailable = false;
    final l10n = await mount(tester);
    expect(accountQueries, 1);
    expect(find.text(l10n.futures_account_status_unavailable), findsNothing);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pumpAndSettle();
    expect(accountQueries, 2);
    expect(find.text(l10n.futures_account_status_unavailable), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    expect(find.text(l10n.redeem_now), findsNothing);
    expect(kycChecks, 0);
    expect(exchangeRequests, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('RWA 兑换资金不足时打开划转并选择 RWA 合约账户', (tester) async {
    redeemError = insufficientCapital;
    final l10n = await mount(tester);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.redeem_now));
    await tester.pumpAndSettle();
    expect(exchangeRequests, 1);
    expect(listQueries, 1);
    expect(redeemedEvents, isEmpty);
    await tester.tap(find.text(l10n.transfer_now));
    await tester.pumpAndSettle();
    expect(find.text('transfer'), findsOneWidget);
    expect(transferQuery['toAccount'], MSXTransferAccountTag.RwaContract.value);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
