import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_summary.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

import 'personal_center_security_fixture.dart';

class _FakeCorporateActionRepository extends MSXCorporateActionRepository {
  @override
  Future<MSXCorporateActionSummary> getSummary() async =>
      MSXCorporateActionSummary.none;
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXUserCenterRepository.clearAppVersionCacheForTest();
    final previous = MSXAppInfoManager().appInfo;
    MSXAppInfoManager().appInfo = MSXAppInfo(
      versionName: '1.50.1',
      versionCode: '100',
      lang: 'zh_CN',
    );
    addTearDown(() {
      MSXAppInfoManager().appInfo = previous;
      MSXUserCenterRepository.clearAppVersionCacheForTest();
    });
  });

  group('MSXUserCenterRepository.getAppVersion 缓存行为', () {
    test('5 分钟内复用同语言同构建号缓存，过期或变更后重新请求', () async {
      var requestCount = 0;
      Future<dynamic> fakeGet(String path, Map<String, dynamic> query) async {
        requestCount++;
        return {'version': '1.51.0', 'build': 200};
      }

      final repo = MSXUserCenterRepository();
      final t0 = DateTime(2026, 11, 27, 12, 0);

      final first = await repo.getAppVersion(now: t0, requestGet: fakeGet);
      final second = await repo.getAppVersion(
        now: t0.add(const Duration(minutes: 4)),
        requestGet: fakeGet,
      );
      expect(first?.build, 200);
      expect(second?.build, 200);
      expect(requestCount, 1);

      // 超过 5 分钟 TTL 后失效并重新请求
      await repo.getAppVersion(
        now: t0.add(const Duration(minutes: 5)),
        requestGet: fakeGet,
      );
      expect(requestCount, 2);

      // 语言变化后缓存失效
      MSXAppInfoManager().appInfo = MSXAppInfo(
        versionName: '1.50.1',
        versionCode: '100',
        lang: 'en',
      );
      await repo.getAppVersion(
        now: t0.add(const Duration(minutes: 6)),
        requestGet: fakeGet,
      );
      expect(requestCount, 3);

      // forceRefresh 强制刷新
      await repo.getAppVersion(
        forceRefresh: true,
        now: t0.add(const Duration(minutes: 6)),
        requestGet: fakeGet,
      );
      expect(requestCount, 4);
    });

    test('并发调用 getAppVersion 合并为同一次在途请求', () async {
      var requestCount = 0;
      final completer = Completer<dynamic>();
      Future<dynamic> fakeGet(String path, Map<String, dynamic> query) {
        requestCount++;
        return completer.future;
      }

      final repo = MSXUserCenterRepository();
      final f1 = repo.getAppVersion(requestGet: fakeGet);
      final f2 = repo.getAppVersion(requestGet: fakeGet);
      expect(requestCount, 1);

      completer.complete({'version': '1.52.0', 'build': 300});
      final results = await Future.wait([f1, f2]);
      expect(results[0]?.build, 300);
      expect(results[1]?.build, 300);
    });
  });

  group('MSXPersonalCenterPage 第一阶段优化验证', () {
    Future<void> mountPage(WidgetTester tester) async {
      final securityFixture = PersonalCenterSecurityFixture();
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          navigatorObservers: [defaultLifecycleObserver],
          home: MSXPersonalCenterPage(
            securityState: securityFixture.state,
            corporateActionRepository: _FakeCorporateActionRepository(),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('命中高版本缓存时首帧直接展示新版本提示，未命中更新时展示当前版本号', (tester) async {
      // 注入首页预热的低版本缓存，不触发个人中心额外网络请求
      final repo = MSXUserCenterRepository();
      await repo.getAppVersion(
        requestGet: (_, __) async => {'version': '1.50.1', 'build': 50},
      );
      await mountPage(tester);
      expect(find.text('V1.50.1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      // 切换为高版本缓存，首帧直接展示新版本提示
      MSXUserCenterRepository.clearAppVersionCacheForTest();
      await repo.getAppVersion(
        requestGet: (_, __) async => {'version': '1.60.0', 'build': 200},
      );

      await mountPage(tester);
      final l10n = Lt.of(tester.element(find.byType(MSXPersonalCenterPage)));
      expect(find.text(l10n.new_version_tip), findsOneWidget);
      expect(find.text('V1.50.1'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('功能网格与徽标不再包裹 IntrinsicHeight / IntrinsicWidth', (tester) async {
      await MSXUserCenterRepository().getAppVersion(
        requestGet: (_, __) async => {'version': '1.50.1', 'build': 50},
      );
      await mountPage(tester);
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('personal_center_coin_deposit')),
          matching: find.byType(IntrinsicHeight),
        ),
        findsNothing,
      );
      expect(find.byType(IntrinsicWidth), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('登录后认证徽标按内容收缩，与安全等级徽标同在一行', (tester) async {
      const analytics = MethodChannel('sensors_analytics_flutter_plugin');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(analytics, (_) async => null);
      final previousUser = MSXUserInfoCase().getUserInfoCase;
      addTearDown(() {
        MSXUserInfoCase().setUserInfoCase = previousUser;
        messenger.setMockMethodCallHandler(analytics, null);
      });
      MSXUserInfoCase().setUserInfoCase =
          MSXUserInfoModel(token: 'fixture', userId: 88, userAccountLevel: 1);
      // 预热版本缓存，避免个人中心发起额外的版本请求
      await MSXUserCenterRepository().getAppVersion(
        requestGet: (_, __) async => {'version': '1.50.1', 'build': 50},
      );
      await mountPage(tester);

      final wrap = find.byType(Wrap);
      expect(wrap, findsOneWidget);
      final wrapBox = tester.renderObject<RenderBox>(wrap);
      final badges = <RenderBox>[];
      wrapBox.visitChildren((child) => badges.add(child as RenderBox));
      expect(badges, hasLength(2));
      // 认证徽标不应撑满整行
      expect(badges[0].size.width, lessThan(wrapBox.size.width / 2));
      // 两个徽标顶部对齐在同一行
      final firstTop = badges[0].localToGlobal(Offset.zero).dy;
      final secondTop = badges[1].localToGlobal(Offset.zero).dy;
      expect(secondTop, firstTop);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('手动检查更新跳过版本缓存，首页自动检查沿用缓存', () {
    expect(MSXCheckVersionUtils.shouldForceRefresh(MSXCheckVersionType.other),
        isTrue);
    expect(MSXCheckVersionUtils.shouldForceRefresh(MSXCheckVersionType.home),
        isFalse);
  });
}
