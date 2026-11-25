import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_common/msx_asset_cache.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_action_icons.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';

class _FakeMMKVPreferences extends Fake implements MSXMMKVPreferences {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MSXHomeNavigationController controller;

  setUp(() async {
    await Lokalise.initMock();
    await MSXAssetCache.init();
    Get.reset();
    controller = Get.put(MSXHomeNavigationController());
  });

  tearDown(() {
    Get.reset();
    MSXAssetCache.reset();
  });

  Future<void> pumpNavBar(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mmkvPreferenceProvider.overrideWithValue(_FakeMMKVPreferences()),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            kGlobalRef = ref;
            return MSXInheritedAppThemeWidget(
              theme: MSXAppThemeData.light(),
              greenUpRedDown: true,
              changeTheme: (_) {},
              changeUpDownColors: (_) {},
              child: const MaterialApp(
                locale: Locale('zh', 'CN'),
                supportedLocales: MSXLocalizations.supported,
                localizationsDelegates: MSXLocalizations.localizationsDelegates,
                home: Scaffold(
                  appBar: MSXHomeNavigationBar(
                    currentModeType: MSXHomeModeSelectionType.exchange,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('首页右上角站内信入口按未读数量展示数字角标与 99+ 上限', (tester) async {
    await pumpNavBar(tester);
    expect(find.text('5'), findsNothing);
    expect(find.text('99+'), findsNothing);

    controller.haveUnReadNotify.value = 5;
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    controller.haveUnReadNotify.value = 120;
    await tester.pump();
    expect(find.text('99+'), findsOneWidget);

    controller.haveUnReadNotify.value = 0;
    await tester.pump();
    expect(find.text('99+'), findsNothing);
  });

  testWidgets('站内通知角标贴在铃铛右上角，个位为圆形，多位向左扩展', (tester) async {
    await pumpNavBar(tester);

    Finder badgeFor(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
        .first;

    controller.haveUnReadNotify.value = 1;
    await tester.pump();

    final bell = tester.getRect(find.byKey(MSXHomeNavigationNotifyIcon.iconKey));
    final singleDigitBadge = badgeFor('1');
    final singleDigitRect = tester.getRect(singleDigitBadge);
    final decoration =
        tester.widget<DecoratedBox>(singleDigitBadge).decoration as BoxDecoration;
    expect(singleDigitRect.size, const Size(14, 14));
    expect(singleDigitRect.topRight, bell.topRight + const Offset(6, -6));
    expect(decoration.color, const Color(0xFFEF4444));
    expect(decoration.borderRadius, BorderRadius.circular(7));
    expect(tester.widget<Text>(find.text('1')).style?.color, Colors.white);
    expect(tester.getCenter(find.text('1')), singleDigitRect.center);

    controller.haveUnReadNotify.value = 120;
    await tester.pump();

    final cappedRect = tester.getRect(badgeFor('99+'));
    expect(cappedRect.topRight, singleDigitRect.topRight);
    expect(cappedRect.height, singleDigitRect.height);
    expect(cappedRect.width, greaterThan(singleDigitRect.width));
  });
}
