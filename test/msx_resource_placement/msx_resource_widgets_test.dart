import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_router.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_user_segment_service.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_popup_dialog.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_tab_host.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 1x1 合法透明 PNG 字节流，供无网络 Widget 测试确定性渲染海报与悬浮球图标
final Uint8List _kTransparentPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

ImageProvider _testImageProvider(String _) =>
    MemoryImage(_kTransparentPngBytes);

void main() {
  group('MSXResourcePopupDialog 全图海报模式、图文模式与 300ms 真实曝光验证', () {
    testWidgets('全图海报模式（contentMode=2，对应弹窗样式图）：整图点击触发跳转并立即记曝光',
        (WidgetTester tester) async {
      int impressions = 0;
      final openedUrls = <String>[];

      const posterPopup = MSXPopupResource(
        id: '801',
        name: '入金活动全图海报',
        pages: <MSXResourcePage>[MSXResourcePage.home],
        startTimeMs: null,
        endTimeMs: null,
        sort: 1,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: <MSXResourceUserSubType>[],
        frequencyType: MSXPopupFrequencyType.oncePerUser,
        frequencyMinutes: 0,
        globalFrequency: true,
        contentMode: MSXPopupContentMode.image,
        darkMode: false,
        dayIcons: <String, String>{'cn': 'https://cdn.msx.com/poster_801.png'},
        nightIcons: <String, String>{},
        titles: <String, String>{'cn': '全图模式不应渲染独立标题框'},
        contents: <String, String>{},
        buttonTexts: <String, String>{},
        appUrl: 'msxpro://app.com/deposit',
      );

      final coordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              capturedContext = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      coordinator.presentPopup(
        hostContext: capturedContext,
        popup: posterPopup,
        isDark: false,
        language: 'zh_CN',
        imageProviderBuilder: _testImageProvider,
        onImpressionCommitted: () => impressions++,
        onOpenUrl: openedUrls.add,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 全图海报组件与底部圆形关闭按钮存在，且不渲染图文卡片与独立胶囊按钮
      expect(
        find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('msx_resource_popup_rich_card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('msx_resource_popup_cta_button')),
        findsNothing,
      );
      // 仅展示 50ms 尚未达 300ms 真实曝光阈值
      expect(impressions, 0);

      // 用户在 50ms 时点击海报图：应立即提交曝光、关闭弹窗并触发 msxpro:// 跳转
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap')),
      );
      await tester.pumpAndSettle();

      expect(impressions, 1);
      expect(openedUrls, const <String>['msxpro://app.com/deposit']);
      expect(coordinator.isShowingPopup, isFalse);
    });

    testWidgets('图文模式（contentMode=1）渲染标题正文与主按钮，高优系统弹窗在场时主动避让',
        (WidgetTester tester) async {
      int impressions = 0;
      final openedUrls = <String>[];
      bool systemUpgradeShowing = true;

      const richPopup = MSXPopupResource(
        id: '802',
        name: '图文福利弹窗',
        pages: <MSXResourcePage>[MSXResourcePage.trade],
        startTimeMs: null,
        endTimeMs: null,
        sort: 1,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: <MSXResourceUserSubType>[],
        frequencyType: MSXPopupFrequencyType.everyEnter,
        frequencyMinutes: 0,
        globalFrequency: false,
        contentMode: MSXPopupContentMode.rich,
        darkMode: true,
        dayIcons: <String, String>{'cn': 'https://cdn.msx.com/rich.png'},
        nightIcons: <String, String>{},
        titles: <String, String>{'cn': '合约交易大赛'},
        contents: <String, String>{'cn': '参与瓜分奖池'},
        buttonTexts: <String, String>{'cn': '立即参与'},
        appUrl: 'msxpro://app.com/futures/trade',
      );

      final coordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => systemUpgradeShowing,
      );

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (BuildContext context) {
              capturedContext = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      // 系统升级弹窗展示中：返回 false 避让，不弹出且不记曝光
      final blocked = await coordinator.presentPopup(
        hostContext: capturedContext,
        popup: richPopup,
        isDark: true,
        language: 'zh_CN',
        imageProviderBuilder: _testImageProvider,
        onImpressionCommitted: () => impressions++,
        onOpenUrl: openedUrls.add,
      );
      expect(blocked, isFalse);
      expect(impressions, 0);

      // 系统升级弹窗关闭后：正常弹出图文弹窗
      systemUpgradeShowing = false;
      coordinator.presentPopup(
        hostContext: capturedContext,
        popup: richPopup,
        isDark: true,
        language: 'zh_CN',
        imageProviderBuilder: _testImageProvider,
        onImpressionCommitted: () => impressions++,
        onOpenUrl: openedUrls.add,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // 满 300ms 自动记录真实曝光
      expect(impressions, 1);
      expect(find.text('合约交易大赛'), findsOneWidget);
      expect(find.text('参与瓜分奖池'), findsOneWidget);
      expect(find.text('立即参与'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_cta_button')),
      );
      await tester.pumpAndSettle();

      // 已记录过的曝光不重复累加
      expect(impressions, 1);
      expect(openedUrls, const <String>['msxpro://app.com/futures/trade']);
    });

    testWidgets('未满 300ms 退后台或切走宿主 Tab 时不产生虚假曝光', (WidgetTester tester) async {
      int impressions = 0;
      final hostActive = ValueNotifier<bool>(true);
      addTearDown(hostActive.dispose);

      const popup = MSXPopupResource(
        id: '803',
        name: '曝光防抖测试',
        pages: <MSXResourcePage>[MSXResourcePage.home],
        startTimeMs: null,
        endTimeMs: null,
        sort: 1,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: <MSXResourceUserSubType>[],
        frequencyType: MSXPopupFrequencyType.oncePerUser,
        frequencyMinutes: 0,
        globalFrequency: true,
        contentMode: MSXPopupContentMode.image,
        darkMode: false,
        dayIcons: <String, String>{'en': 'https://cdn.msx.com/p803.png'},
        nightIcons: <String, String>{},
        titles: <String, String>{},
        contents: <String, String>{},
        buttonTexts: <String, String>{},
        appUrl: 'msxpro://app.com/home',
      );

      final coordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              capturedContext = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      coordinator.presentPopup(
        hostContext: capturedContext,
        popup: popup,
        isDark: false,
        language: 'en',
        hostActiveListenable: hostActive,
        imageProviderBuilder: _testImageProvider,
        onImpressionCommitted: () => impressions++,
        onOpenUrl: (_) {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(impressions, 0);

      // 180ms 时应用退入后台 paused：即使等待 500ms 也不应记曝光
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 500));
      expect(impressions, 0);

      // 回到前台 resumed 后仅停留 100ms 用户立刻切走 Tab：自动收起弹窗且不记曝光
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      hostActive.value = false;
      await tester.pumpAndSettle();

      expect(impressions, 0);
      expect(coordinator.isShowingPopup, isFalse);
    });
  });

  group('MSXResourceTabHost 悬浮球滚动收起/恢复、顺位递补与登录态刷新联动', () {
    testWidgets('纵向滚动收起为右侧把手、点击把手仅展开不跳转、停滚 800ms 自动展开、关闭后顺位递补且忽略横向轮播滚动',
        (WidgetTester tester) async {
      bool isLoggedIn = false;
      final reportedPopupIds = <int>[];
      final routedUrls = <String>[];

      final repository = MSXResourcePlacementRepository(
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{
              'globalConfig': <String, dynamic>{'configValue': 60, 'status': 2},
              'list': <Map<String, dynamic>>[
                // XCard 定向且需要登录的弹窗：未登录时不弹，触发登录事件后弹出并上报
                <String, dynamic>{
                  'id': 9001,
                  'platform': 2,
                  'status': 1,
                  'page': 'market',
                  'isLogin': 1,
                  'targetUserType': 2,
                  'freqType': 3,
                  'contentMode': 2,
                  'appUrl': 'msxpro://app.com/welfare-center',
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/login_poster.png',
                    },
                  },
                },
              ],
            };
          }
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 51,
              'sort': 1,
              'platform': 2,
              'status': 1,
              'displayPage': 'market',
              'appUrl': 'msxpro://app.com/spot/trade?symbol=BTCUSDT',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_1.png',
                },
              },
            },
            <String, dynamic>{
              'id': 52,
              'sort': 2,
              'platform': 2,
              'status': 1,
              'displayPage': 'market',
              'appUrl': 'msxpro://app.com/futures/trade?symbol=ETHUSDT',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_2.png',
                },
              },
            },
          ];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async {
          reportedPopupIds.add(data!['popupId'] as int);
          return <String, dynamic>{'code': 0};
        },
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => isLoggedIn,
        userInfoProvider: () => isLoggedIn
            ? (MSXUserInfoModel()
              ..userId = 7788
              ..token = 'test_session_placeholder')
            : null,
        xcardChecker: () async => true,
        depositChecker: () async => false,
      );
      final router = MSXResourceRouter(
        internalHandler: (String uri) async {
          routedUrls.add(uri);
          return true;
        },
      );
      final popupCoordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXResourceTabHost(
              page: MSXResourcePage.market,
              isTabActive: true,
              isRouteVisible: true,
              repository: repository,
              displayStore: displayStore,
              userSegmentService: segmentService,
              router: router,
              popupCoordinator: popupCoordinator,
              languageOverride: 'en',
              isDarkOverride: false,
              imageProviderBuilder: _testImageProvider,
              initialPopupSettleDelay: Duration.zero,
              child: Column(
                children: <Widget>[
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      key: const ValueKey<String>('horizontal_banner'),
                      scrollDirection: Axis.horizontal,
                      itemCount: 20,
                      itemBuilder: (_, int i) =>
                          SizedBox(width: 120, child: Text('banner $i')),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: const ValueKey<String>('vertical_list'),
                      itemCount: 50,
                      itemBuilder: (_, int i) =>
                          SizedBox(height: 60, child: Text('row $i')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 未登录时：人群定向弹窗不弹，悬浮球 #51 默认处于展开态（无圆角裁切），且关闭按钮为无背景 #87909F 图标
      expect(popupCoordinator.isShowingPopup, isFalse);
      final expandedBall =
          find.byKey(const ValueKey<String>('msx_floating_expanded_ball'));
      final collapsedHandle =
          find.byKey(const ValueKey<String>('msx_floating_collapsed_handle'));
      expect(expandedBall, findsOneWidget);
      expect(
        find.descendant(of: expandedBall, matching: find.byType(ClipOval)),
        findsNothing,
      );
      expect(
        find.descendant(of: expandedBall, matching: find.byType(ClipRRect)),
        findsNothing,
      );
      final closeBtnFinder =
          find.byKey(const ValueKey<String>('msx_floating_close_button'));
      final closeIcon = tester.widget<Icon>(
        find.descendant(of: closeBtnFinder, matching: find.byType(Icon)),
      );
      expect(closeIcon.color, const Color(0xFF87909F));
      expect(
        find.descendant(of: closeBtnFinder, matching: find.byType(Container)),
        findsNothing,
      );

      // 2. 横向轮播滚动不应导致悬浮球误收起（点击展开球仍可正常响应跳转）
      await tester.drag(
        find.byKey(const ValueKey<String>('horizontal_banner')),
        const Offset(-200, 0),
      );
      await tester.pump();
      await tester.tap(expandedBall);
      await tester.pump();
      expect(
          routedUrls, <String>['msxpro://app.com/spot/trade?symbol=BTCUSDT']);

      // 3. 纵向列表拖动中（手指未抬起）：立即收起为贴边把手；点击把手仅展开，不触发跳转！
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey<String>('vertical_list'))),
      );
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 250));

      // 手指按住超过 900ms 仍保持收起态（验证只在 ScrollEnd 后计时）
      await tester.pump(const Duration(milliseconds: 900));
      await gesture.up();
      await tester.pump();

      // 在 800ms 到达前点击右侧贴边把手：立刻展开，且 routedUrls 数量不变
      await tester.tap(collapsedHandle);
      await tester.pump(const Duration(milliseconds: 250));
      expect(routedUrls.length, 1);

      // 4. 再次纵向滚动并松手：等待 800ms 后自动恢复展开态
      await tester.drag(
        find.byKey(const ValueKey<String>('vertical_list')),
        const Offset(0, -150),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 850));
      await tester.pump(const Duration(milliseconds: 250));

      // 拖至左侧并吸边，向外滑隐藏；滚动结束不应恢复手动隐藏。
      await tester.drag(expandedBall, const Offset(-700, -100));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(expandedBall).dx, lessThan(40));
      await tester.drag(expandedBall, const Offset(-80, 0));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey<String>('vertical_list')),
        const Offset(0, -100),
      );
      await tester.pump(const Duration(seconds: 2));
      final hidden = tester.widget<IgnorePointer>(
        find.ancestor(of: collapsedHandle, matching: find.byType(IgnorePointer)).first,
      );
      expect(hidden.ignoring, isFalse);
      await tester.fling(collapsedHandle, const Offset(80, 0), 500);
      await tester.pumpAndSettle();
      expect(routedUrls.length, 1);

      // 5. 点击右上角关闭按钮关闭悬浮球 #51：立即顺位递补展示 #52（点击跳转到 ETHUSDT 合约）
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_floating_close_button')),
      );
      await tester.pumpAndSettle();

      await tester.tap(expandedBall);
      await tester.pump();
      expect(routedUrls.last, 'msxpro://app.com/futures/trade?symbol=ETHUSDT');

      // 6. 用户登录成功广播 MSXUserLoginStatusEvent：自动刷新并弹出登录专属全图海报，满 300ms 上报后端
      isLoggedIn = true;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(popupCoordinator.isShowingPopup, isTrue);

      await tester.pump(const Duration(milliseconds: 350));
      expect(reportedPopupIds, const <int>[9001]);

      // 关闭弹窗清理测试路由栈
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('网络线路切换后自动重拉并正常展示 platform=3（Web+App）右下悬浮球',
        (WidgetTester tester) async {
      bool lineReady = false;
      final lineController = StreamController<String>.broadcast();
      addTearDown(lineController.close);
      final openedWebUrls = <String>[];

      final repository = MSXResourcePlacementRepository(
        baseHostProvider: () => 'dev.msxzcun.click',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{'list': const <dynamic>[]};
          }
          if (!lineReady) {
            return const <dynamic>[];
          }
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 8801,
              'name': 'Web+App 活动浮窗',
              'platform': 3,
              'status': 1,
              'page': 'home',
              'appUrl': '',
              'webUrl': 'https://msx.com/en/activity/dual-floating',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_8801.png',
                },
              },
            },
          ];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async =>
            <String, dynamic>{},
      );

      final router = MSXResourceRouter(
        webViewHandler: (String url) async {
          openedWebUrls.add(url);
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXResourceTabHost(
              page: MSXResourcePage.home,
              isTabActive: true,
              isRouteVisible: true,
              repository: repository,
              displayStore: MSXResourceDisplayStore(
                kvStore: MSXInMemoryResourceKeyValueStore(),
              ),
              userSegmentService: MSXResourceUserSegmentService(
                isLoginProvider: () => false,
                userInfoProvider: () => null,
              ),
              router: router,
              popupCoordinator: MSXResourcePopupCoordinator(
                hasBlockingSystemModal: () => false,
              ),
              lineSwitchStream: lineController.stream,
              languageOverride: 'en',
              isDarkOverride: false,
              imageProviderBuilder: _testImageProvider,
              initialPopupSettleDelay: Duration.zero,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 初始空数组时不展示右下角悬浮球
      final expandedBall =
          find.byKey(const ValueKey<String>('msx_floating_expanded_ball'));
      expect(expandedBall, findsNothing);

      // 线路切换且后台配置了 platform=3（Web+App）浮窗后自动刷新并渲染右下悬浮球
      lineReady = true;
      lineController.add('https://dev.msxzcun.click');
      await tester.pumpAndSettle();

      expect(expandedBall, findsOneWidget);
      await tester.tap(expandedBall);
      await tester.pump();
      expect(
        openedWebUrls,
        const <String>['https://msx.com/en/activity/dual-floating'],
      );
    });

    testWidgets('未登录点击 isLogin=1 资源位引导至登录页，登录完成后自动继续进入目标页（用例 #12/#27/#32）',
        (WidgetTester tester) async {
      bool isLoggedIn = false;
      int loginRedirectCount = 0;
      final routedUrls = <String>[];

      final repository = MSXResourcePlacementRepository(
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{'list': const <dynamic>[]};
          }
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 9901,
              'name': '需登录活动浮窗',
              'platform': 2,
              'status': 1,
              'page': 'home',
              'isLogin': 1,
              'appUrl': 'msxpro://app.com/welfare-center',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_login.png',
                },
              },
            },
          ];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async =>
            <String, dynamic>{},
      );

      final router = MSXResourceRouter(
        internalHandler: (String uri) async {
          routedUrls.add(uri);
          return true;
        },
        loginHandler: () async {
          loginRedirectCount++;
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXResourceTabHost(
              page: MSXResourcePage.home,
              isTabActive: true,
              isRouteVisible: true,
              repository: repository,
              displayStore: MSXResourceDisplayStore(
                kvStore: MSXInMemoryResourceKeyValueStore(),
              ),
              userSegmentService: MSXResourceUserSegmentService(
                isLoginProvider: () => isLoggedIn,
                userInfoProvider: () =>
                    isLoggedIn ? (MSXUserInfoModel()..userId = 1001) : null,
              ),
              router: router,
              popupCoordinator: MSXResourcePopupCoordinator(
                hasBlockingSystemModal: () => false,
              ),
              languageOverride: 'en',
              isDarkOverride: false,
              imageProviderBuilder: _testImageProvider,
              initialPopupSettleDelay: Duration.zero,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 未登录时点击 requiresLogin=true 的浮窗：拦截目标页跳转并引导至登录页
      final expandedBall =
          find.byKey(const ValueKey<String>('msx_floating_expanded_ball'));
      expect(expandedBall, findsOneWidget);
      await tester.tap(expandedBall);
      await tester.pump();
      expect(loginRedirectCount, 1);
      expect(routedUrls, isEmpty);

      // 完成登录广播事件后：自动继续跳转之前点击的目标页
      isLoggedIn = true;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await tester.pumpAndSettle();
      expect(routedUrls, const <String>['msxpro://app.com/welfare-center']);
    });
  });
}
