import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Lokalise.initMock();
  });

  setUp(() {
    MSXLoginRouters.hasInLoginPage = false;
    MSXAssetCache.reset();
    MSXAssetCache.setMockAssets(const [
      'assets/msxImage/msx_home_hero_figma_v2.png',
      'assets/msxImage/msx_home_hero_figma_v2_dark.png',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      (_) async => null,
    );
  });

  tearDown(() {
    MSXAssetCache.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      null,
    );
  });

  Widget buildSubject({
    required GoRouter router,
    bool dark = false,
  }) {
    return MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp.router(
        theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  Future<void> setPhoneSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('未登录促销区展示写死 \$150+ USDT 金额、副文案与单登录注册按钮', (tester) async {
    await setPhoneSurface(tester);
    final previousKey = Global.navigatorKey;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    addTearDown(() => Global.navigatorKey = previousKey);

    final router = GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(
            body: SingleChildScrollView(
              child: MSXHomeUnLoginTopView(),
            ),
          ),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => const Scaffold(
            body: Text('LoginPage'),
          ),
        ),
      ],
    );

    await tester.pumpWidget(buildSubject(router: router));
    await tester.pump();

    final l10n = Lt.of(tester.element(find.byType(MSXHomeUnLoginTopView)));
    expect(
      find.textContaining(MSXHomeUnLoginTopView.promoBonusAmount),
      findsOneWidget,
    );
    expect(MSXHomeUnLoginTopView.promoBonusAmount, '\$150+ USDT');
    expect(find.text(l10n.home_unlogin_promo_subtitle), findsOneWidget);
    expect(find.text(l10n.home_login_regiser), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MSXHomeUnLoginTopView),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );
    expect(find.text(l10n.partner_jc_login), findsNothing);
    expect(find.text(l10n.jc_register), findsNothing);
  });

  testWidgets('点击登录/注册默认进入登录页', (tester) async {
    await setPhoneSurface(tester);
    final previousKey = Global.navigatorKey;
    final navigatorKey = GlobalKey<NavigatorState>();
    Global.navigatorKey = navigatorKey;
    addTearDown(() => Global.navigatorKey = previousKey);

    final router = GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(
            body: SingleChildScrollView(
              child: MSXHomeUnLoginTopView(),
            ),
          ),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => const Scaffold(
            body: Text('LoginPage'),
          ),
        ),
      ],
    );

    await tester.pumpWidget(buildSubject(router: router));
    await tester.pump();

    final l10n = Lt.of(tester.element(find.byType(MSXHomeUnLoginTopView)));
    await tester.ensureVisible(find.text(l10n.home_login_regiser));
    await tester.tap(find.text(l10n.home_login_regiser));
    await tester.pumpAndSettle();

    expect(find.text('LoginPage'), findsOneWidget);
  });

  testWidgets('导航覆盖高度扩展媒体区域，按钮随之下移', (tester) async {
    await setPhoneSurface(tester);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
                body: SingleChildScrollView(
                    child: MSXHomeUnLoginTopView(topInset: 100)),
              )),
    ]);
    await tester.pumpWidget(buildSubject(router: router));
    await tester.pump();
    final viewport = tester
        .getSize(find.byKey(const ValueKey('home_promo_artwork_viewport')));
    expect(
        viewport.height,
        closeTo((390 - 48) / MSXHomeUnLoginTopView.promoImageAspectRatio + 108,
            0.1));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.cover);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('主图限制在促销区域内并使用对应主题资源：dark=$dark', (tester) async {
      await setPhoneSurface(tester);
      final previousAppInfo = MSXAppInfoManager().appInfo;
      MSXAppInfoManager().appInfo =
          MSXAppInfo(themeMode: dark ? 'dark' : 'light');
      addTearDown(() => MSXAppInfoManager().appInfo = previousAppInfo);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(
                  body: Padding(
                      padding: EdgeInsets.only(top: 100),
                      child: MSXHomeUnLoginTopView()),
                )),
      ]);
      await tester.pumpWidget(buildSubject(router: router, dark: dark));
      await tester.pump();
      final image = find.byType(Image);
      expect(image, findsOneWidget);
      expect(
          (tester.widget<Image>(image).image as AssetImage).assetName,
          dark
              ? 'assets/msxImage/msx_home_hero_figma_v2_dark.png'
              : 'assets/msxImage/msx_home_hero_figma_v2.png');
      final viewport =
          find.byKey(const ValueKey('home_promo_artwork_viewport'));
      expect(tester.getTopLeft(viewport).dy, 100);
      expect(find.descendant(of: viewport, matching: find.byType(DecoratedBox)),
          findsOneWidget);
      expect(tester.getRect(find.byType(MSXHomeUnLoginTopView)).top, 100);
      expect(tester.takeException(), isNull);
    });
  }
}
