import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_action_icons.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MSXAppInfo? previousAppInfo;

  setUp(() {
    previousAppInfo = MSXAppInfoManager().appInfo;
    MSXAssetCache.reset();
  });

  tearDown(() {
    MSXAppInfoManager().appInfo = previousAppInfo;
    MSXAssetCache.reset();
  });

  group('首页右上角客服和通知图标', () {
    testWidgets('浅色模式使用浅色资源，并且不叠加主题色', (tester) async {
      await MSXAssetCache.init();
      await _pumpIcons(tester, dark: false);

      _expectIcon(
        tester,
        MSXHomeNavigationHelpIcon.iconKey,
        MsximageAsset.assetSvgMsxUserHelp,
      );
      _expectIcon(
        tester,
        MSXHomeNavigationNotifyIcon.iconKey,
        MsximageAsset.assetSvgMsxHomeNavigationNotify,
      );
    });

    testWidgets('深色模式使用已打包的深色资源，并且不叠加主题色', (tester) async {
      await MSXAssetCache.init();
      expect(
        MSXAssetCache.hasAsset(
          'assets/msxImage/msx_user_help_dark.svg',
        ),
        isTrue,
      );
      expect(
        MSXAssetCache.hasAsset(
          'assets/msxImage/msx_home_navigation_notify_dark.svg',
        ),
        isTrue,
      );

      await _pumpIcons(tester, dark: true);

      _expectIcon(
        tester,
        MSXHomeNavigationHelpIcon.iconKey,
        'assets/msxImage/msx_user_help_dark.svg',
      );
      _expectIcon(
        tester,
        MSXHomeNavigationNotifyIcon.iconKey,
        'assets/msxImage/msx_home_navigation_notify_dark.svg',
      );
    });

    testWidgets('深色资源不在清单中时回退浅色文件，避免图标加载失败', (tester) async {
      MSXAssetCache.setMockAssets(const [
        'assets/msxImage/msx_user_help.svg',
        'assets/msxImage/msx_home_navigation_notify.svg',
      ]);

      await _pumpIcons(tester, dark: true);

      _expectIcon(
        tester,
        MSXHomeNavigationHelpIcon.iconKey,
        MsximageAsset.assetSvgMsxUserHelp,
      );
      _expectIcon(
        tester,
        MSXHomeNavigationNotifyIcon.iconKey,
        MsximageAsset.assetSvgMsxHomeNavigationNotify,
      );
    });

    testWidgets('以 const 构造时，运行中切换主题后图标资源同步切换', (tester) async {
      await MSXAssetCache.init();
      Future<void> pumpWithTheme(bool dark) async {
        MSXAppInfoManager().appInfo = MSXAppInfo(
          themeMode: dark ? 'dark' : 'light',
        );
        await tester.pumpWidget(MaterialApp(
          home: MSXAppTheme(
            theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
            child: const Scaffold(
              body: Row(
                children: [
                  MSXHomeNavigationHelpIcon(),
                  MSXHomeNavigationNotifyIcon(),
                ],
              ),
            ),
          ),
        ));
        await tester.pump();
      }

      await pumpWithTheme(false);
      _expectIcon(tester, MSXHomeNavigationHelpIcon.iconKey,
          MsximageAsset.assetSvgMsxUserHelp);

      await pumpWithTheme(true);
      _expectIcon(tester, MSXHomeNavigationHelpIcon.iconKey,
          'assets/msxImage/msx_user_help_dark.svg');
      _expectIcon(tester, MSXHomeNavigationNotifyIcon.iconKey,
          'assets/msxImage/msx_home_navigation_notify_dark.svg');

      await pumpWithTheme(false);
      _expectIcon(tester, MSXHomeNavigationNotifyIcon.iconKey,
          MsximageAsset.assetSvgMsxHomeNavigationNotify);
    });

    test('浅色和深色 SVG 使用新图形，并分别使用深色和浅色填充', () async {
      await _expectIconFile(
        'assets/msxImage/msx_user_help.svg',
        fill: '#0D0E0F',
        pathPrefix: 'M12 3C15.5264',
      );
      await _expectIconFile(
        'assets/msxImage/msx_user_help_dark.svg',
        fill: '#F2F4F6',
        pathPrefix: 'M12 3C15.5264',
      );
      await _expectIconFile(
        'assets/msxImage/msx_home_navigation_notify.svg',
        fill: '#0D0E0F',
        pathPrefix: 'M14.75 20V22H9.25V20',
      );
      await _expectIconFile(
        'assets/msxImage/msx_home_navigation_notify_dark.svg',
        fill: '#F2F4F6',
        pathPrefix: 'M14.75 20V22H9.25V20',
      );
    });
  });
}

Future<void> _pumpIcons(WidgetTester tester, {required bool dark}) async {
  MSXAppInfoManager().appInfo = MSXAppInfo(
    themeMode: dark ? 'dark' : 'light',
  );
  await tester.pumpWidget(const MaterialApp(
    home: Scaffold(
      body: Row(
        children: [
          MSXHomeNavigationHelpIcon(),
          MSXHomeNavigationNotifyIcon(),
        ],
      ),
    ),
  ));
  await tester.pump();
}

void _expectIcon(WidgetTester tester, Key key, String assetName) {
  final svg = tester.widget<SvgPicture>(find.byKey(key));
  expect((svg.bytesLoader as SvgAssetLoader).assetName, assetName);
  expect(svg.colorFilter, isNull);
  expect(svg.width, 24);
  expect(svg.height, 24);
}

Future<void> _expectIconFile(
  String asset, {
  required String fill,
  required String pathPrefix,
}) async {
  final svg = await rootBundle.loadString(asset);
  expect(svg, contains('fill="$fill"'));
  expect(svg, contains(pathPrefix));
  expect(svg, isNot(contains('M20 17H22V19H2V17')));
  expect(svg, isNot(contains('M22 17.0022')));
}
