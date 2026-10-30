import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_biz/msx_main/msx_main_page.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var loadedNotifications = 0;
  const loadedChannel = BasicMessageChannel<Object?>(
    'dev.flutter.pigeon.msx.HostAppInfoApi.flutterLoaded',
    HostAppInfoApi.pigeonChannelCodec,
  );

  setUp(() async {
    await Lokalise.initMock();
    final previousConfig = Global.channelConfigModel;
    final previousUser = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() {
      Global.channelConfigModel = previousConfig;
      MSXUserInfoCase().setUserInfoCase = previousUser;
      Get.reset();
    });
    Get.put<MSXFutureCouponBadgeService>(_BadgeService());
    loadedNotifications = 0;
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
}

class _BadgeService extends MSXFutureCouponBadgeService {
  @override
  Future<MSXFutureCouponBadgeModel?> fetchBadgeData() async => null;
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
  void eventListener() {}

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
