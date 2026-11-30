import 'dart:ffi' show Pointer, Void;

import 'package:dio/dio.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_page_lifecycle_host.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  Future<void> verifyReturn(
      WidgetTester tester, MSXKlineMarketType market) async {
    await Lokalise.initMock();
    final previousStorage = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _TradingPreferencesStorage();
    addTearDown(() => MMKVPluginPlatform.instance = previousStorage);
    await MSXMMKVUtil.initialize(rootDir: 'futures-coupon-return-test');

    final messenger = tester.binding.defaultBinaryMessenger;
    const analytics = MethodChannel('sensors_analytics_flutter_plugin');
    messenger.setMockMethodCallHandler(analytics, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(analytics, null));

    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    session.setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
    addTearDown(() => session.setUserInfoCase = previousUser);
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'coupon-return.test';
    final couponQueries = <Map<String, String>>[];
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      final isCouponQuery = options.uri.path == '/ex/act/welfare/user-coupon';
      if (isCouponQuery) couponQueries.add(options.uri.queryParameters);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'rc': 0,
          'result': isCouponQuery ? {'items': []} : null
        },
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
    });

    final observer = LifecycleObserver();
    final navigatorKey = GlobalKey<NavigatorState>();
    final tradingKey = GlobalKey<_TradingPageState>();
    final controller = MSXSymbolChangeController();
    // RWA 在外层交易分页使用非零索引，内层独立合约页仍使用索引 0。
    final tradingPageIndex = market == MSXKlineMarketType.rwaFutures ? 1 : 0;
    final marketPageIndex = 1 - tradingPageIndex;
    final pages = PageController(initialPage: tradingPageIndex);
    addTearDown(observer.dispose);
    addTearDown(controller.dispose);
    addTearDown(pages.dispose);
    var visiblePage = tradingPageIndex;
    final router = GoRouter(
      navigatorKey: navigatorKey,
      observers: [observer],
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => StatefulBuilder(builder: (context, setState) {
            return Scaffold(
              body: PageViewLifecycleWrapper(
                child: PageView(
                  controller: pages,
                  onPageChanged: (index) => setState(() => visiblePage = index),
                  children: [
                    for (var index = 0; index < 2; index++)
                      if (index == tradingPageIndex)
                        ChildPageLifecycleWrapper(
                          index: index,
                          wantKeepAlive: true,
                          child: MSXFuturesPageLifecycleHost(
                            embedded: true,
                            child: ChildPageLifecycleWrapper(
                              index: 0,
                              child: _TradingPage(
                                key: tradingKey,
                                coinType: market,
                                symbolChangeController: controller,
                              ),
                            ),
                          ),
                        )
                      else
                        ChildPageLifecycleWrapper(
                          index: index,
                          child: const Text('行情内容'),
                        ),
                  ],
                ),
              ),
              bottomNavigationBar: BottomNavigationBar(
                currentIndex: visiblePage == tradingPageIndex ? 0 : 1,
                onTap: (index) => pages.jumpToPage(
                    index == 0 ? tradingPageIndex : marketPageIndex),
                items: const [
                  BottomNavigationBarItem(
                      icon: Icon(Icons.swap_horiz), label: '交易'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.show_chart), label: '行情'),
                ],
              ),
            );
          }),
        ),
        GoRoute(
          path: MSXCouponCenterRouters.couponCenterPath,
          builder: (_, __) => Scaffold(
            body: MSXCouponCenterMyCouponPage(
              status: MSXCouponCenterCouponStatus.using,
              repository: _UsingCouponRepository(
                MSXCouponContractScope.forMarket(market),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: Consumer(
      builder: (_, ref, __) {
        kGlobalRef = ref;
        return MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        );
      },
    )));
    await tester.pumpAndSettle();

    final tradingPage = tradingKey.currentState!;
    final navigator = navigatorKey.currentState;
    final tabs = find.byType(TabBar);
    final l10n = Lt.of(tester.element(tabs));
    final couponTab = find.widgetWithText(Tab, l10n.futures_my_coupons);
    final positionTab = find.byWidgetPredicate((widget) {
      if (widget is! Tab) return false;
      final tabFinder = find.byWidget(widget);
      return find
              .descendant(
                  of: tabFinder,
                  matching: find.text(l10n.futures_position_name))
              .evaluate()
              .isNotEmpty &&
          find
              .descendant(of: tabFinder, matching: find.text('(0)'))
              .evaluate()
              .isNotEmpty;
    });
    final myCoupons = find.descendant(
      of: find.byType(MSX_FuturesCouponsHeader),
      matching: find.text(l10n.futures_my_coupons),
    );
    final useCoupon = find.text(l10n.coupon_center_to_use);
    expect(find.text(MSXUnitType.amount.name), findsOneWidget);
    expect(couponQueries, hasLength(1));
    await tester.tap(couponTab);
    await tester.pumpAndSettle();
    expect(couponQueries, hasLength(2));
    final couponList = tester.state(find.byType(MSXFuturesCouponsTabSliver));
    await tester.tap(myCoupons);
    await tester.pumpAndSettle();
    tradingPage.resumeOnReturn = true;
    await tester.tap(useCoupon);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(navigatorKey.currentState, same(navigator));
    expect(tradingKey.currentState, same(tradingPage));
    expect(find.text(MSXUnitType.cont.name), findsOneWidget);
    expect(tester.state(find.byType(MSXFuturesCouponsTabSliver)),
        same(couponList));
    expect(couponQueries, hasLength(3));

    showDialog<void>(
      context: tradingPage.context,
      builder: (_) => const AlertDialog(content: Text('交易提示')),
    );
    await tester.pumpAndSettle();
    navigator!.pop();
    await tester.pumpAndSettle();
    expect(couponQueries, hasLength(3));

    await tester.tap(find.text('行情'));
    await tester.pumpAndSettle();
    expect(find.text('行情内容'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('交易'));
    await tester.pumpAndSettle();
    expect(tradingKey.currentState, same(tradingPage));
    expect(tester.state(find.byType(MSXFuturesCouponsTabSliver)),
        same(couponList));
    expect(couponQueries, hasLength(4));

    await tester.tap(positionTab);
    await tester.pumpAndSettle();
    await tester.tap(find.text('行情'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('交易'));
    await tester.pumpAndSettle();
    expect(couponQueries, hasLength(4));

    await tester.tap(couponTab);
    await tester.pumpAndSettle();
    expect(couponQueries, hasLength(5));
    expect(couponQueries, everyElement(isNot(contains('contractScope'))));
    expect(couponQueries,
        everyElement(containsPair('userCouponStatus', 'ACTIVE')));
    await tester.tap(myCoupons);
    await tester.pumpAndSettle();
    expect(useCoupon, findsOneWidget);
    expect(tester.takeException(), isNull);

    // 合约恢复时会延后一段时间拉取持仓，先完成定时回调再销毁页面。
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpWidget(const SizedBox.shrink());
  }

  testWidgets('返回币币合约时恢复本地设置，仅在我的卡券区刷新统一列表',
      (tester) => verifyReturn(tester, MSXKlineMarketType.uType));

  testWidgets('返回 RWA 合约时恢复本地设置，仅在我的卡券区刷新统一列表',
      (tester) => verifyReturn(tester, MSXKlineMarketType.rwaFutures));
}

class _TradingPage extends MSXJCHomeFuturesPageList {
  _TradingPage({
    required super.key,
    required super.coinType,
    required super.symbolChangeController,
  }) : super(openFuturesDrawer: (_) {});

  @override
  _TradingPageState createState() => _TradingPageState();
}

class _TradingPageState extends MSX_JCHomeFuturesPageListState {
  bool resumeOnReturn = false;

  @override
  void initializeTradingPage() {
    // 模拟配置异步返回，保持真实页面的卡券列表可用条件。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final baseCoin =
          widget.coinType == MSXKlineMarketType.rwaFutures ? 'aapl' : 'btc';
      setState(() => applySymbolConfiguration(MSXFuturesSymbolModel.fromMap({
            'symbol': '${baseCoin}_usdt',
            'baseCoin': baseCoin,
            'quoteCoin': 'usdt',
            'contractSize': '0.001',
            'minQty': 1,
          })));
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // 隔离首屏初始化，实际的返回事件由 GoRouter 和 LifecycleObserver 分发。
    if (resumeOnReturn || event == LifecycleEvent.invisible) {
      super.onLifecycleEvent(event);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((state) => state.unitType));
    return Column(children: [
      Text(unit.name),
      Expanded(
          child: CustomScrollView(slivers: buildTradingTabSlivers(context))),
    ]);
  }
}

class _UsingCouponRepository extends MSXCouponCenterRepository {
  _UsingCouponRepository(this.scope);

  final MSXCouponContractScope scope;

  @override
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon({
    MSXCouponCenterCouponStatus? status,
    MSXCouponContractScope? contractScope,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) async =>
      MSXCouponCenterCouponPaging(hasNext: false, items: [
        MSXCouponCenterCouponModel(
          couponDistributeRecordId: 'using',
          contractScope: scope,
          userCouponStatus: MSXCouponCenterCouponStatus.using,
        ),
      ]);
}

class _TradingPreferencesStorage extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, key) {
        final name = key.toDartString();
        return name == MSXKlineMarketType.uType.appLocalKey ||
                name == MSXKlineMarketType.rwaFutures.appLocalKey
            ? 1
            : 0;
      };

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeInt64Func() =>
      (_, __, ___) => MSXUnitType.cont.value;
}
