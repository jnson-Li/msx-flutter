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
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

final Uint8List _kTransparentPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

ImageProvider _testImageProvider(String _) =>
    MemoryImage(_kTransparentPngBytes);

void main() {
  group('MSXResourceTabHost 方案 C 首页 AB 弹窗 1 分钟全局频控轮转集成测试', () {
    testWidgets('首页配置 AB 弹窗且全局频控 1 分钟：A 播完后 1 分钟内不弹，满 1 分钟后弹出 B 而非重播 A',
        (WidgetTester tester) async {
      int currentNow = 1710000000000;
      final reportedPopupIds = <int>[];
      final openedUrls = <String>[];

      final repository = MSXResourcePlacementRepository(
        nowMs: () => currentNow,
        baseHostProvider: () => 'test.msxzcun.click',
        getExecutor: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXResourcePlacementRepository.popupsPath) {
            return <String, dynamic>{
              'serverTime': currentNow,
              'globalConfig': <String, dynamic>{
                'configValue': 1,
                'status': 2,
                'coolingDown': false,
                'nextAvailableTime': null,
              },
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
                  'dayIcon': 'https://cdn.msx.com/popup_a.png',
                  'link': 'msxpro://app.com/popup-a',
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
          }
          return <String, dynamic>{'code': 200};
        },
      );

      final displayStore = MSXResourceDisplayStore(
        kvStore: MSXInMemoryResourceKeyValueStore(),
      );
      final segmentService = MSXResourceUserSegmentService(
        isLoginProvider: () => true,
        userInfoProvider: () => MSXUserInfoModel()..userId = 6688,
      );
      final router = MSXResourceRouter(
        internalHandler: (String uri) async {
          openedUrls.add(uri);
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

      // 1. t=0s 首次进入首页：弹出 A(id=14)，点击海报触发跳转并记录曝光
      await tester.pumpWidget(buildHost(isTabActive: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final posterTap =
          find.byKey(const ValueKey<String>('msx_resource_popup_poster_tap'));
      expect(posterTap, findsOneWidget);
      await tester.tap(posterTap);
      await tester.pumpAndSettle();

      expect(openedUrls, const <String>['msxpro://app.com/popup-a']);
      expect(reportedPopupIds, const <int>[14]);

      // 2. t=30s 切走再切回首页：处于 1 分钟全局频控冷却期内，不弹任何弹窗
      currentNow += 30 * 1000;
      await tester.pumpWidget(buildHost(isTabActive: false));
      await tester.pump();
      await tester.pumpWidget(buildHost(isTabActive: true));
      await tester.pumpAndSettle();
      expect(posterTap, findsNothing);
      expect(reportedPopupIds, const <int>[14]);

      // 3. t=61s（满 1 分钟后）再次切回首页：必须轮转弹出 B(id=15)，而非重复弹 A(id=14)
      currentNow += 31 * 1000;
      await tester.pumpWidget(buildHost(isTabActive: false));
      await tester.pump();
      await tester.pumpWidget(buildHost(isTabActive: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(posterTap, findsOneWidget);
      await tester.tap(posterTap);
      await tester.pumpAndSettle();

      expect(
        openedUrls,
        const <String>['msxpro://app.com/popup-a', 'msxpro://app.com/popup-b'],
      );
      expect(reportedPopupIds, const <int>[14, 15]);
    });
  });
}
