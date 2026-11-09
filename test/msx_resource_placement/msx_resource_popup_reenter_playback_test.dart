import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_router.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_user_segment_service.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_popup_dialog.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_tab_host.dart';

final Uint8List _kTransparentPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

ImageProvider _testImageProvider(String _) =>
    MemoryImage(_kTransparentPngBytes);

void main() {
  group('首页看过弹窗切到其他页面等待播放时间后切回首页重播回归测试', () {
    const int baseNowMs = 1775640000000;
    const int minuteMs = 60 * 1000;

    MSXPopupResource buildIntervalPopup({
      required String id,
      required int sort,
      required int frequencyMinutes,
      bool globalFrequency = false,
    }) {
      return MSXPopupResource(
        id: id,
        name: 'Popup $id',
        pages: const <MSXResourcePage>[MSXResourcePage.home],
        startTimeMs: null,
        endTimeMs: null,
        sort: sort,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: const <MSXResourceUserSubType>[],
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: frequencyMinutes,
        globalFrequency: globalFrequency,
        contentMode: MSXPopupContentMode.image,
        darkMode: false,
        dayIcons: <String, String>{
          'en': 'https://cdn.msx.com/popup_$id.png',
        },
        nightIcons: const <String, String>{},
        titles: const <String, String>{},
        contents: const <String, String>{},
        buttonTexts: const <String, String>{},
        appUrl: 'msxpro://app.com/welfare-center',
      );
    }

    test('修复点 3（多弹窗冷却队列阻塞）：高优短周期弹窗到达播放时间时不被低优长冷却弹窗死锁阻塞', () {
      final popupA = buildIntervalPopup(
        id: '101',
        sort: 1,
        frequencyMinutes: 1,
      );
      final popupB = buildIntervalPopup(
        id: '102',
        sort: 2,
        frequencyMinutes: 10,
      );
      final popups = <MSXPopupResource>[popupA, popupB];

      var state = MSXResourceDisplayState.empty;

      // t = 0m：首次进入首页播放 A(101)
      final s0 = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs,
        isDark: false,
        language: 'en',
      );
      expect(s0.popup?.id, '101');
      state = recordPopupShown(
        state: state,
        popup: s0.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNowMs,
        cycleReset: s0.cycleReset,
      );

      // t = 1m：切回首页播放 B(102)，B 进入 10 分钟单弹窗冷却（至 t = 11m）
      final s1 = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 1 * minuteMs,
        isDark: false,
        language: 'en',
      );
      expect(s1.popup?.id, '102');
      state = recordPopupShown(
        state: state,
        popup: s1.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNowMs + 1 * minuteMs,
        cycleReset: s1.cycleReset,
      );

      // t = 2m：开启新一轮播放 A(101)，此时 cycleShownIds=['101'], lastShownPopupId='101'
      final s2 = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 2 * minuteMs,
        isDark: false,
        language: 'en',
      );
      expect(s2.popup?.id, '101');
      expect(s2.cycleReset, isTrue);
      state = recordPopupShown(
        state: state,
        popup: s2.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNowMs + 2 * minuteMs,
        cycleReset: s2.cycleReset,
      );

      // t = 3m：A(101) 的 1 分钟冷却已到期，B(102) 仍在 10 分钟冷却中；
      // 切回首页时应提前重置本轮并播放已就绪的 A(101)，而非被冷却中的 B(102) 阻塞
      final s3 = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 3 * minuteMs + 500,
        isDark: false,
        language: 'en',
      );
      expect(s3.popup?.id, '101');
      expect(s3.cycleReset, isTrue);
      state = recordPopupShown(
        state: state,
        popup: s3.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNowMs + 3 * minuteMs + 500,
        cycleReset: s3.cycleReset,
      );

      // t = 12m：A 与 B 冷却均已到期，且上次展示为 A(101)，此时 B(102) 可正常轮转接替展示
      final s12 = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 12 * minuteMs,
        isDark: false,
        language: 'en',
      );
      expect(s12.popup?.id, '102');
    });

    testWidgets(
        '修复点 1（切回页面缓存刷新与 PageView 保活）：跨 Tab 切换等待播放时间到达后切回首页，立即重拉最新配置并弹出，无需退出重进',
        (WidgetTester tester) async {
      int currentNowMs = baseNowMs;
      int popupFetchCount = 0;

      final repository = MSXResourcePlacementRepository(
        nowMs: () => currentNowMs,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            popupFetchCount++;
            final isAfterOneMinute = currentNowMs >= baseNowMs + minuteMs;
            return <String, dynamic>{
              'serverTime': currentNowMs,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': false,
                'nextAvailableTime': null,
              },
              'list': <Map<String, dynamic>>[
                // 弹窗 A：t=0 即可播放，每 1 分钟可重播
                <String, dynamic>{
                  'id': 301,
                  'name': '首页每分钟弹窗',
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'sort': 1,
                  'freqType': 2,
                  'freqMinutes': 1,
                  'isGlobalFreq': 1,
                  'coolingDown': false,
                  'nextAvailableTime': null,
                  'contentMode': 2,
                  'appUrl': 'msxpro://app.com/welfare-center',
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/p301.png',
                    },
                  },
                },
                // 弹窗 B：后台新上架或定时到 t=1m 才生效的弹窗（验证 5 分钟缓存期内切回首页必须强刷）
                if (isAfterOneMinute)
                  <String, dynamic>{
                    'id': 302,
                    'name': '到点新上架弹窗',
                    'platform': 2,
                    'status': 1,
                    'page': 'home',
                    'sort': 1,
                    'freqType': 2,
                    'freqMinutes': 1,
                    'isGlobalFreq': 1,
                    'coolingDown': false,
                    'nextAvailableTime': null,
                    'contentMode': 1,
                    'appUrl': 'msxpro://app.com/welfare-center',
                    'i18nContent': <String, dynamic>{
                      'en': <String, dynamic>{
                        'title': 'Scheduled Popup 302',
                        'content': 'Arrived on time',
                        'btn_text': 'Go',
                        'day_icon': 'https://cdn.msx.com/p302.png',
                      },
                    },
                  },
              ],
            };
          }
          return const <dynamic>[];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async =>
            <String, dynamic>{'code': 0},
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => false,
        userInfoProvider: () => null,
      );
      final popupCoordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );
      final pageController = PageController();
      addTearDown(pageController.dispose);
      int activeTabIndex = 0;
      late StateSetter setMainState;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setMainState = setState;
              return Scaffold(
                body: PageView(
                  controller: pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    MSXResourceTabHost(
                      page: MSXResourcePage.home,
                      isTabActive: activeTabIndex == 0,
                      isRouteVisible: true,
                      repository: repository,
                      displayStore: displayStore,
                      userSegmentService: segmentService,
                      popupCoordinator: popupCoordinator,
                      nowMs: () => currentNowMs,
                      languageOverride: 'en',
                      isDarkOverride: false,
                      imageProviderBuilder: _testImageProvider,
                      initialPopupSettleDelay: const Duration(milliseconds: 50),
                      child: const Center(child: Text('Home Tab')),
                    ),
                    const Center(child: Text('Market Tab')),
                    const Center(child: Text('Trade Tab')),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // 1. t = 0：进入首页，等待 50ms 初始防抖 + 300ms 真实曝光后关闭弹窗 301
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(popupCoordinator.isShowingPopup, isTrue);
      expect(popupFetchCount, 1);

      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(popupCoordinator.isShowingPopup, isFalse);

      // 2. 切到第 3 个 Tab（Trade Tab，跨页验证 AutomaticKeepAliveClientMixin 保活）
      setMainState(() {
        activeTabIndex = 2;
      });
      pageController.jumpToPage(2);
      await tester.pumpAndSettle();

      // 3. 在其他页面等待 61 秒（仍在原 5 分钟内存缓存窗口内，但弹窗播放时间已到）后切回首页
      currentNowMs += 61 * 1000;
      setMainState(() {
        activeTabIndex = 0;
      });
      pageController.jumpToPage(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 验证切回首页时触发了强制重拉（popupFetchCount == 2），且立即弹出到点弹窗 302
      expect(popupFetchCount, 2);
      expect(popupCoordinator.isShowingPopup, isTrue);
      expect(find.text('Scheduled Popup 302'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
        '修复点 2（弹窗点击跳转子页面生命周期同步）：点击弹窗跳转子页面（即使 isRouteVisible 未变），等播放时间到后返回首页立即再次弹窗',
        (WidgetTester tester) async {
      int currentNowMs = baseNowMs;

      final repository = MSXResourcePlacementRepository(
        nowMs: () => currentNowMs,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{
              'serverTime': currentNowMs,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': false,
                'nextAvailableTime': null,
              },
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 401,
                  'name': '可跳转子页面的每分钟弹窗',
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'sort': 1,
                  'freqType': 2,
                  'freqMinutes': 1,
                  'isGlobalFreq': 0,
                  'coolingDown': false,
                  'nextAvailableTime': null,
                  'contentMode': 2,
                  'appUrl': 'msxpro://app.com/sub-page',
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/p401.png',
                    },
                  },
                },
              ],
            };
          }
          return const <dynamic>[];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async =>
            <String, dynamic>{'code': 0},
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => false,
        userInfoProvider: () => null,
      );
      final popupCoordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => dialogObserver.isDialogShown,
      );

      late BuildContext hostContext;
      final router = MSXResourceRouter(
        internalHandler: (String _) async {
          // 模拟在弹窗关闭动画（200ms RawDialogRoute popping）期间同步 push 子页面，
          // 此时外部 isRouteVisible 保持为 true，验证 MSXResourceTabHost 通过 ModalRoute.isCurrent 感知子页面往返
          Navigator.of(hostContext).push<void>(
            MaterialPageRoute<void>(
              builder: (BuildContext subContext) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey<String>('sub_page_back_button'),
                    onPressed: () => Navigator.of(subContext).pop(),
                    child: const Text('Back to Home'),
                  ),
                ),
              ),
            ),
          );
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[dialogObserver],
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                hostContext = context;
                return MSXResourceTabHost(
                  page: MSXResourcePage.home,
                  isTabActive: true,
                  // 模拟 defaultLifecycleObserver 因 RawDialogRoute popping 漏发 invisible 导致 isRouteVisible 恒为 true
                  isRouteVisible: true,
                  repository: repository,
                  displayStore: displayStore,
                  userSegmentService: segmentService,
                  router: router,
                  popupCoordinator: popupCoordinator,
                  nowMs: () => currentNowMs,
                  languageOverride: 'en',
                  isDarkOverride: false,
                  imageProviderBuilder: _testImageProvider,
                  initialPopupSettleDelay: Duration.zero,
                  child: const Center(child: Text('Home Content')),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 1. 首次进入首页弹出 401，点击海报触发跳转到子页面
      expect(popupCoordinator.isShowingPopup, isTrue);
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
        findsOneWidget,
      );
      expect(popupCoordinator.isShowingPopup, isFalse);
      expect(dialogObserver.isDialogShown, isFalse);

      // 2. 在子页面停留 61 秒（到达弹窗 401 的 1 分钟播放时间）后点击返回首页
      currentNowMs += 61 * 1000;
      await tester.tap(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
      );
      await tester.pumpAndSettle();

      // 3. 返回首页后应立即感知路由重新回到顶层并重新弹出 401
      expect(popupCoordinator.isShowingPopup, isTrue);
      expect(
        find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap')),
        findsOneWidget,
      );

      // 关闭弹窗清理测试路由栈
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(dialogObserver.isDialogShown, isFalse);
    });

    test('MSXDialogObserver 在 didRemove 与 didReplace 时正确清理活跃弹窗状态', () {
      final observer = MSXDialogObserver();
      final dialogRoute = RawDialogRoute<void>(
        pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
      final pageRoute = MaterialPageRoute<void>(
        builder: (_) => const SizedBox.shrink(),
      );

      observer.didPush(dialogRoute, pageRoute);
      expect(observer.isDialogShown, isTrue);

      observer.didRemove(dialogRoute, pageRoute);
      expect(observer.isDialogShown, isFalse);

      observer.didPush(dialogRoute, pageRoute);
      expect(observer.isDialogShown, isTrue);

      observer.didReplace(newRoute: pageRoute, oldRoute: dialogRoute);
      expect(observer.isDialogShown, isFalse);
    });

    testWidgets('停留在同一页面时，后台线路切换或开关页内普通弹窗（PopupRoute）不会在当前页到点自动弹窗',
        (WidgetTester tester) async {
      int currentNowMs = baseNowMs;
      int popupFetchCount = 0;
      final lineController = StreamController<String>.broadcast();
      addTearDown(lineController.close);

      final repository = MSXResourcePlacementRepository(
        nowMs: () => currentNowMs,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            popupFetchCount++;
            return <String, dynamic>{
              'serverTime': currentNowMs,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': false,
                'nextAvailableTime': null,
              },
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 501,
                  'name': '首页1分钟弹窗',
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'sort': 1,
                  'freqType': 2,
                  'freqMinutes': 1,
                  'isGlobalFreq': 0,
                  'coolingDown': false,
                  'nextAvailableTime': null,
                  'contentMode': 2,
                  'appUrl': 'msxpro://app.com/welfare-center',
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/p501.png',
                    },
                  },
                },
              ],
            };
          }
          return const <dynamic>[];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async =>
            <String, dynamic>{'code': 0},
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => false,
        userInfoProvider: () => null,
      );
      final popupCoordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                hostContext = context;
                return MSXResourceTabHost(
                  page: MSXResourcePage.home,
                  isTabActive: true,
                  isRouteVisible: true,
                  repository: repository,
                  displayStore: displayStore,
                  userSegmentService: segmentService,
                  popupCoordinator: popupCoordinator,
                  lineSwitchStream: lineController.stream,
                  nowMs: () => currentNowMs,
                  languageOverride: 'en',
                  isDarkOverride: false,
                  imageProviderBuilder: _testImageProvider,
                  initialPopupSettleDelay: Duration.zero,
                  child: const Center(child: Text('Stay on Home')),
                );
              },
            ),
          ),
        ),
      );

      // 1. t = 0：进入首页正常弹出 501，满 300ms 真实曝光后关闭
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(popupCoordinator.isShowingPopup, isTrue);
      expect(popupFetchCount, 1);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(popupCoordinator.isShowingPopup, isFalse);

      // 2. 用户一直停留在首页不动，时间过去 65 秒（超过 1 分钟冷却期）
      currentNowMs += 65 * 1000;

      // 2a. 模拟后台 10 秒线路测速切线广播：仅清理缓存，不应在当前停留页重拉或自动弹窗
      lineController.add('https://line2.msx.com');
      await tester.pumpAndSettle();
      expect(popupFetchCount, 1);
      expect(popupCoordinator.isShowingPopup, isFalse);

      // 2b. 模拟在当前页打开并关闭页内普通 Dialog（PopupRoute）：不应被误判为子页面返回而自动弹窗
      unawaited(
        showDialog<void>(
          context: hostContext,
          builder: (BuildContext dialogContext) => AlertDialog(
            content: ElevatedButton(
              key: const ValueKey<String>('close_in_page_dialog'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('close_in_page_dialog')),
      );
      await tester.pumpAndSettle();
      expect(popupFetchCount, 1);
      expect(popupCoordinator.isShowingPopup, isFalse);
    });
  });
}
