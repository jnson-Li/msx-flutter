import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';

void main() {
  group('首页弹窗 AB 全局频控 1 分钟轮转与方案 C 服务端冷却校准测试', () {
    const int baseNow = 1710000000000;
    const int minuteMs = 60 * 1000;

    MSXPopupResource buildHomePopup({
      required String id,
      required int sort,
      MSXPopupFrequencyType frequencyType = MSXPopupFrequencyType.everyEnter,
      int frequencyMinutes = 0,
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
        dayIcons: const <String, String>{
          'en': 'https://cdn.msx.com/poster.png',
        },
        nightIcons: const <String, String>{},
        titles: const <String, String>{},
        contents: const <String, String>{},
        buttonTexts: const <String, String>{},
        appUrl: 'msxpro://app.com/welfare-center',
      );
    }

    test('首页 AB 弹窗开启 1 分钟全局频控：A 播完后 1 分钟内静默，满 1 分钟后准确轮转播放 B 而非重复播 A', () {
      final popupA = buildHomePopup(
        id: 'A',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 1,
      );
      final popupB = buildHomePopup(
        id: 'B',
        sort: 2,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 1,
      );

      var state = MSXResourceDisplayState.empty;

      // 0s: 首次进入首页，命中 A(sort=1)
      final step0 = selectPopupForPage(
        popups: <MSXPopupResource>[popupA, popupB],
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: state,
        globalFrequencyMinutes: 1,
        nowMs: baseNow,
        isDark: false,
        language: 'en',
      );
      expect(step0.popup?.id, 'A');
      state = recordPopupShown(
        state: state,
        popup: step0.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: step0.cycleReset,
      );

      // 30s: 仍在 1 分钟全局频控冷却期内（即便期间经历空列表裁剪也不得丢失 A 已播记录）
      state = pruneDisplayStateForPage(
        state: state,
        page: MSXResourcePage.home,
        knownPagePopupIds: const <String>[],
      );
      expect(state.cycleShownIds['home'], const <String>['A']);

      final step30s = selectPopupForPage(
        popups: <MSXPopupResource>[popupA, popupB],
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: state,
        globalFrequencyMinutes: 1,
        nowMs: baseNow + 30 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(step30s.popup, isNull);

      // 61s: 1 分钟全局频控到期，必须轮转展示 B(sort=2)，禁止再次展示 A
      final step61s = selectPopupForPage(
        popups: <MSXPopupResource>[popupA, popupB],
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: state,
        globalFrequencyMinutes: 1,
        nowMs: baseNow + 61 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(step61s.popup?.id, 'B');
    });

    test('当 cycleShownIds 被部分裁剪导致队首恰为刚展示过的 A 时，防背靠背保护仍优先展示 B', () {
      final popupA = buildHomePopup(id: 'A', sort: 1);
      final popupB = buildHomePopup(id: 'B', sort: 2);

      // 模拟 A 刚展示完（lastShownPopupId='A'），但 cycleShownIds 中只残留了 B 或被清空
      const stateAfterPartialPrune = MSXResourceDisplayState(
        lastGlobalPopupAt: baseNow,
        lastShownPopupId: <String, String>{'home': 'A'},
        cycleShownIds: <String, List<String>>{},
      );

      final selectedAfter1Min = selectPopupForPage(
        popups: <MSXPopupResource>[popupA, popupB],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: stateAfterPartialPrune,
        globalFrequencyMinutes: 1,
        nowMs: baseNow + minuteMs,
        isDark: false,
        language: 'en',
      );

      expect(selectedAfter1Min.popup?.id, 'B');
    });

    test('方案 C 服务端 serverTime 与 nextAvailableTime 跨端冷却同步及时钟偏差校准', () {
      // 客户端本地时钟比服务端快 20 秒：clientNow = baseNow + 20s, serverTime = baseNow
      const int serverNow = baseNow;
      const int clientNow = baseNow + 20 * 1000;

      // 服务端告知：全局频控还剩 40 秒到期（serverNow + 40s），弹窗 A 单弹窗频控还剩 3 分钟到期（serverNow + 180s）
      final popupA = buildHomePopup(
        id: 'A',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 5,
        coolingDown: true,
        nextAvailableTimeMs: serverNow + 180 * 1000,
      );
      final popupB = buildHomePopup(
        id: 'B',
        sort: 2,
        frequencyType: MSXPopupFrequencyType.everyEnter,
        coolingDown: false,
      );

      final bundle = MSXResourceBundle(
        popups: <MSXPopupResource>[popupA, popupB],
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 1,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: serverNow + 40 * 1000,
        serverTimeMs: serverNow,
        fetchedAtMs: clientNow,
      );

      // 同步服务端冷却状态至本地状态（客户端校准后：全局冷却应在 clientNow + 40s 到期，A 单弹窗冷却在 clientNow + 180s 到期）
      final syncedState = syncServerCooldownToDisplayState(
        state: MSXResourceDisplayState.empty,
        bundle: bundle,
        clientNowMs: clientNow,
      );

      // 在 clientNow + 39s 时：全局冷却尚未到期，且队首 A 处于单弹窗冷却占位中，不展示任何弹窗
      final at39s = selectPopupForPage(
        popups: bundle.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: syncedState,
        globalFrequencyMinutes: bundle.globalFrequencyMinutes,
        nowMs: clientNow + 39 * 1000,
        isDark: false,
        language: 'en',
        globalCoolingDown: bundle.globalCoolingDown,
        globalNextAvailableTimeMs: bundle.globalNextAvailableTimeMs,
        serverTimeMs: bundle.serverTimeMs,
        fetchedAtMs: bundle.fetchedAtMs,
      );
      expect(at39s.popup, isNull);

      // 若 A 已在本轮展示过（cycleShownIds=['A']），则轮到 B：
      // 在 clientNow + 39s 时 B 仍受全局冷却（剩余 1s）拦截；在 clientNow + 41s 时全局冷却到期，B 正常展示！
      final stateWithAShown = syncedState.copyWith(
        cycleShownIds: const <String, List<String>>{
          'home': <String>['A'],
        },
        lastShownPopupId: const <String, String>{'home': 'A'},
      );

      final bBlockedAt39s = selectPopupForPage(
        popups: bundle.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: stateWithAShown,
        globalFrequencyMinutes: bundle.globalFrequencyMinutes,
        nowMs: clientNow + 39 * 1000,
        isDark: false,
        language: 'en',
        globalCoolingDown: bundle.globalCoolingDown,
        globalNextAvailableTimeMs: bundle.globalNextAvailableTimeMs,
        serverTimeMs: bundle.serverTimeMs,
        fetchedAtMs: bundle.fetchedAtMs,
      );
      expect(bBlockedAt39s.popup, isNull);

      final bAllowedAt41s = selectPopupForPage(
        popups: bundle.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: stateWithAShown,
        globalFrequencyMinutes: bundle.globalFrequencyMinutes,
        nowMs: clientNow + 41 * 1000,
        isDark: false,
        language: 'en',
        globalCoolingDown: bundle.globalCoolingDown,
        globalNextAvailableTimeMs: bundle.globalNextAvailableTimeMs,
        serverTimeMs: bundle.serverTimeMs,
        fetchedAtMs: bundle.fetchedAtMs,
      );
      expect(bAllowedAt41s.popup?.id, 'B');
    });

    test('真实验证测试环境已部署报文（含 startTime/endTime 与 serverTime 时钟偏差校准）', () {
      const rawDeployedPayload = <String, dynamic>{
        'list': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 14,
            'page': 'home',
            'sort': 1,
            'contentMode': 2,
            'isDarkMode': 0,
            'isLogin': 2,
            'freqType': 2,
            'freqMinutes': 1,
            'isGlobalFreq': 1,
            'coolingDown': false,
            'nextAvailableTime': null,
            'targetUserType': 1,
            'userSubType': '',
            'startTime': 1793859070000,
            'endTime': 1795190400000,
            'title': '',
            'content': '',
            'buttonName': '',
            'dayIcon':
                'https://msx-ex-backend-test.s3.ap-southeast-1.amazonaws.com/1/biz_app/common/1%20B-1793813511.png',
            'nightIcon': '',
            'link':
                'https://mngt-qa.msxzcun.click/app/operation-management/product/popup/config',
          },
          <String, dynamic>{
            'id': 15,
            'page': 'home',
            'sort': 2,
            'contentMode': 2,
            'isDarkMode': 0,
            'isLogin': 2,
            'freqType': 2,
            'freqMinutes': 1,
            'isGlobalFreq': 1,
            'coolingDown': false,
            'nextAvailableTime': null,
            'targetUserType': 1,
            'userSubType': '',
            'startTime': 1793859070000,
            'endTime': 1795795200000,
            'title': '',
            'content': '',
            'buttonName': '',
            'dayIcon':
                'https://msx-ex-backend-test.s3.ap-southeast-1.amazonaws.com/1/biz_app/common/1%20C-1793813556.png',
            'nightIcon': '',
            'link':
                'https://mngt-qa.msxzcun.click/app/operation-management/product/popup/config',
          },
        ],
        'globalConfig': <String, dynamic>{
          'configValue': 1,
          'status': 2,
          'coolingDown': false,
          'nextAvailableTime': null,
        },
        'serverTime': 1793859074765,
      };

      final popups = normalizePopupList(rawDeployedPayload);
      final serverTimeMs = resolveResourceServerTimeMs(rawDeployedPayload);
      final globalFreq = resolveGlobalFrequencyMinutes(rawDeployedPayload);
      expect(popups.length, 2);
      expect(serverTimeMs, 1793859074765);
      expect(globalFreq, 1);

      // 即使客户端本地时钟比服务端慢 5 分钟（少于 startTime），通过 serverTime 校准后依然正常命中有效期并按 14 -> 15 轮转
      const int slowClientNow = 1793859074765 - 5 * 60 * 1000;
      var state = const MSXResourceDisplayState();

      final first = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: false),
        state: state,
        globalFrequencyMinutes: globalFreq,
        nowMs: slowClientNow,
        isDark: false,
        language: 'cn',
        serverTimeMs: serverTimeMs,
        fetchedAtMs: slowClientNow,
      );
      expect(first.popup?.id, '14');
      state = recordPopupShown(
        state: first.nextState,
        popup: first.popup!,
        page: MSXResourcePage.home,
        nowMs: slowClientNow,
        cycleReset: first.cycleReset,
      );

      final secondAfter1Min = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: false),
        state: state,
        globalFrequencyMinutes: globalFreq,
        nowMs: slowClientNow + 61 * 1000,
        isDark: false,
        language: 'cn',
        serverTimeMs: serverTimeMs,
        fetchedAtMs: slowClientNow,
      );
      expect(secondAfter1Min.popup?.id, '15');
    });

    test(
        '仅返回 coolingDown=true 但无 nextAvailableTime 或缺失 fetchedAtMs 时不臆造冷却起点或永久拦截',
        () {
      const int nowMs = 1710000000000;
      const popupNoUntil = MSXPopupResource(
        id: 'A',
        name: 'Popup A',
        pages: <MSXResourcePage>[MSXResourcePage.home],
        startTimeMs: null,
        endTimeMs: null,
        sort: 1,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: <MSXResourceUserSubType>[],
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 10,
        globalFrequency: true,
        coolingDown: true,
        nextAvailableTimeMs: null,
        contentMode: MSXPopupContentMode.image,
        darkMode: false,
        dayIcons: <String, String>{'en': 'https://cdn.msx.com/a.png'},
        nightIcons: <String, String>{},
        titles: <String, String>{},
        contents: <String, String>{},
        buttonTexts: <String, String>{},
        appUrl: 'msxpro://app.com/futures/trade',
      );

      const bundleWithoutUntil = MSXResourceBundle(
        popups: <MSXPopupResource>[popupNoUntil],
        floatings: <MSXFloatingResource>[],
        globalFrequencyMinutes: 1,
        globalCoolingDown: true,
        globalNextAvailableTimeMs: null,
        serverTimeMs: nowMs,
        fetchedAtMs: nowMs,
      );

      final synced = syncServerCooldownToDisplayState(
        state: const MSXResourceDisplayState(),
        bundle: bundleWithoutUntil,
        clientNowMs: nowMs,
      );
      expect(synced.lastGlobalPopupAt, isNull);
      expect(synced.popupLastShownAt['A'], isNull);

      expect(
        isPopupCoolingDown(
          popupNoUntil,
          synced,
          nowMs,
          serverTimeMs: null,
          referenceClientTimeMs: null,
        ),
        isFalse,
      );
      expect(
        passesGlobalPopupFrequency(
          popup: popupNoUntil,
          state: synced,
          nowMs: nowMs,
          globalFrequencyMinutes: 1,
          globalCoolingDown: true,
          globalNextAvailableTimeMs: null,
          serverTimeMs: null,
          referenceClientTimeMs: null,
        ),
        isTrue,
      );
    });
  });
}
