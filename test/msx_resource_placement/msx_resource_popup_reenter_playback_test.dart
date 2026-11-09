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

class _TestPopupHarness {
  final MSXResourcePlacementRepository repository;
  final MSXResourceDisplayStore displayStore;
  final MSXResourceUserSegmentService segmentService;
  final MSXResourcePopupCoordinator popupCoordinator;

  const _TestPopupHarness({
    required this.repository,
    required this.displayStore,
    required this.segmentService,
    required this.popupCoordinator,
  });
}

_TestPopupHarness _createTestHarness({
  required int Function() nowMs,
  required Future<dynamic> Function() onFetchPopups,
  bool Function()? hasBlockingSystemModal,
}) {
  final repository = MSXResourcePlacementRepository(
    nowMs: nowMs,
    baseHostProvider: () => 'api.msx.com',
    getExecutor: ({
      required String path,
      Map<String, dynamic>? queryParameters,
    }) async {
      if (path == MSXResourcePlacementRepository.popupsPath) {
        return onFetchPopups();
      }
      return const <dynamic>[];
    },
    postExecutor: ({
      required String path,
      Map<String, dynamic>? data,
    }) async =>
        <String, dynamic>{'code': 0},
  );
  return _TestPopupHarness(
    repository: repository,
    displayStore: MSXResourceDisplayStore(
      kvStore: MSXInMemoryResourceKeyValueStore(),
    ),
    segmentService: MSXResourceUserSegmentService(
      isLoginProvider: () => false,
      userInfoProvider: () => null,
    ),
    popupCoordinator: MSXResourcePopupCoordinator(
      hasBlockingSystemModal: hasBlockingSystemModal ?? (() => false),
    ),
  );
}

Map<String, dynamic> _buildPopupPayload({
  required int serverTimeMs,
  required List<Map<String, dynamic>> list,
}) {
  return <String, dynamic>{
    'serverTime': serverTimeMs,
    'globalConfig': <String, dynamic>{
      'configValue': 1,
      'status': 2,
      'coolingDown': false,
      'nextAvailableTime': null,
    },
    'list': list,
  };
}

