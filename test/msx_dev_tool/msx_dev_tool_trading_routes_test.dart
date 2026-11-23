import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_router_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_router/msx_generated_route_test_page.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

const _debugPath = '/debug-tool';
const _assets = '资产';
const _login = Key('test-login');

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previousBus = eventBus;
    final previousKey = Global.navigatorKey;
    final previousConfig = Global.channelConfigModel;
    final user = MSXUserInfoCase();
    final previousUser = user.getUserInfoCase;
    final previousLoginFlag = MSXLoginRouters.hasInLoginPage;
    final mana = ManaPluginManager.instance;
    final previousVisibility = mana.manaPluginManagerWindowMainVisibility;

    eventBus = MSXEventBus();
    Global.navigatorKey = GlobalKey<NavigatorState>();
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: false),
    );
    mana.setManaPluginManagerMainVisibility(true);
    user.setUserInfoCase = null;
    MSXLoginRouters.hasInLoginPage = false;
    addTearDown(() {
      eventBus.destroy();
      eventBus = previousBus;
      Global.navigatorKey = previousKey;
      Global.channelConfigModel = previousConfig;
      user.setUserInfoCase = previousUser;
      MSXLoginRouters.hasInLoginPage = previousLoginFlag;
      mana.setManaPluginManagerMainVisibility(previousVisibility);
    });
  });

  Future<GoRouter> mount(WidgetTester tester,
      {bool useManaOverlay = false}) async {
    // 保留实际调试菜单与 GoRouter 跳转。登录和主页面用占位组件隔离网络与原生插件。
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: useManaOverlay ? '/' : _debugPath,
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Scaffold()),
        GoRoute(
          path: _debugPath,
          builder: (_, __) => const Scaffold(
            body: Stack(children: [MSXJCDevTestPage()]),
          ),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (_, __) => const _LoginPlaceholder(),
        ),
      ],
    );
    addTearDown(router.dispose);
    final app = MaterialApp.router(
      routerConfig: router,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
    );
    await tester.pumpWidget(useManaOverlay ? ManaWidget(child: app) : app);
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('真实 Mana 浮窗借用宿主文案并能打开路由测试页', (tester) async {
    const plugin = MSXJCDevTestPage();
    final mana = ManaPluginManager.instance;
    mana.register(plugin);
    addTearDown(() {
      mana.deactivateManaPluggable(plugin);
      mana.pluginsMap.remove(plugin.name);
    });
    await mount(tester, useManaOverlay: true);
    mana.activateManaPluggable(plugin);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final overlayContext = tester.element(find.byType(MSXJCDevTestPage));
    expect(Localizations.of<Lt>(overlayContext, Lt), isNull);
    expect(find.text('现货'), findsOneWidget);

    final entry = find.text('🚀 路由测试页面');
    await tester.ensureVisible(entry);
    await tester.tap(entry.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(MSXGeneratedRouteTestPage), findsOneWidget);
    expect(find.text('默认打开'), findsOneWidget);
    expect(tester.takeException(), isNull);

    mana.deactivateManaPluggable(plugin);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  Future<void> tapEntry(WidgetTester tester, [String title = _assets]) async {
    final mana = ManaPluginManager.instance;
    mana.setManaPluginManagerMainVisibility(true);
    await tester.pumpAndSettle();
    final tile = find.text(title);
    await tester.scrollUntilVisible(tile, 200,
        scrollable: find.byType(Scrollable));
    await tester.pumpAndSettle();
    await tester.tap(tile.hitTestable());
    await tester.pumpAndSettle();
    expect(mana.manaPluginManagerWindowMainVisibility, isFalse);
  }

  testWidgets('已登录点击资产进入资产总览', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    final events = <MSXFinanceTabSelectEvent>[];
    final subscription =
        eventBus.onSticky<MSXFinanceTabSelectEvent>().listen(events.add);
    addTearDown(subscription.cancel);
    final router = await mount(tester);

    await tapEntry(tester);

    expect(router.location, '/');
    expect(find.byType(MSXJCDevTestPage), findsNothing);
    expect(find.byKey(_login), findsNothing);
    expect(events.single.type, 'overview');
    expect(MSXWalletTabHelper.fromFinanceEventType(events.single.type),
        MSXWalletMainTab.overview);
  });

  testWidgets('未登录先打开登录页，重新进入时使用当前登录态', (tester) async {
    final events = <MSXFinanceTabSelectEvent>[];
    final subscription =
        eventBus.onSticky<MSXFinanceTabSelectEvent>().listen(events.add);
    addTearDown(subscription.cancel);
    final router = await mount(tester);

    await tapEntry(tester);
    expect(find.byKey(_login), findsOneWidget);
    expect(events, isEmpty);

    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    router.pop();
    await tapEntry(tester);
    expect(router.location, '/');
    expect(MSXWalletTabHelper.fromFinanceEventType(events.single.type),
        MSXWalletMainTab.overview);

    MSXUserInfoCase().setUserInfoCase = null;
    router.go(_debugPath);
    await tapEntry(tester);
    expect(find.byKey(_login), findsOneWidget);
    expect(events, hasLength(1));
  });

  testWidgets('四个交易按钮使用真实的币币及 RWA 路由', (tester) async {
    final tradeEvents = <MSXTradeTabSelectEvent>[];
    final futuresEvents = <MSXFuturesTabSelectEvent>[];
    final tradeSubscription =
        eventBus.onSticky<MSXTradeTabSelectEvent>().listen(tradeEvents.add);
    final futuresSubscription =
        eventBus.onSticky<MSXFuturesTabSelectEvent>().listen(futuresEvents.add);
    addTearDown(tradeSubscription.cancel);
    addTearDown(futuresSubscription.cancel);
    final router = await mount(tester);

    await tapEntry(tester, '现货');
    expect(router.location, '/');
    expect(tradeEvents.single.type, MSXKlineMarketType.spot);
    expect(tradeEvents.single.spotProduct, MSXSpotProduct.spot);

    router.go(_debugPath);
    await tapEntry(tester, '合约');
    expect(router.location, '/');
    expect(futuresEvents.single.type, kFuturesU);

    router.go(_debugPath);
    await tapEntry(tester, 'RWA现货');
    expect(router.location, '/');
    expect(tradeEvents.last.type, MSXKlineMarketType.spot);
    expect(tradeEvents.last.spotProduct, MSXSpotProduct.rwa);

    router.go(_debugPath);
    await tapEntry(tester, 'RWA合约');
    expect(router.location, '/');
    expect(tradeEvents.last.type, MSXKlineMarketType.rwaFutures);
    expect(
        msxFuturesTabEventMatches(
            MSXKlineMarketType.rwaFutures, futuresEvents.last.type),
        isTrue);
  });

  testWidgets('行情允许未登录直接打开，并切换到现货行情', (tester) async {
    final events = <MSXMarketTabSelectEvent>[];
    final subscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen(events.add);
    addTearDown(subscription.cancel);
    final router = await mount(tester);

    expect(find.text('行情'), findsOneWidget);
    await tapEntry(tester, '行情');
    expect(router.location, '/');
    expect(find.byKey(_login), findsNothing);
    expect(events.single.firstTab, 'spot');
  });

  for (final hideFutures in [false, true]) {
    testWidgets('行情与资产保持第三排，隐藏合约=$hideFutures', (tester) async {
      Global.channelConfigModel = MSXChannelConfigModel(
        appConfig: MSXAppConfig(hideFutures: hideFutures),
      );
      await mount(tester);
      Finder button(String label) => find.widgetWithText(OutlinedButton, label);
      final assets = button(_assets);
      await tester.scrollUntilVisible(assets, 200,
          scrollable: find.byType(Scrollable));
      final spot = tester.getRect(button('现货'));
      final rwaSpot = tester.getRect(button('RWA现货'));
      final rwaFutures = tester.getRect(button('RWA合约'));
      final market = tester.getRect(button('行情'));
      final asset = tester.getRect(assets);
      expect(button('合约'), hideFutures ? findsNothing : findsOneWidget);
      if (!hideFutures) {
        expect(tester.getRect(button('合约')).top, spot.top);
      }
      expect(rwaSpot.top, greaterThan(spot.bottom));
      expect(rwaFutures.top, rwaSpot.top);
      expect(market.top, greaterThan(rwaFutures.bottom));
      expect(asset.top, market.top);
      expect(market.width, closeTo(asset.width, 0.01));
      expect(market.left, rwaSpot.left);
      expect(asset.right, rwaFutures.right);
    });
  }
}

/// 保留正式登录页的防重登记和销毁时序，登录表单及网络请求由占位页隔离。
class _LoginPlaceholder extends StatefulWidget {
  const _LoginPlaceholder();

  @override
  State<_LoginPlaceholder> createState() => _LoginPlaceholderState();
}

class _LoginPlaceholderState extends State<_LoginPlaceholder> {
  @override
  void initState() {
    super.initState();
    MSXLoginRouters.onLoginPageCreated(this);
  }

  @override
  void dispose() {
    MSXLoginRouters.onLoginPageDisposed(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(key: _login);
}
