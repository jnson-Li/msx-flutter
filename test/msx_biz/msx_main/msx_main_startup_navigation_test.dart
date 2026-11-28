import 'dart:ffi' show Pointer, Void;

import 'package:dio/dio.dart' as dio;
// 测试沿用 MMKV 的 FFI 替身，避免增加应用依赖。
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart' show Utf8;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_biz/msx_main/msx_main_page.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_future_coupon_badge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var loadedNotifications = 0;
  var announcementRequests = 0;
  const loadedChannel = BasicMessageChannel<Object?>(
    'dev.flutter.pigeon.msx.HostAppInfoApi.flutterLoaded',
    HostAppInfoApi.pigeonChannelCodec,
  );

  final originalMmkv = MMKVPluginPlatform.instance;
  setUpAll(() async {
    MMKVPluginPlatform.instance = _EmptyMmkv();
    await MSXMMKVUtil.initialize(rootDir: 'main-startup-navigation-fixture');
  });
  tearDownAll(() => MMKVPluginPlatform.instance = originalMmkv);

  setUp(() async {
    await Lokalise.initMock();
    final previousConfig = Global.channelConfigModel;
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    final previousEvents = eventBus;
    final testEvents = MSXEventBus();
    eventBus = testEvents;
    addTearDown(() {
      eventBus = previousEvents;
      testEvents.destroy();
      Global.channelConfigModel = previousConfig;
      MSXUserInfoCase().setUserInfoCase = previousUser;
      Get.reset();
    });
    Get.put<MSXFutureCouponBadgeService>(_BadgeService());
    loadedNotifications = 0;
    announcementRequests = 0;
    final interceptors = MSXRequest().dioForTesting.interceptors;
    final announcements = dio.InterceptorsWrapper(onRequest: (options, handler) {
      if (options.uri.path != '/ex/message/public/letter-notice/list') {
        handler.next(options);
        return;
      }
      expect(options.queryParameters['pushPage'], 2);
      announcementRequests++;
      handler.resolve(dio.Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {'rc': 0, 'result': <Object>[]},
      ));
    });
    interceptors.insert(0, announcements);
    addTearDown(() => interceptors.remove(announcements));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockDecodedMessageHandler<Object?>(loadedChannel, (_) async {
      loadedNotifications++;
      return <Object?>[null];
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      (_) async => null,
    );
    addTearDown(() {
      messenger.setMockDecodedMessageHandler<Object?>(loadedChannel, null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('sensors_analytics_flutter_plugin'), null);
    });
  });

  for (final hideFutures in [false, true]) {
    for (final loggedIn in [false, true]) {
      testWidgets('启动不切到交易页 hideFutures=$hideFutures login=$loggedIn',
          (tester) async {
        _configure(hideFutures: hideFutures, loggedIn: loggedIn);
        final key = GlobalKey<_NavigationState>();
        await _mount(tester, key);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump(const Duration(seconds: 1));
        expect(key.currentState!.controller.page, 0);
        expect(key.currentState!.builtPages, {0});
        expect(kGlobalRef.read(appNavIndexProvider), 0);
        expect(loadedNotifications, 1);
        expect(announcementRequests, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('真实点击交易后才构建交易页并保持导航状态一致', (tester) async {
    _configure(hideFutures: false, loggedIn: false);
    final key = GlobalKey<_NavigationState>();
    await _mount(tester, key);
    expect(key.currentState!.builtPages, {0});
    key.currentState!.navigation.onTap(2);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(key.currentState!.builtPages, {0, 2});
    expect(key.currentState!.controller.page, 2);
    expect(key.currentState!.navigation.currentIndex, 2);
    expect(kGlobalRef.read(appNavIndexProvider), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首帧后选中市场不会被启动延迟任务切回首页', (tester) async {
    _configure(hideFutures: false, loggedIn: false);
    final key = GlobalKey<_NavigationState>();
    await _mount(tester, key);
    await tester.pump(const Duration(milliseconds: 16));
    key.currentState!.navigation.onTap(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(key.currentState!.controller.page, 1);
    expect(key.currentState!.navigation.currentIndex, 1);
    expect(kGlobalRef.read(appNavIndexProvider), 1);
    expect(key.currentState!.builtPages, {0, 1});
    expect(loadedNotifications, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('行情、交易和现货事件驱动实际主 Tab，重复行情事件不再次切换',
      (tester) async {
    _configure(hideFutures: false, loggedIn: false);
    final key = GlobalKey<_NavigationState>();
    await _mount(tester, key);
    final switches = <int?>[];
    final subscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      switches.add(event.index);
    });
    addTearDown(subscription.cancel);

    Future<void> selectWith(Object event, int index) async {
      eventBus.fire(event, sticky: true);
      await tester.pump();
      await tester.pump();
      expect(key.currentState!.controller.page, index);
      expect(key.currentState!.navigation.currentIndex, index);
      expect(kGlobalRef.read(appNavIndexProvider), index);
    }

    await selectWith(MSXMarketTabSelectEvent(), 1);
    await selectWith(MSXMarketTabSelectEvent(), 1);
    await selectWith(MSXTradeTabSelectEvent(null, null, null), 2);
    await selectWith(MSXMarketTabSelectEvent(), 1);
    await selectWith(MSXSpotTabSelectEvent(), 2);
    expect(switches, [1, 2, 1, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('合约事件保留渠道限制、RWA 入口和币本位子 Tab 转发',
      (tester) async {
    _configure(hideFutures: true, loggedIn: false);
    final key = GlobalKey<_NavigationState>();
    await _mount(tester, key);

    eventBus.fire(MSXFuturesTabSelectEvent(type: kFuturesU), sticky: true);
    await tester.pump();
    expect(key.currentState!.controller.page, 0);

    eventBus.fire(
      MSXFuturesTabSelectEvent(
        type: MSXKlineMarketType.rwaFutures.futuresMarketKey(),
      ),
      sticky: true,
    );
    await tester.pump();
    expect(key.currentState!.controller.page, kMSXMainTradeTabIndex);

    _configure(hideFutures: false, loggedIn: false);
    eventBus.fire(MSXMarketTabSelectEvent(), sticky: true);
    await tester.pump();
    expect(key.currentState!.controller.page, 1);

    final forwarded = <MSXFuturesPageTabSelectEvent>[];
    final subscription = eventBus
        .onSticky<MSXFuturesPageTabSelectEvent>()
        .listen(forwarded.add);
    addTearDown(subscription.cancel);
    final coinType = MSXKlineMarketType.cType.value;
    eventBus.fire(MSXFuturesTabSelectEvent(type: coinType), sticky: true);
    await tester.pump();
    expect(key.currentState!.controller.page, kMSXMainTradeTabIndex);
    expect(key.currentState!.navigation.currentIndex, kMSXMainTradeTabIndex);
    expect(forwarded.single.type, coinType);
    expect(tester.takeException(), isNull);
  });
}

void _configure({required bool hideFutures, required bool loggedIn}) {
  Global.channelConfigModel = MSXChannelConfigModel(
    appConfig: MSXAppConfig(hideFutures: hideFutures),
  );
  MSXUserInfoCase().setUserInfoCase =
      loggedIn ? MSXUserInfoModel(token: 'fixture-session') : null;
}

Future<void> _mount(
    WidgetTester tester, GlobalKey<_NavigationState> key) async {
  final observer = LifecycleObserver();
  addTearDown(observer.dispose);
  await tester.pumpWidget(ProviderScope(
    child: Consumer(builder: (context, ref, _) {
      kGlobalRef = ref;
      return MaterialApp(
        navigatorObservers: [observer],
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: _NavigationPage(key: key),
      );
    }),
  ));
  // 本地化 delegate 首次加载后才创建 home；补一帧，不推进预热定时器时间。
  await tester.pump();
  // Dio 的拦截器通过零时长 Timer 分派，处理本地响应且不推进启动计时。
  await tester.pump(Duration.zero);
}

class _BadgeService extends MSXFutureCouponBadgeService {
  @override
  Future<MSXFutureCouponBadgeModel?> fetchBadgeData() async => null;
}

class _EmptyMmkv extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 0;
}

class _NavigationPage extends MSXMainPage {
  const _NavigationPage({super.key});

  @override
  State<MSXMainPage> createState() => _NavigationState();
}

// 保留真实主页面 initState、导航回调与 PageController，只用轻量探针替代
// 业务子页，并隔离网络监听/原生副作用，验证启动是否实际挂载过交易页。
class _NavigationState extends MSXHomeViewState {
  late PageController controller;
  late MSXHomeNavBarWidget navigation;
  final builtPages = <int>{};

  @override
  void eventListener() {
    listenToTradeTabEvents();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  @override
  Widget build(BuildContext context) {
    final stack = (super.build(context) as dynamic).child as Stack;
    final scaffold = stack.children.first as Scaffold;
    final wrapper = scaffold.body! as PageViewLifecycleWrapper;
    final column = wrapper.child as Column;
    final expanded = column.children.first as Expanded;
    final pageView = expanded.child as PageView;
    controller = pageView.controller!;
    final bottomBar = scaffold.bottomNavigationBar! as Column;
    navigation = bottomBar.children.single as MSXHomeNavBarWidget;
    return PageView(
      controller: controller,
      physics: pageView.physics,
      children: List.generate(
          5,
          (index) => Builder(builder: (_) {
                builtPages.add(index);
                return Center(child: Text('page $index'));
              })),
    );
  }
}