Map<String, dynamic> _buildImagePopupItem({
  required int id,
  String name = '首页每分钟弹窗',
  int sort = 1,
  int freqMinutes = 1,
  int isGlobalFreq = 0,
  String appUrl = 'msxpro://app.com/welfare-center',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'platform': 2,
    'status': 1,
    'page': 'home',
    'sort': sort,
    'freqType': 2,
    'freqMinutes': freqMinutes,
    'isGlobalFreq': isGlobalFreq,
    'coolingDown': false,
    'nextAvailableTime': null,
    'contentMode': 2,
    'appUrl': appUrl,
    'i18nContent': <String, dynamic>{
      'en': <String, dynamic>{
        'day_icon': 'https://cdn.msx.com/p$id.png',
      },
    },
  };
}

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

    test('修复点 3（多弹窗冷却队列阻塞）：覆盖正负向冷却边界与防背靠背延后独立条件', () {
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

      // 负向边界（t = 2m30s）：A(101) 的 1 分钟冷却尚未到期，B(102) 也在 10 分钟冷却中，必须返回 null 不能提前重置放行
      final blockedWhenBothCooling = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 2 * minuteMs + 30 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(blockedWhenBothCooling.popup, isNull);
      expect(blockedWhenBothCooling.cycleReset, isFalse);

      // 正向边界（t = 3m）：A(101) 的 1 分钟冷却已到期，B(102) 仍在 10 分钟冷却中；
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

      // 独立验证新一轮重置（cycleShownIds 已满 ['101', '102']）且 lastShownPopupId='101' 时的防背靠背条件：
      const fullCycleLastAState = MSXResourceDisplayState(
        popupLastShownAt: <String, int>{
          '101': baseNowMs + 2 * minuteMs,
          '102': baseNowMs + 1 * minuteMs,
        },
        cycleShownIds: <String, List<String>>{
          'home': <String>['101', '102'],
        },
        lastShownPopupId: <String, String>{'home': '101'},
      );

      // (a) 当下一候选 B(102) 处于冷却中（t = 4m < 11m）而队首 A(101) 已就绪时：不应将 A 延后到 B 后面，直接返回 A(101)
      final noDeferWhenNextCooling = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: fullCycleLastAState,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 4 * minuteMs,
        isDark: false,
        language: 'en',
      );
      expect(noDeferWhenNextCooling.cycleReset, isTrue);
      expect(noDeferWhenNextCooling.popup?.id, '101');

      // (b) 当下一候选 B(102) 已结束冷却（t = 12m >= 11m）时：应将上次刚展示的 A(101) 后移一位，优先返回 B(102) 防连续重复
      final deferWhenNextReady = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: fullCycleLastAState,
        globalFrequencyMinutes: 0,
        nowMs: baseNowMs + 12 * minuteMs,
        isDark: false,
        language: 'en',
      );
      expect(deferWhenNextReady.cycleReset, isTrue);
      expect(deferWhenNextReady.popup?.id, '102');
    });

    testWidgets(
        '修复点 1（切回页面缓存刷新与 PageView 保活）：验证 State 实例保活、短间隔快速切回节流复用缓存、以及满间隔切回强刷弹窗',
        (WidgetTester tester) async {
      int currentNowMs = baseNowMs;
      int popupFetchCount = 0;

      final harness = _createTestHarness(
        nowMs: () => currentNowMs,
        onFetchPopups: () async {
          popupFetchCount++;
          final isAfterOneMinute = currentNowMs >= baseNowMs + minuteMs;
          return _buildPopupPayload(
            serverTimeMs: currentNowMs,
            list: <Map<String, dynamic>>[
              _buildImagePopupItem(id: 301, isGlobalFreq: 1),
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
          );
        },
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
                      repository: harness.repository,
                      displayStore: harness.displayStore,
                      userSegmentService: harness.segmentService,
                      popupCoordinator: harness.popupCoordinator,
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

      // 1. t = 0：进入首页，记录初始 State 实例，等待 50ms 初始防抖 + 300ms 真实曝光后关闭弹窗 301
      final State<StatefulWidget> initialHostState = tester.state(
        find.byType(MSXResourceTabHost),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(harness.popupCoordinator.isShowingPopup, isTrue);
      expect(popupFetchCount, 1);

      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 2. 切到第 3 个 Tab（Trade Tab）：断言 Home 的 MSXResourceTabHost 仍在树中保活且未销毁
      setMainState(() {
        activeTabIndex = 2;
      });
      pageController.jumpToPage(2);
      await tester.pumpAndSettle();
      expect(
        find.byType(MSXResourceTabHost, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        identical(
          initialHostState,
          tester.state(find.byType(MSXResourceTabHost, skipOffstage: false)),
        ),
        isTrue,
      );

      // 3. 仅隔 5 秒（< 30 秒最小强刷间隔）快速切回首页：复用内存缓存，不重复请求接口
      currentNowMs += 5 * 1000;
      setMainState(() {
        activeTabIndex = 0;
      });
      pageController.jumpToPage(0);
      await tester.pumpAndSettle();
      expect(popupFetchCount, 1);
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 4. 再次切到第 3 个 Tab 等待 61 秒（>= 30 秒且弹窗播放时间已到）后切回首页：
      // 断言 State 实例始终未变，触发强制重拉（popupFetchCount == 2）并立即弹出到点弹窗 302
      setMainState(() {
        activeTabIndex = 2;
      });
      pageController.jumpToPage(2);
      await tester.pumpAndSettle();

      currentNowMs += 61 * 1000;
      setMainState(() {
        activeTabIndex = 0;
      });
      pageController.jumpToPage(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        identical(
          initialHostState,
          tester.state(find.byType(MSXResourceTabHost)),
        ),
        isTrue,
      );
      expect(popupFetchCount, 2);
      expect(harness.popupCoordinator.isShowingPopup, isTrue);
      expect(find.text('Scheduled Popup 302'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
        '修复点 2（子页面压栈与返回生命周期同步）：同时覆盖弹窗点击跳转子页面与非弹窗普通按钮 push PageRoute 返回首页重播',
        (WidgetTester tester) async {
      addTearDown(dialogObserver.clear);
      int currentNowMs = baseNowMs;

      final harness = _createTestHarness(
        nowMs: () => currentNowMs,
        hasBlockingSystemModal: () => dialogObserver.isDialogShown,
        onFetchPopups: () async => _buildPopupPayload(
          serverTimeMs: currentNowMs,
          list: <Map<String, dynamic>>[
            _buildImagePopupItem(
              id: 401,
              name: '可跳转子页面的每分钟弹窗',
              appUrl: 'msxpro://app.com/sub-page',
            ),
          ],
        ),
      );

      late BuildContext hostContext;
      void pushTestSubPage() {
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
      }

      final router = MSXResourceRouter(
        internalHandler: (String _) async {
          pushTestSubPage();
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
                  // 模拟外部 isRouteVisible 恒为 true，验证内部通过 ModalRoute + secondaryAnimation 独立感知子页面压栈与返回
                  isRouteVisible: true,
                  repository: harness.repository,
                  displayStore: harness.displayStore,
                  userSegmentService: harness.segmentService,
                  router: router,
                  popupCoordinator: harness.popupCoordinator,
                  nowMs: () => currentNowMs,
                  languageOverride: 'en',
                  isDarkOverride: false,
                  imageProviderBuilder: _testImageProvider,
                  initialPopupSettleDelay: Duration.zero,
                  child: Center(
                    child: ElevatedButton(
                      key: const ValueKey<String>('normal_push_sub_page_btn'),
                      onPressed: pushTestSubPage,
                      child: const Text('Open Sub Page Directly'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 1. 路径 A（从弹窗点击跳转子页面）：点击海报触发 push 子页面，等待 61 秒后返回首页应立即重播
      expect(harness.popupCoordinator.isShowingPopup, isTrue);
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
        findsOneWidget,
      );
      expect(harness.popupCoordinator.isShowingPopup, isFalse);
      expect(dialogObserver.isDialogShown, isFalse);

      currentNowMs += 61 * 1000;
      await tester.tap(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
      );
      await tester.pumpAndSettle();

      expect(harness.popupCoordinator.isShowingPopup, isTrue);

      // 关闭弹窗并满曝光后，测试路径 B（从页面内普通按钮直接 push PageRoute 子页面）
      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 2. 路径 B（非弹窗路径直接 push PageRoute）：点击首页按钮进入子页面，等待 61 秒后返回首页同样应立即重播
      await tester.tap(
        find.byKey(const ValueKey<String>('normal_push_sub_page_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
        findsOneWidget,
      );

      currentNowMs += 61 * 1000;
      await tester.tap(
        find.byKey(const ValueKey<String>('sub_page_back_button')),
      );
      await tester.pumpAndSettle();

      expect(harness.popupCoordinator.isShowingPopup, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(dialogObserver.isDialogShown, isFalse);
    });

    test('MSXDialogObserver 在 didRemove、didReplace 与 clear 时正确清理活跃弹窗状态', () {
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

      observer.didPush(dialogRoute, pageRoute);
      expect(observer.isDialogShown, isTrue);
      observer.clear();
      expect(observer.isDialogShown, isFalse);
    });

    testWidgets('线路切换与页内弹层边界：首次空资源时线路恢复触发补拉，已加载资源的停留页或未激活 Tab 不重拉不自动弹窗',
        (WidgetTester tester) async {
      int currentNowMs = baseNowMs;
      int popupFetchCount = 0;
      bool networkReady = false;
      bool isHomeTabActive = true;
      late StateSetter setHostWrapperState;
      final lineController = StreamController<String>.broadcast();
      addTearDown(lineController.close);

      final harness = _createTestHarness(
        nowMs: () => currentNowMs,
        onFetchPopups: () async {
          popupFetchCount++;
          if (!networkReady) {
            return _buildPopupPayload(
              serverTimeMs: currentNowMs,
              list: const <Map<String, dynamic>>[],
            );
          }
          return _buildPopupPayload(
            serverTimeMs: currentNowMs,
            list: <Map<String, dynamic>>[
              _buildImagePopupItem(id: 501, name: '首页1分钟弹窗'),
            ],
          );
        },
      );

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setHostWrapperState = setState;
              return Scaffold(
                body: Builder(
                  builder: (BuildContext innerContext) {
                    hostContext = innerContext;
                    return MSXResourceTabHost(
                      page: MSXResourcePage.home,
                      isTabActive: isHomeTabActive,
                      isRouteVisible: true,
                      repository: harness.repository,
                      displayStore: harness.displayStore,
                      userSegmentService: harness.segmentService,
                      popupCoordinator: harness.popupCoordinator,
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
              );
            },
          ),
        ),
      );

      // 1. 首次挂载时无网返回空列表（popupFetchCount == 1，未弹出弹窗）
      await tester.pumpAndSettle();
      expect(popupFetchCount, 1);
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 2. 当前激活 Tab 尚未加载出任何有效资源时收到线路恢复事件：必须触发补拉（popupFetchCount == 2）并弹出 501
      networkReady = true;
      lineController.add('https://line1.msx.com');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(popupFetchCount, 2);
      expect(harness.popupCoordinator.isShowingPopup, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('msx_resource_popup_close_button')),
      );
      await tester.pumpAndSettle();
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 3. 已加载过有效资源后，用户停留在首页不动，时间过去 65 秒（超过 1 分钟冷却期）：
      // 3a. 后台 10 秒线路测速切线广播：仅清理缓存，不应在当前停留页重拉或自动弹窗
      currentNowMs += 65 * 1000;
      lineController.add('https://line2.msx.com');
      await tester.pumpAndSettle();
      expect(popupFetchCount, 2);
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 3b. 在当前页打开并关闭页内普通 Dialog（PopupRoute）：不应被误判为子页面返回而自动弹窗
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
      expect(popupFetchCount, 2);
      expect(harness.popupCoordinator.isShowingPopup, isFalse);

      // 4. 当 Tab 处于未激活态（isTabActive: false）时收到线路切换事件：仅清理状态，不应发起网络请求
      setHostWrapperState(() {
        isHomeTabActive = false;
      });
      await tester.pumpAndSettle();
      lineController.add('https://line3.msx.com');
      await tester.pumpAndSettle();
      expect(popupFetchCount, 2);
    });
  });
}
