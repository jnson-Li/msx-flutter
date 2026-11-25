import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_quota/msx_quota_open_target.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import '../../msx_corporate_action/msx_corporate_action_fake_repository.dart';
import 'personal_center_security_fixture.dart';

class _PersonalCenterWithoutNetwork extends MSXPersonalCenterPage {
  // 个人中心进入时会请求 C-3 角标，统一注入不联网的假仓库
  _PersonalCenterWithoutNetwork({super.securityState})
      : super(
            corporateActionRepository:
                MSXCorporateActionFakeSummaryRepository());

  @override
  MSXPersonalCenterPageState createState() => _PersonalCenterState();
}

class _PersonalCenterState extends MSXPersonalCenterPageState {
  // 保留真实页面与导航生命周期，只隔离可见时无关的版本请求。
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
}

void main() {
  late PersonalCenterSecurityFixture security;

  setUp(() async {
    await Lokalise.initMock();
    security = PersonalCenterSecurityFixture();
    MSXLoginRouters.hasInLoginPage = false;
    const analytics = MethodChannel('sensors_analytics_flutter_plugin');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(analytics, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(analytics, null));
    final previous = MSXUserInfoCase().getUserInfoCase;
    final previousConfig = Global.channelConfigModel;
    final previousAppInfo = MSXAppInfoManager().appInfo;
    MSXUserInfoCase().setUserInfoCase = null;
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: false),
    );
    addTearDown(() {
      MSXUserInfoCase().setUserInfoCase = previous;
      Global.channelConfigModel = previousConfig;
      MSXAppInfoManager().appInfo = previousAppInfo;
    });
  });

  MSXInitRequest? webRequest;

  // 挂载真实个人中心并保留路由和生命周期，仅隔离网络及原生埋点。
  Future<GoRouter> pumpPage(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool dark = false,
    bool settle = true,
  }) async {
    final observer = LifecycleObserver();
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/personal-center',
      observers: [observer],
      routes: [
        GoRoute(
            path: MSXRouterManifest.webViewPage,
            builder: (_, state) {
              webRequest = state.extra as MSXInitRequest;
              return const Scaffold(body: Text('web'));
            }),
        GoRoute(
            path: '/', builder: (_, __) => const Scaffold(body: Text('home'))),
        GoRoute(
            path: '/personal-center',
            builder: (_, __) =>
                _PersonalCenterWithoutNetwork(securityState: security.state)),
        GoRoute(
            path: MSXLoginRouters.loginPage,
            builder: (_, __) => const Scaffold(body: Text('login'))),
        // 公司行动页使用真实路由表，验证入口落地到真实页面
        ...MSXCorporateActionRouters.routersList,
      ],
    );
    addTearDown(router.dispose);
    addTearDown(observer.dispose);
    await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales),
    )));
    if (settle) await tester.pumpAndSettle();
    return router;
  }

  Finder entry(MSXUserCenterRowType type) =>
      find.byKey(ValueKey('personal_center_${type.name}'));

  testWidgets('首页已预加载时，个人中心首帧同时展示UID和安全等级且不重复请求', (tester) async {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture', userId: 88, userAccountLevel: 1);
    await tester.runAsync(() => security.state.refreshIfNeeded());
    security.expectLoaded();
    expect(
        security.requestedPaths
            .where((path) => path == PersonalCenterSecurityFixture.userPath),
        hasLength(1));
    final router = await pumpPage(tester, settle: false);
    // GoRouter 完成初始路由及本地化挂载，不等待任何等级网络请求。
    await tester.pump();
    expect(find.text('UID:88'), findsOneWidget);
    expect(find.text('Medium Safety'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(
        security.requestedPaths
            .where((path) => path == PersonalCenterSecurityFixture.userPath),
        hasLength(1));
    router.push('/');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('UID:88'), findsOneWidget);
    expect(find.text('Medium Safety'), findsOneWidget);
    expect(
        security.requestedPaths
            .where((path) => path == PersonalCenterSecurityFixture.userPath),
        hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('首次加载等待配置时保留UID，等级返回后徽标宽度不变且复用预加载请求', (tester) async {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture', userId: 88, userAccountLevel: 1);
    late Completer<void> gate;
    late Future<void> preload;
    await tester.runAsync(() async {
      gate = Completer<void>();
      security.configsGate = gate.future;
      preload = security.state.refreshIfNeeded();
      await Future<void>.delayed(Duration.zero);
    });
    await pumpPage(tester);
    expect(find.text('UID:88'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    final badge = find
        .ancestor(of: find.text('--'), matching: find.byType(Container))
        .first;
    final width = tester.getSize(badge).width;
    await tester.runAsync(() async {
      gate.complete();
      await preload;
    });
    await tester.pumpAndSettle();
    expect(find.text('Medium Safety'), findsOneWidget);
    final loaded = find
        .ancestor(
            of: find.text('Medium Safety'), matching: find.byType(Container))
        .first;
    expect(tester.getSize(loaded).width, width);
    expect(tester.getSize(find.text('Medium Safety')).height, lessThan(24));
    expect(
        security.requestedPaths
            .where((path) => path == PersonalCenterSecurityFixture.userPath),
        hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  // 以真实点击验证 H5 地址和语言路径，目标页用占位页面隔离 WebView 插件。
  for (final language in ['en', 'zh_CN', 'zh_TW', 'ja']) {
    testWidgets('MSX 入口携带当前语言 $language', (tester) async {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: language);
      final router = await pumpPage(tester);
      await tester.ensureVisible(entry(MSXUserCenterRowType.msx_privileges));
      await tester.tap(entry(MSXUserCenterRowType.msx_privileges));
      await tester.pumpAndSettle();
      expect(router.location, MSXRouterManifest.webViewPage);
      expect(webRequest!.url,
          MSXAppInfoManager().getBaseH5('msx-privileges-page'));
      expect(Uri.parse(webRequest!.url).pathSegments, [
        MSXAppInfoManager().getWebLang(),
        'msx-privileges-page',
      ]);
    });
  }

  for (final type in [
    MSXUserCenterRowType.pre_ipo,
    MSXUserCenterRowType.help_center
  ]) {
    testWidgets('${type.name} 打开清单 H5 且隐藏网页导航', (tester) async {
      if (type == MSXUserCenterRowType.pre_ipo) {
        MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
      }
      final router = await pumpPage(tester);
      if (type == MSXUserCenterRowType.pre_ipo) {
        security.expectLoaded();
      } else {
        expect(security.requestedPaths, isEmpty);
      }
      await tester.ensureVisible(entry(type));
      await tester.tap(entry(type));
      await tester.pumpAndSettle();
      expect(router.location, MSXRouterManifest.webViewPage);
      final uri = Uri.parse(webRequest!.url);
      expect(uri.pathSegments.last,
          type == MSXUserCenterRowType.pre_ipo ? 'preipo' : 'help-center');
      expect(uri.queryParameters['hidNav'], 'true');
    });
  }

  testWidgets('三组入口按清单排序且游客可发现公开入口', (tester) async {
    await pumpPage(tester);
    final expected = [
      MSXUserCenterRowType.coin_deposit,
      MSXUserCenterRowType.coin_withdraw,
      MSXUserCenterRowType.news_point,
      MSXUserCenterRowType.xcardApplication,
      MSXUserCenterRowType.rwa_spot,
      MSXUserCenterRowType.rwa_futures,
      MSXUserCenterRowType.spot_trade,
      MSXUserCenterRowType.future_trade,
      MSXUserCenterRowType.celebrity_holdings,
      MSXUserCenterRowType.pre_ipo,
      MSXUserCenterRowType.help_center,
      MSXUserCenterRowType.msx_privileges,
      MSXUserCenterRowType.jc_partner,
      MSXUserCenterRowType.xcard_agentCenter,
      MSXUserCenterRowType.safe_center,
      MSXUserCenterRowType.share_app,
      MSXUserCenterRowType.ai_quant,
      MSXUserCenterRowType.company_action,
    ];
    final actual = tester
        .widgetList<InkWell>(find.byType(InkWell))
        .where((w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('personal_center_'))
        .map((w) => (w.key! as ValueKey<String>).value)
        .toList();
    expect(actual,
        expected.map((type) => 'personal_center_${type.name}').toList());
    expect(entry(MSXUserCenterRowType.xcard_agentCenter), findsOneWidget);
    expect(find.text('Common Features'), findsOneWidget);
    expect(find.text('Trading Features'), findsOneWidget);
    expect(find.text('More Services'), findsOneWidget);
    expect(tester.getTopLeft(entry(expected[0])).dy,
        tester.getTopLeft(entry(expected[1])).dy);
    expect(tester.takeException(), isNull);
  });

  for (final type in [
    MSXUserCenterRowType.rwa_spot,
    MSXUserCenterRowType.spot_trade,
    MSXUserCenterRowType.rwa_futures,
    MSXUserCenterRowType.future_trade,
    MSXUserCenterRowType.celebrity_holdings
  ]) {
    testWidgets('游客点击 ${type.name} 使用清单交易参数', (tester) async {
      final router = await pumpPage(tester);
      await tester.ensureVisible(entry(type));
      await tester.tap(entry(type));
      await tester.pumpAndSettle();
      expect(router.location, '/');
      final event = eventBus.replaySubject.values.last;
      if (type == MSXUserCenterRowType.rwa_spot ||
          type == MSXUserCenterRowType.spot_trade) {
        expect(event, isA<MSXTradeTabSelectEvent>());
        final trade = event as MSXTradeTabSelectEvent;
        expect(trade.symbol,
            type == MSXUserCenterRowType.rwa_spot ? 'aapl_usdt' : 'btc_usdt');
        expect(
            trade.spotProduct,
            type == MSXUserCenterRowType.rwa_spot
                ? MSXSpotProduct.rwa
                : MSXSpotProduct.spot);
      } else if (type == MSXUserCenterRowType.celebrity_holdings) {
        // 名人持仓进入行情页美股总览，而不是加密货币自选。
        final market = event as MSXMarketTabSelectEvent;
        expect(market.firstTab, 'usStock');
        expect(market.secondTab, isNull);
        final target = resolveMSXQuotaOpenTarget(
            firstTab: market.firstTab, secondTab: market.secondTab);
        expect(target?.market, MSXQuotaRootMarket.usStock);
        expect(target?.usSection, 0);
        expect(target?.hotRank, isNull);
      } else {
        final futures = event as MSXFuturesTabSelectEvent;
        expect(
            futures.symbol,
            type == MSXUserCenterRowType.rwa_futures
                ? 'aapl_usdt'
                : 'eth_usdt');
        expect(
            futures.type,
            type == MSXUserCenterRowType.rwa_futures
                ? 'rwa-futures'
                : kFuturesU);
      }
    });
  }

  for (final type in [
    MSXUserCenterRowType.coin_deposit,
    MSXUserCenterRowType.coin_withdraw,
    MSXUserCenterRowType.safe_center,
    MSXUserCenterRowType.jc_partner,
    MSXUserCenterRowType.pre_ipo,
    MSXUserCenterRowType.share_app,
    MSXUserCenterRowType.xcard_agentCenter,
    MSXUserCenterRowType.ai_quant,
    MSXUserCenterRowType.company_action
  ]) {
    testWidgets('游客点击 ${type.name} 进入统一登录', (tester) async {
      final router = await pumpPage(tester);
      await tester.ensureVisible(entry(type));
      await tester.tap(entry(type));
      await tester.pumpAndSettle();
      expect(router.location, MSXLoginRouters.loginPage);
    });
  }

  testWidgets('公司行动入口常驻：登录后进入公司行动页，资料刷新后仍可进入，退出或空 Token 时回到登录',
      (tester) async {
    // 公司行动页进入后会请求列表接口，这里用不访问网络的假仓库，
    // 个人中心夹具只放行用户信息和安全配置两个请求，不能让页面请求落到真实接口。
    isolateCompanyLogoDirectory(addTearDown);
    MSXCorporateActionRouters.repositoryOverride =
        MSXCorporateActionFakeRepository();
    addTearDown(() => MSXCorporateActionRouters.repositoryOverride = null);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    final router = await pumpPage(tester);
    expect(entry(MSXUserCenterRowType.company_action), findsOneWidget);
    for (final refreshed in [false, true]) {
      if (refreshed) {
        eventBus.fire(MSXUserInfoUpdateEvent());
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(entry(MSXUserCenterRowType.company_action));
      await tester.tap(entry(MSXUserCenterRowType.company_action));
      await tester.pumpAndSettle();
      // 已登录进入公司行动页（列表数据由假仓库提供，不走真实接口）
      expect(router.location, MSXCorporateActionRouters.corporateActionPath);
      expect(find.byType(MSXCorporateActionPage), findsOneWidget);
      expect(find.text('Corporate Actions'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
    // 同一页面上验证退出和失效会话：入口仍在，点击回到登录页
    for (final user in [null, MSXUserInfoModel(token: '')]) {
      MSXUserInfoCase().setUserInfoCase = user;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await tester.pumpAndSettle();
      expect(entry(MSXUserCenterRowType.company_action), findsOneWidget);
      await tester.ensureVisible(entry(MSXUserCenterRowType.company_action));
      await tester.tap(entry(MSXUserCenterRowType.company_action));
      await tester.pumpAndSettle();
      expect(router.location, MSXLoginRouters.loginPage);
      expect(find.byType(MSXCorporateActionPage), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      MSXLoginRouters.hasInLoginPage = false;
    }
  });

  testWidgets('Pre IPO 登录后及资料刷新后可进入，退出或空 Token 时重新登录', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    final router = await pumpPage(tester);
    for (final refreshed in [false, true]) {
      if (refreshed) {
        eventBus.fire(MSXUserInfoUpdateEvent());
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(entry(MSXUserCenterRowType.pre_ipo));
      await tester.tap(entry(MSXUserCenterRowType.pre_ipo));
      await tester.pumpAndSettle();
      expect(router.location, MSXRouterManifest.webViewPage);
      // IPO 仅使用原有入口 URL，用户资料刷新由 H5 自行处理。
      expect(
          webRequest!.url, MSXAppInfoManager().getBaseH5('preipo?hidNav=true'));
      expect(
          Uri.parse(webRequest!.url)
              .queryParameters
              .containsKey('appUserInfoRefresh'),
          isFalse);
      router.pop();
      await tester.pumpAndSettle();
    }
    // 在同一页面上验证退出和失效会话，不以重建另一组件替代真实点击时序。
    for (final user in [null, MSXUserInfoModel(token: '')]) {
      MSXUserInfoCase().setUserInfoCase = user;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await tester.pumpAndSettle();
      await tester.ensureVisible(entry(MSXUserCenterRowType.pre_ipo));
      await tester.tap(entry(MSXUserCenterRowType.pre_ipo));
      await tester.pumpAndSettle();
      expect(router.location, MSXLoginRouters.loginPage);
      router.pop();
      await tester.pumpAndSettle();
      MSXLoginRouters.hasInLoginPage = false;
    }
  });

  testWidgets('游客已注册角标服务时建立有效监听且切换不报错', (tester) async {
    final service =
        Get.put<MSXFutureCouponBadgeService>(MSXFutureCouponBadgeService());
    addTearDown(() => Get.delete<MSXFutureCouponBadgeService>(force: true));
    await pumpPage(tester);
    expect(tester.takeException(), isNull);
    service.shouldShowTipRx.value = true;
    await tester.pumpAndSettle();
    expect(entry(MSXUserCenterRowType.future_trade), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // 与交易页和资产页的渠道规则保持一致：只有币币合约受 hideFutures 控制。
  for (final missingConfig in [false, true]) {
    testWidgets('币币合约隐藏或配置缺失时 RWA 合约仍可进入，missingConfig=$missingConfig',
        (tester) async {
      Global.channelConfigModel = missingConfig
          ? null
          : MSXChannelConfigModel(appConfig: MSXAppConfig(hideFutures: true));
      final router = await pumpPage(tester);
      expect(entry(MSXUserCenterRowType.rwa_futures), findsOneWidget);
      expect(entry(MSXUserCenterRowType.future_trade), findsNothing);
      expect(entry(MSXUserCenterRowType.rwa_spot), findsOneWidget);
      await tester.ensureVisible(entry(MSXUserCenterRowType.rwa_futures));
      await tester.tap(entry(MSXUserCenterRowType.rwa_futures));
      await tester.pumpAndSettle();
      expect(router.location, '/');
      final event =
          eventBus.replaySubject.values.last as MSXFuturesTabSelectEvent;
      expect(event.type, 'rwa-futures');
      expect(event.symbol, 'aapl_usdt');
    });
  }

  testWidgets('登录、资料刷新和退出后重算后台资格，释放后不再接收事件', (tester) async {
    await pumpPage(tester);
    expect(entry(MSXUserCenterRowType.xcard_agentCenter), findsOneWidget);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture', xcardAgentStatus: 1);
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(entry(MSXUserCenterRowType.xcard_agentCenter), findsOneWidget);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture', xcardAgentStatus: 0);
    eventBus.fire(MSXUserInfoUpdateEvent());
    await tester.pumpAndSettle();
    expect(entry(MSXUserCenterRowType.xcard_agentCenter), findsNothing);
    MSXUserInfoCase().setUserInfoCase = null;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(entry(MSXUserCenterRowType.xcardApplication), findsOneWidget);
    expect(entry(MSXUserCenterRowType.xcard_agentCenter), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    eventBus.fire(MSXUserInfoUpdateEvent());
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final locale in Lt.supportedLocales) {
    testWidgets('窄屏 ${locale.toLanguageTag()} 入口多语言与图标布局', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpPage(tester, locale: locale, dark: true);
      final context = tester.element(entry(MSXUserCenterRowType.rwa_spot));
      for (final type in MSXUserCenterRowType.values.where((t) =>
          t != MSXUserCenterRowType.onChain_trade &&
          t != MSXUserCenterRowType.coupon_center)) {
        expect(type.getTitle(context).trim(), isNotEmpty);
      }
      final icons = tester.widgetList<SvgPicture>(find.descendant(
          of: entry(MSXUserCenterRowType.rwa_spot),
          matching: find.byType(SvgPicture)));
      expect(icons.single.width, 26);
      expect(icons.single.height, 26);
      expect(icons.single.colorFilter, isNotNull);
      // IPO 使用提供的透明 PNG，保留原色并与其他入口保持相同逻辑尺寸。
      final ipoIcon = tester.widget<Image>(find.descendant(
        of: entry(MSXUserCenterRowType.pre_ipo),
        matching: find.byType(Image),
      ));
      expect((ipoIcon.image as AssetImage).assetName,
          'assets/images/personal_center/entry_pre_ipo.png');
      expect(ipoIcon.width, 26);
      expect(ipoIcon.height, 26);
      expect(ipoIcon.color, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
