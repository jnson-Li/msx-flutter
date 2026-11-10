import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_router.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_user_segment_service.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_popup_dialog.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_tab_host.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

final Uint8List _kTransparentPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

ImageProvider _testImageProvider(String _) =>
    MemoryImage(_kTransparentPngBytes);

void main() {
  group('服务端全局冷却连带回填隔离与首页 AB 弹窗 A-B-A-B 轮转回归测试', () {
    const int baseNow = 1793969663000;
    const int minuteMs = 60 * 1000;

    MSXPopupResource buildHomePopup({
      required String id,
      required int sort,
      MSXPopupFrequencyType frequencyType = MSXPopupFrequencyType.everyNMinutes,
      int frequencyMinutes = 1,
      bool globalFrequency = true,
      bool coolingDown = false,
      int? nextAvailableTimeMs,
    }) {
      return MSXPopupResource(
        id: id,
        name: 'popup_$id',
        pages: const <MSXResourcePage>[MSXResourcePage.home],
        startTimeMs: null,
        endTimeMs: null,
        sort: sort,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: const <MSXResourceUserSubType>[],
        frequencyType: frequencyType,
        frequencyMinutes: frequencyMinutes,
        globalFrequency: globalFrequency,
        coolingDown: coolingDown,
        nextAvailableTimeMs: nextAvailableTimeMs,
        contentMode: MSXPopupContentMode.image,
        darkMode: false,
        dayIcons: <String, String>{
          'en': 'https://cdn.msx.com/popup_$id.png',
        },
        nightIcons: const <String, String>{},
        titles: const <String, String>{},
        contents: const <String, String>{},
        buttonTexts: const <String, String>{},
        appUrl: 'msxpro://app.com/popup-$id',
      );
    }

    test(
        '当 A 上报后服务端将全局冷却回填至未曝光的 B（everyNMinutes）时，不得污染 B 的单弹窗冷却并严格按 A-B-A-B 轮转',
        () {
      // 模拟 A(id=16) 在 t=0 曝光并上报 /popups/record 后，服务端在 t=1s 返回全局冷却截止时间 t=60s，
      // 且把相同的 coolingDown=true, nextAvailableTime=t+60s 连带回填到了从未展示过的 B(id=12) 上
      const int globalUntilMs = baseNow + minuteMs;

      var state = recordPopupShown(
        state: MSXResourceDisplayState.empty,
        popup: buildHomePopup(
          id: '16',
          sort: 1,
          frequencyType: MSXPopupFrequencyType.everyNMinutes,
          frequencyMinutes: 1,
        ),
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: false,
      );

      final pollutedBundle = MSXResourceBundle(
        popups: <MSXPopupResource>[
          buildHomePopup(
            id: '16',
            sort: 1,
            frequencyType: MSXPopupFrequencyType.everyNMinutes,
            frequencyMinutes: 1,
            coolingDown: true,
            nextAvailableTimeMs: globalUntilMs,
          ),
          buildHomePopup(
            id: '12',
            sort: 2,
            frequencyType: MSXPopupFrequencyType.everyNMinutes,
            frequencyMinutes: 5,
            coolingDown: true,
            nextAvailableTimeMs: globalUntilMs,
          ),
        ],
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 1,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: globalUntilMs,
        serverTimeMs: baseNow + 1000,
        fetchedAtMs: baseNow + 1000,
      );

      state = syncServerCooldownToDisplayState(
        state: state,
        bundle: pollutedBundle,
        clientNowMs: baseNow + 1000,
      );

      // 关键断言：从未展示过的 B(id=12) 不得被写入虚假的本地 popupLastShownAt
      expect(state.popupLastShownAt['12'], isNull);
      expect(state.popupLastShownAt['16'], baseNow);

      // 满 1 分钟全局冷却到期后（t=61s）：即便 B 的单弹窗频控是 5 分钟，因 B 从未展示过，必须正常弹出 B！
      final step1Min = selectPopupForPage(
        popups: pollutedBundle.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: state,
        globalFrequencyMinutes: 1,
        nowMs: baseNow + 61 * 1000,
        isDark: false,
        language: 'en',
        globalCoolingDown: pollutedBundle.globalCoolingDown,
        globalNextAvailableTimeMs: pollutedBundle.globalNextAvailableTimeMs,
        serverTimeMs: pollutedBundle.serverTimeMs,
        fetchedAtMs: pollutedBundle.fetchedAtMs,
      );
      expect(step1Min.popup?.id, '12');
    });

    test(
        '当 A 上报触发全局冷却导致未曝光的 oncePerUser 弹窗 B 被服务端回填 coolingDown=true 时，不得误标 B 已耗尽',
        () {
      const int globalUntilMs = baseNow + minuteMs;

      final popupA = buildHomePopup(
        id: 'A',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.everyEnter,
      );
      final popupBOnce = buildHomePopup(
        id: 'B_ONCE',
        sort: 2,
        frequencyType: MSXPopupFrequencyType.oncePerUser,
        coolingDown: true,
        nextAvailableTimeMs: globalUntilMs,
      );

      var state = recordPopupShown(
        state: MSXResourceDisplayState.empty,
        popup: popupA,
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: false,
      );

      final bundleDuringGlobalCooldown = MSXResourceBundle(
        popups: <MSXPopupResource>[popupA, popupBOnce],
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 1,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: globalUntilMs,
        serverTimeMs: baseNow,
        fetchedAtMs: baseNow,
      );

      state = syncServerCooldownToDisplayState(
        state: state,
        bundle: bundleDuringGlobalCooldown,
        clientNowMs: baseNow,
      );

      // B_ONCE 携带了全局冷却的 nextAvailableTimeMs，说明只是受全局频控临时冷却，绝不能被永久写入 shownOnce
      expect(state.shownOnce['B_ONCE'], isNull);

      // 1 分钟全局冷却到期后（t=61s）：必须轮转展示 B_ONCE，而不是因为 B_ONCE 被误判耗尽而一直弹 A-A-A-A
      final selectedAfter1Min = selectPopupForPage(
        popups: bundleDuringGlobalCooldown.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: state,
        globalFrequencyMinutes: 1,
        nowMs: baseNow + 61 * 1000,
        isDark: false,
        language: 'en',
        globalCoolingDown: bundleDuringGlobalCooldown.globalCoolingDown,
        globalNextAvailableTimeMs:
            bundleDuringGlobalCooldown.globalNextAvailableTimeMs,
        serverTimeMs: bundleDuringGlobalCooldown.serverTimeMs,
        fetchedAtMs: bundleDuringGlobalCooldown.fetchedAtMs,
      );
      expect(selectedAfter1Min.popup?.id, 'B_ONCE');

      // 对比验证：当 oncePerUser 弹窗在非全局冷却下返回 coolingDown=true 且 nextAvailableTimeMs=null 时，正常识别为已耗尽
      final trulyExhaustedOnce = buildHomePopup(
        id: 'C_EXHAUSTED',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.oncePerUser,
        coolingDown: true,
        nextAvailableTimeMs: null,
      );
      expect(
        isPopupFrequencyExhausted(
          trulyExhaustedOnce,
          MSXResourceDisplayState.empty,
          globalCoolingDown: false,
          globalNextAvailableTimeMs: null,
        ),
        isTrue,
      );

      // 对比验证：当服务端返回的全局冷却截止时间（经时钟校准后）已过期时，coolingDown=true 且无 nextAvailableTimeMs 的 oncePerUser 弹窗应判定为真实耗尽并写入 shownOnce
      final expiredGlobalBundle = MSXResourceBundle(
        popups: <MSXPopupResource>[trulyExhaustedOnce],
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 1,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: baseNow + minuteMs,
        serverTimeMs: baseNow,
        fetchedAtMs: baseNow,
      );
      expect(
        isPopupFrequencyExhausted(
          trulyExhaustedOnce,
          MSXResourceDisplayState.empty,
          globalCoolingDown: true,
          globalNextAvailableTimeMs: baseNow + minuteMs,
          nowMs: baseNow + 61 * 1000,
          serverTimeMs: baseNow,
          referenceClientTimeMs: baseNow,
        ),
        isTrue,
      );
      final syncedExpiredState = syncServerCooldownToDisplayState(
        state: MSXResourceDisplayState.empty,
        bundle: expiredGlobalBundle,
        clientNowMs: baseNow + 61 * 1000,
      );
      expect(syncedExpiredState.shownOnce['C_EXHAUSTED'], isTrue);
    });

    test(
        '跨设备单弹窗冷却边界：nextAvailableTimeMs 大于全局值时保留独立冷却，等于或小于全局值时按启发式归入全局冷却窗口',
        () {
      const int globalUntilMs = baseNow + 2 * minuteMs; // 全局冷却 2 分钟
      const int crossDeviceBUntilMs = baseNow + 5 * minuteMs; // B 在其他设备刚展示，单弹窗冷却剩 5 分钟

      final popupCrossDeviceGt = buildHomePopup(
        id: 'B_GT',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 5,
        coolingDown: true,
        nextAvailableTimeMs: crossDeviceBUntilMs,
      );
      final popupEqualBoundary = buildHomePopup(
        id: 'B_EQ',
        sort: 2,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 5,
        coolingDown: true,
        nextAvailableTimeMs: globalUntilMs,
      );
      final popupShorterHeuristic = buildHomePopup(
        id: 'B_LT',
        sort: 3,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 1,
        coolingDown: true,
        nextAvailableTimeMs: baseNow + minuteMs,
      );

      final bundle = MSXResourceBundle(
        popups: <MSXPopupResource>[
          popupCrossDeviceGt,
          popupEqualBoundary,
          popupShorterHeuristic,
        ],
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 2,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: globalUntilMs,
        serverTimeMs: baseNow,
        fetchedAtMs: baseNow,
      );

      final state = syncServerCooldownToDisplayState(
        state: MSXResourceDisplayState.empty,
        bundle: bundle,
        clientNowMs: baseNow,
      );

      // 1. nextAvailableTimeMs > globalNextAvailableTimeMs：保留跨设备独立冷却并倒推 popupLastShownAt
      expect(state.popupLastShownAt['B_GT'], baseNow);
      expect(
        isPopupCoolingDown(
          popupCrossDeviceGt,
          state,
          baseNow + 3 * minuteMs,
          serverTimeMs: baseNow,
          referenceClientTimeMs: baseNow,
          globalNextAvailableTimeMs: globalUntilMs,
        ),
        isTrue,
      );

      // 2. nextAvailableTimeMs == globalNextAvailableTimeMs 与 < globalNextAvailableTimeMs：按启发式剔除回填，不写脏本地 popupLastShownAt
      expect(state.popupLastShownAt['B_EQ'], isNull);
      expect(state.popupLastShownAt['B_LT'], isNull);
      expect(
        isPopupCoolingDown(
          popupEqualBoundary,
          state,
          baseNow + 3 * minuteMs,
          serverTimeMs: baseNow,
          referenceClientTimeMs: baseNow,
          globalNextAvailableTimeMs: globalUntilMs,
        ),
        isFalse,
      );
    });

    testWidgets(
        'MSXResourceTabHost 对齐 RN：everyEnter 不调 popups/record，窗口内回填冷却不误污单弹窗且多轮稳定输出 A-B-A-B',
        (WidgetTester tester) async {
      int currentNow = baseNow;
      int? serverGlobalUntilMs;
      final reportedPopupIds = <int>[];
      final shownSequence = <String>[];

      final repository = MSXResourcePlacementRepository(
        nowMs: () => currentNow,
        baseHostProvider: () => 'test.msxzcun.click',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            final isCooling = serverGlobalUntilMs != null &&
                currentNow < serverGlobalUntilMs!;
            return <String, dynamic>{
              'serverTime': currentNow,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': isCooling,
                'nextAvailableTime': isCooling ? serverGlobalUntilMs : null,
              },
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 16,
                  'page': 'home',
                  'sort': 1,
                  'contentMode': 2,
                  'isDarkMode': 0,
                  'isLogin': 2,
                  'freqType': 1,
                  'freqMinutes': 0,
                  'isGlobalFreq': 1,
                  'coolingDown': isCooling,
                  'nextAvailableTime': isCooling ? serverGlobalUntilMs : null,
                  'dayIcon': 'https://cdn.msx.com/popup_a.png',
                  'link': 'msxpro://app.com/popup-a',
                },
                <String, dynamic>{
                  'id': 12,
                  'page': 'home',
                  'sort': 2,
                  'contentMode': 2,
                  'isDarkMode': 0,
                  'isLogin': 2,
                  'freqType': 2,
                  'freqMinutes': 5,
                  'isGlobalFreq': 1,
                  'coolingDown': isCooling,
                  'nextAvailableTime': isCooling ? serverGlobalUntilMs : null,
                  'dayIcon': 'https://cdn.msx.com/popup_b.png',
                  'link': 'msxpro://app.com/popup-b',
                },
              ],
            };
          }
          return const <dynamic>[];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async {
          if (path == MSXResourcePlacementRepository.popupRecordPath &&
              data != null &&
              data['popupId'] is int) {
            reportedPopupIds.add(data['popupId'] as int);
            serverGlobalUntilMs = currentNow + minuteMs;
          }
          return <String, dynamic>{'code': 200};
        },
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => true,
        userInfoProvider: () => MSXUserInfoModel()..userId = 8866,
      );
      final router = MSXResourceRouter(
        internalHandler: (String uri) async {
          shownSequence.add(uri);
          return true;
        },
      );
      final coordinator = MSXResourcePopupCoordinator(
        hasBlockingSystemModal: () => false,
      );

      Widget buildHost({required bool isTabActive}) {
        return MaterialApp(
          home: Scaffold(
            body: MSXResourceTabHost(
              page: MSXResourcePage.home,
              isTabActive: isTabActive,
              isRouteVisible: true,
              repository: repository,
              displayStore: displayStore,
              userSegmentService: segmentService,
              router: router,
              popupCoordinator: coordinator,
              nowMs: () => currentNow,
              languageOverride: 'en',
              isDarkOverride: false,
              imageProviderBuilder: _testImageProvider,
              initialPopupSettleDelay: Duration.zero,
              child: const SizedBox.expand(),
            ),
          ),
        );
      }

      final posterTap =
          find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap'));

      Future<void> showOnce({
        required int advanceSeconds,
        required bool expectShown,
      }) async {
        currentNow += advanceSeconds * 1000;
        repository.invalidateCache();
        await tester.pumpWidget(buildHost(isTabActive: false));
        await tester.pump();
        await tester.pumpWidget(buildHost(isTabActive: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        if (!expectShown) {
          expect(posterTap, findsNothing);
          return;
        }
        expect(posterTap, findsOneWidget);
        await tester.tap(posterTap);
        await tester.pumpAndSettle();
      }

      // 第 1 次（0s）：展示 A(id=16, everyEnter)，对齐 RN 不调用 popups/record；
      // 模拟此时另一入口或服务端刚触发 60s 全局冷却，使后续窗口内拉取真实带回 coolingDown=true 与 nextAvailableTime 回填
      await tester.pumpWidget(buildHost(isTabActive: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(posterTap, findsOneWidget);
      await tester.tap(posterTap);
      await tester.pumpAndSettle();
      expect(reportedPopupIds, isEmpty);
      serverGlobalUntilMs = currentNow + minuteMs;

      // 冷却窗口内（+30s < 60s）：拉取到服务端回填的 coolingDown=true, nextAvailableTime=t+60s，
      // 窗口内被全局频控拦截不弹出，且 syncServerCooldownToDisplayState 不得污染未展示过的 B(freqMinutes=5)
      await showOnce(advanceSeconds: 30, expectShown: false);
      expect(reportedPopupIds, isEmpty);

      // 第 2 次（再 +31s，累计 +61s 出全局冷却窗口）：尽管 B 的单弹窗频控是 5 分钟，因未被全局回填污染，正常展示 B 并上报 12
      await showOnce(advanceSeconds: 31, expectShown: true);
      expect(reportedPopupIds, const <int>[12]);

      // 第 3 次（+61s 出全局冷却窗口）：新一轮开始，展示 A(id=16)，everyEnter 不新增上报
      await showOnce(advanceSeconds: 61, expectShown: true);
      expect(reportedPopupIds, const <int>[12]);

      // 第 4 次（再推进至 B 的 5 分钟单弹窗冷却结束 +240s）：展示 B(id=12)，再次上报 12
      await showOnce(advanceSeconds: 240, expectShown: true);
      expect(reportedPopupIds, const <int>[12, 12]);

      // 验证完整两轮严格按 A -> B -> A -> B 交替展示
      expect(
        shownSequence,
        const <String>[
          'msxpro://app.com/popup-a',
          'msxpro://app.com/popup-b',
          'msxpro://app.com/popup-a',
          'msxpro://app.com/popup-b',
        ],
      );
    });
  });
}
