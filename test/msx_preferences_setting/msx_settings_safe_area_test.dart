import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_preferences_setting_main.dart';

// 挂载真实设置页，仅替换原生偏好读取及生命周期触发的缓存/网络操作。
class _OfflineSettingsPage extends MSXPreferencesSettingMain {
  const _OfflineSettingsPage();

  @override
  MSXPreferencesSettingMainState createState() => _OfflineSettingsState();
}

class _OfflineSettingsState extends MSXPreferencesSettingMainState {
  @override
  Future<String> loadLanguagePreference() async => 'zh_CN';

  @override
  Future<String> loadThemePreference() async => 'light';

  @override
  void onLifecycleEvent(LifecycleEvent event) {}
}

class _OfflineTimeZone extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {}
}

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });
  setUp(() {
    Get.put<MSXTimeZoneSettingController>(_OfflineTimeZone());
  });
  tearDown(() => Get.reset());

  Future<void> mount(WidgetTester tester, double width, EdgeInsets padding,
      {GoRouter? router}) async {
    await tester.binding.setSurfaceSize(Size(width, 900));
    Widget withInsets(BuildContext context, Widget? child) => MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900), padding: padding, viewPadding: padding),
          child: child!,
        );
    await tester.pumpWidget(ProviderScope(
      child: router == null
          ? MaterialApp(
              theme: ThemeData(fontFamily: 'Switzer'),
              navigatorObservers: [defaultLifecycleObserver],
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              builder: withInsets,
              home: const _OfflineSettingsPage(),
            )
          : MaterialApp.router(
              routerConfig: router,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              builder: withInsets,
            ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('设置正文及右侧选项避让Duo，普通iPhone不额外留白', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 375.0, 390.0, 430.0, 466.0]) {
      for (final padding in [
        const EdgeInsets.only(top: 24, bottom: 34),
        if (width == 320) const EdgeInsets.only(top: 20),
        if (width == 466) ...[
          const EdgeInsets.only(top: 24, right: 84, bottom: 34),
          const EdgeInsets.only(top: 24, left: 64, right: 20, bottom: 34),
        ],
      ]) {
        await mount(tester, width, padding);
        final scroll = find.byType(SingleChildScrollView);
        final rect = tester.getRect(scroll);
        expect(rect.left, padding.left);
        expect(rect.right, width - padding.right);
        final nested = MediaQuery.of(tester.element(scroll));
        expect(nested.padding.left, 0);
        expect(nested.padding.right, 0);
        expect(nested.padding.bottom, padding.bottom);
        for (final text in ['简体中文', '日间模式']) {
          final option = tester.getRect(find.text(text));
          expect(option.right, lessThanOrEqualTo(rect.right - 16 - 22));
          expect(option.left, greaterThanOrEqualTo(rect.left + 16));
        }
        final language = find
            .ancestor(of: find.text('语言'), matching: find.byType(InkWell))
            .first;
        expect(tester.getRect(language).right, rect.right);
        await tester.drag(scroll, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.getRect(scroll).right, rect.right);
        expect(tester.takeException(), isNull, reason: '$width $padding');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('避让后语言行仍可点击并返回设置页', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(observers: [
      defaultLifecycleObserver
    ], routes: [
      GoRoute(path: '/', builder: (_, __) => const _OfflineSettingsPage()),
      GoRoute(
          path: MSXRouterManifest.lanChange,
          builder: (_, __) =>
              const Scaffold(body: Text('language destination'))),
    ]);
    addTearDown(router.dispose);
    await mount(tester, 466, const EdgeInsets.only(right: 84), router: router);
    await tester.tap(find.text('语言'));
    await tester.pumpAndSettle();
    expect(find.text('language destination'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(_OfflineSettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
