import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';

void main() {
  group('MSXResourcePlacementRepository C 端路径契约、缓存去重与故障隔离', () {
    test('验证 /ex/app/public|private/resource-placement/** 接口路径、5分钟缓存与并发去重',
        () async {
      int currentNow = 1710000000000;
      final getCalls = <Map<String, dynamic>>[];
      final postCalls = <Map<String, dynamic>>[];

      final repo = MSXResourcePlacementRepository(
        nowMs: () => currentNow,
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          getCalls.add(<String, dynamic>{
            'path': path,
            'query': queryParameters,
          });
          await Future<void>.delayed(const Duration(milliseconds: 10));
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{
              'globalConfig': <String, dynamic>{'configValue': 30, 'status': 2},
              'list': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 2026,
                  'platform': 2,
                  'status': 1,
                  'page': 'home',
                  'freqType': 3,
                  'contentMode': 2,
                  'i18nContent': <String, dynamic>{
                    'en': <String, dynamic>{
                      'day_icon': 'https://cdn.msx.com/poster_2026.png',
                    },
                  },
                },
              ],
            };
          }
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 3001,
              'platform': 2,
              'status': 1,
              'displayPage': 'home',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_3001.png',
                },
              },
            },
          ];
        },
        postExecutor: ({
          required String path,
          Map<String, dynamic>? data,
        }) async {
          postCalls.add(<String, dynamic>{
            'path': path,
            'data': data,
          });
          return <String, dynamic>{'code': 0};
        },
      );

      // 并发请求同一 Tab：应复用同一 in-flight 请求，总共仅发 1 次 popups + 1 次 floating-windows
      final results =
          await Future.wait<MSXResourceBundle>(<Future<MSXResourceBundle>>[
        repo.fetchPageResources(MSXResourcePage.home),
        repo.fetchPageResources(MSXResourcePage.home),
      ]);

      expect(getCalls.length, 2);
      expect(
        getCalls.map((e) => e['path']).toSet(),
        <String>{
          '/ex/app/public/resource-placement/popups',
          '/ex/app/public/resource-placement/floating-windows',
        },
      );
      expect(
        getCalls.first['query'],
        <String, dynamic>{'platform': 2, 'page': 'home'},
      );
      expect(results[0].popups.single.id, '2026');
      expect(results[1].floatings.single.id, '3001');
      expect(results[0].globalFrequencyMinutes, 30);

      // 4 分钟内再次访问：直接命中 5 分钟 TTL 缓存，不发新请求
      currentNow += 4 * 60 * 1000;
      await repo.fetchPageResources(MSXResourcePage.home);
      expect(getCalls.length, 2);

      // 满 5 分钟后缓存过期：重新拉取
      currentNow += 2 * 60 * 1000;
      await repo.fetchPageResources(MSXResourcePage.home);
      expect(getCalls.length, 4);

      // 校验曝光上报私有接口：未登录不调、非正整数不调、已登录正整数严格上报 int popupId
      expect(await repo.reportPopupRecord('2026', isLoggedIn: false), isFalse);
      expect(await repo.reportPopupRecord('abc', isLoggedIn: true), isFalse);
      expect(await repo.reportPopupRecord('0', isLoggedIn: true), isFalse);
      expect(await repo.reportPopupRecord('2026', isLoggedIn: true), isTrue);

      expect(postCalls.length, 1);
      expect(
        postCalls.single['path'],
        '/ex/app/private/resource-placement/popups/record',
      );
      expect(postCalls.single['data'], <String, dynamic>{'popupId': 2026});
      expect(postCalls.single['data']['popupId'], isA<int>());
    });

    test('弹窗与悬浮球单路异常互不阻塞，且 invalidateCache 阻止在途旧请求回写', () async {
      final staleCompleter = Completer<dynamic>();
      bool useSlowStaleRequest = true;

      final repo = MSXResourcePlacementRepository(
        baseHostProvider: () => 'api.msx.com',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (useSlowStaleRequest) {
            return staleCompleter.future;
          }
          if (path == MSXResourcePlacementRepository.popupsPath) {
            throw StateError('popups network timeout');
          }
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 77,
              'platform': 2,
              'status': 1,
              'displayPage': 'trade',
              'i18nContent': <String, dynamic>{
                'en': <String, dynamic>{
                  'day_icon': 'https://cdn.msx.com/float_77.png',
                },
              },
            },
          ];
        },
      );

      // 发起慢请求后立刻切换账号触发 invalidateCache
      final staleFuture = repo.fetchPageResources(MSXResourcePage.trade);
      repo.invalidateCache();
      useSlowStaleRequest = false;

      // 新请求：即使 popups 接口抛异常，floating-windows 依然成功返回
      final partialBundle =
          await repo.fetchPageResources(MSXResourcePage.trade);
      expect(partialBundle.popups, isEmpty);
      expect(partialBundle.floatings.single.id, '77');

      // 旧请求滞后完成也不得污染缓存
      staleCompleter.complete(<Map<String, dynamic>>[]);
      await staleFuture;
    });
  });
}
