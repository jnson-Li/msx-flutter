import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_application_page.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';

import '../../msx_corporate_action/msx_corporate_action_fake_repository.dart';
import 'personal_center_security_fixture.dart';

class _PersonalCenterWithoutNetwork extends MSXPersonalCenterPage {
  // 个人中心进入时会请求 C-3 角标，统一注入不联网的假仓库
  _PersonalCenterWithoutNetwork({super.securityState})
      : super(
            corporateActionRepository:
                MSXCorporateActionFakeSummaryRepository());

  @override
  MSXPersonalCenterPageState createState() => _PersonalCenterState();
}

class _PersonalCenterState extends MSXPersonalCenterPageState {
  // 保留真实页面与导航生命周期，只隔离可见时无关的版本请求。
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
}

void main() {
  late PersonalCenterSecurityFixture security;

  setUp(() async {
    await Lokalise.initMock();
    security = PersonalCenterSecurityFixture();
    const analytics = MethodChannel('sensors_analytics_flutter_plugin');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(analytics, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(analytics, null));
  });

  for (final loggedIn in [false, true]) {
    testWidgets('X Card entry opens the public route, loggedIn=$loggedIn', (
      tester,
    ) async {
      final userInfo = MSXUserInfoCase();
      final previous = userInfo.getUserInfoCase;
      userInfo.setUserInfoCase =
          loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
      addTearDown(() => userInfo.setUserInfoCase = previous);

      final observer = LifecycleObserver();
      final applicationRoute =
          routers.routeConfiguration.routes.whereType<GoRoute>().singleWhere(
                (route) => route.path == MSXRouterManifest.xcardApplicationPath,
              );
      final router = GoRouter(
        initialLocation: MSXUserCenterRouters.personalCenterPath,
        observers: [observer],
        redirect: (_, state) =>
            MSXRedirectRouteHandler.handleInitialRoute(state.location),
        routes: [
          GoRoute(
            path: MSXUserCenterRouters.personalCenterPath,
            builder: (_, __) =>
                _PersonalCenterWithoutNetwork(securityState: security.state),
          ),
          applicationRoute,
        ],
      );
      addTearDown(router.dispose);
      addTearDown(observer.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp.router(
              routerConfig: router,
              locale: const Locale('en'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (loggedIn) {
        security.expectLoaded();
      } else {
        expect(security.requestedPaths, isEmpty);
      }
      final entry = find.text('Xcard');
      expect(entry, findsOneWidget);
      final icon = find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader is SvgAssetLoader &&
            (widget.bytesLoader as SvgAssetLoader).assetName ==
                'assets/images/personal_center/entry_xcard.svg',
      );
      expect(icon, findsOneWidget);
      expect(tester.getSize(icon), const Size(26, 26));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(router.location, MSXRouterManifest.xcardApplicationPath);
      expect(find.byType(MSXXCardApplicationPage), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Xcard'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
