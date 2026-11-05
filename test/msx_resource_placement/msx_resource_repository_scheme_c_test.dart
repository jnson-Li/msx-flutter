import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';

void main() {
  group('MSXResourcePlacementRepository 方案 C 服务端时间与冷却字段透传及缓存回退测试', () {
    test(
        '成功拉取时透传 serverTimeMs、globalCoolingDown、globalNextAvailableTimeMs 与单弹窗冷却状态',
        () async {
      const int clientNowMs = 1776135948000;
      const int serverNowMs = 1776135945000;
      const int nextAvailableMs = 1776136005000;

      final repo = MSXResourcePlacementRepository(
        nowMs: () => clientNowMs,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{
              'serverTime': serverNowMs,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': true,
                'nextAvailableTime': nextAvailableMs,
              },
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 36,
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'freqType': 1,
                  'freqMinutes': 0,
                  'isGlobalFreq': 1,
                  'coolingDown': false,
                  'nextAvailableTime': null,
                  'contentMode': 2,
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/popup_36.png',
                    },
                  },
                },
                <String, dynamic>{
                  'id': 34,
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'freqType': 2,
                  'freqMinutes': 5,
                  'isGlobalFreq': 0,
                  'coolingDown': true,
                  'nextAvailableTime': 1776136245000,
                  'contentMode': 2,
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/popup_34.png',
                    },
                  },
                },
              ],
            };
          }
          return <Map<String, dynamic>>[];
        },
      );

      final bundle = await repo.fetchPageResources(MSXResourcePage.home);

      expect(bundle.fetchedAtMs, clientNowMs);
      expect(bundle.serverTimeMs, serverNowMs);
      expect(bundle.globalFrequencyMinutes, 1);
      expect(bundle.globalCoolingDown, isTrue);
      expect(bundle.globalNextAvailableTimeMs, nextAvailableMs);
      expect(bundle.popups.length, 2);

      final popup36 = bundle.popups.firstWhere((p) => p.id == '36');
      expect(popup36.coolingDown, isFalse);
      expect(popup36.nextAvailableTimeMs, isNull);
      expect(popup36.globalFrequency, isTrue);

      final popup34 = bundle.popups.firstWhere((p) => p.id == '34');
      expect(popup34.coolingDown, isTrue);
      expect(popup34.nextAvailableTimeMs, 1776136245000);
      expect(popup34.frequencyMinutes, 5);
      expect(popup34.globalFrequency, isFalse);
    });

    test('强刷 forceRefresh 接口异常时回退旧缓存中的方案 C 字段', () async {
      int currentNow = 1776135948000;
      bool shouldFailPopups = false;

      final repo = MSXResourcePlacementRepository(
        nowMs: () => currentNow,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            if (shouldFailPopups) {
              throw StateError('network failed');
            }
            return <String, dynamic>{
              'serverTime': 1776135945000,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': true,
                'nextAvailableTime': 1776136005000,
              },
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 36,
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'freqType': 1,
                  'isGlobalFreq': 1,
                  'coolingDown': false,
                  'contentMode': 2,
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/popup_36.png',
                    },
                  },
                },
              ],
            };
          }
          return <Map<String, dynamic>>[];
        },
      );

      final initial = await repo.fetchPageResources(MSXResourcePage.home);
      expect(initial.fetchedAtMs, 1776135948000);
      expect(initial.globalCoolingDown, isTrue);
      expect(initial.globalNextAvailableTimeMs, 1776136005000);
      expect(initial.serverTimeMs, 1776135945000);

      shouldFailPopups = true;
      currentNow += 45000;

      final fallback = await repo.fetchPageResources(
        MSXResourcePage.home,
        forceRefresh: true,
      );
      expect(fallback.popups.single.id, '36');
      expect(fallback.globalFrequencyMinutes, 1);
      expect(fallback.globalCoolingDown, isTrue);
      expect(fallback.globalNextAvailableTimeMs, 1776136005000);
      expect(fallback.serverTimeMs, 1776135945000);
      // 关键回归：弹窗接口失败降级到 fallbackCache 时，必须保留旧缓存的 fetchedAtMs（而非本次 currentNow），
      // 确保时钟差 (fetchedAtMs - serverTimeMs = +3000ms) 不被叠加 45s 缓存存活时长，在初始拉取满 61s 时准时解封展示
      expect(fallback.fetchedAtMs, initial.fetchedAtMs);
      expect(
        calibrateServerTimestampMs(
          targetServerTimeMs: fallback.globalNextAvailableTimeMs!,
          serverTimeMs: fallback.serverTimeMs,
          referenceClientTimeMs: fallback.fetchedAtMs,
        ),
        1776136008000,
      );

      final selectionAt61s = selectPopupForPage(
        popups: fallback.popups,
        page: MSXResourcePage.home,
        viewer: const MSXResourceViewer(isLoggedIn: true),
        state: const MSXResourceDisplayState(),
        globalFrequencyMinutes: fallback.globalFrequencyMinutes,
        nowMs: initial.fetchedAtMs + 61000,
        isDark: false,
        language: 'en',
        globalCoolingDown: fallback.globalCoolingDown,
        globalNextAvailableTimeMs: fallback.globalNextAvailableTimeMs,
        serverTimeMs: fallback.serverTimeMs,
        fetchedAtMs: fallback.fetchedAtMs,
      );
      expect(selectionAt61s.popup?.id, '36');
    });
  });
}
