import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_user_center/msx_widget/msx_security_center_tab_page.dart';

import 'support/anti_phishing_test_support.dart';

void main() {
  initAntiPhishingTestEnv();

  group('安全中心分组与防钓鱼码入口', () {
    test('入口项归属密码设置分组且排在双重身份认证之后', () {
      expect(MSXSecurityCenterMainItem.antiPhishingCode.group,
          MSXSecurityCenterMainGroup.passwordSettings);
      expect(
          MSXSecurityCenterMainGroup.twoFA
              .compareTo(MSXSecurityCenterMainGroup.passwordSettings),
          lessThan(0));
      expect(
          MSXSecurityCenterMainGroup.passwordSettings
              .compareTo(MSXSecurityCenterMainGroup.passwordAndLoginManagement),
          lessThan(0));
    });

    testWidgets('主账号展示密码设置分组与防钓鱼码状态，未设置点击过 2FA 跳转设置页', (tester) async {
      final http = FakeAntiPhishingHttp(antiFishingCode: null);
      addTearDown(http.dispose);
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok',
        userId: 101,
        userAccountLevel: 1,
      );
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      MSXFaBizType? pushed2FaBiz;
      String? pushedLocation;

      final router = GoRouter(
        initialLocation: '/tab',
        observers: [observer],
        routes: [
          GoRoute(
            path: '/tab',
            builder: (_, __) => Scaffold(
              body: MSXSecurityCenterTabPage(
                request: MSXRequest(),
                onRequest2Fa: (_, bizType, __) async {
                  pushed2FaBiz = bizType;
                  return 'res-from-tab';
                },
              ),
            ),
          ),
          GoRoute(
            path: MSXSecurityCenterRouters.antiPhishingEdit,
            builder: (_, state) {
              pushedLocation = state.location;
              return const Scaffold(body: Text('edit-dest'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(router));
      await tester.pumpAndSettle();

      expect(find.text('密码设置'), findsOneWidget);
      expect(find.text('防钓鱼码'), findsOneWidget);
      expect(find.text('未设置'), findsOneWidget);

      await tester.ensureVisible(find.text('防钓鱼码'));
      await tester.tap(find.text('防钓鱼码'));
      await tester.pumpAndSettle();

      expect(pushed2FaBiz, MSXFaBizType.setAntiPhishingCode);
      expect(pushedLocation, MSXSecurityCenterRouters.antiPhishingEdit);
      expect(find.text('edit-dest'), findsOneWidget);
    });

    testWidgets('已设置防钓鱼码展示查看，子账号不展示防钓鱼码入口', (tester) async {
      final http = FakeAntiPhishingHttp(antiFishingCode: 'MSX387');
      addTearDown(http.dispose);
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok',
        userId: 101,
        userAccountLevel: 1,
        antiFishingCode: 'MSX387',
      );
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      String? navigatedPath;

      final router = GoRouter(
        initialLocation: '/tab',
        observers: [observer],
        routes: [
          GoRoute(
            path: '/tab',
            builder: (_, __) => Scaffold(
              body: MSXSecurityCenterTabPage(request: MSXRequest()),
            ),
          ),
          GoRoute(
            path: MSXSecurityCenterRouters.antiPhishingManage,
            builder: (_, state) {
              navigatedPath = state.location;
              return const Scaffold(body: Text('manage-dest'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(router));
      await tester.pumpAndSettle();

      expect(find.text('查看'), findsOneWidget);
      await tester.ensureVisible(find.text('防钓鱼码'));
      await tester.tap(find.text('防钓鱼码'));
      await tester.pumpAndSettle();
      expect(navigatedPath, MSXSecurityCenterRouters.antiPhishingManage);
      expect(find.text('manage-dest'), findsOneWidget);

      // 切换为子账号：不展示密码设置分组与防钓鱼码入口
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok-sub',
        userId: 102,
        userAccountLevel: 2,
      );
      await tester.pumpWidget(wrapAntiPhishingApp(
        Scaffold(body: MSXSecurityCenterTabPage(request: MSXRequest())),
        observers: [observer],
      ));
      await tester.pumpAndSettle();
      expect(find.text('防钓鱼码'), findsNothing);
    });
  });
}
