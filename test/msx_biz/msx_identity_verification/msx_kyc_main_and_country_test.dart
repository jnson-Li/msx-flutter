import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_country_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _wrapWidget(Widget child, {bool dark = false}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      navigatorObservers: [LifecycleObserver()],
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter.io/package_info_plus'),
            (_) async => <String, dynamic>{
                  'appName': 'MSX',
                  'packageName': 'com.msx.app',
                  'version': '1.0.0',
                  'buildNumber': '1',
                });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => '/tmp');
  });

  group('认证主页 UI 改造：下划线、绿点与审核时间文案', () {
    for (final dark in [false, true]) {
      testWidgets('${dark ? "深色" : "浅色"}模式下您需要提供与权益表均有 1px 下划线、绿点与审核时间文案',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final expectedLineColor =
            dark ? const Color(0xFF2B2E33) : const Color(0xFFEBEDF1);
        final colors = dark ? MSXColors.dark() : MSXColors.light();

        await tester.pumpWidget(_wrapWidget(
          Scaffold(body: MSXNotSubmitWidget(() {})),
          dark: dark,
        ));
        await tester.pumpAndSettle();

        expect(find.text('您需要提供'), findsOneWidget);
        expect(find.text('审核时间：2天内'), findsOneWidget);
        expect(find.byType(SvgPicture), findsNWidgets(12));

        final greenDots = tester
            .widgetList<Container>(find.byType(Container))
            .where(
              (c) =>
                  c.constraints?.maxWidth == 6 &&
                  c.constraints?.maxHeight == 6 &&
                  c.decoration is BoxDecoration &&
                  (c.decoration! as BoxDecoration).shape == BoxShape.circle &&
                  (c.decoration! as BoxDecoration).color == colors.textSuccess,
            );
        expect(greenDots.length, 2);

        final titleUnderline = tester
            .widgetList<Container>(find.byType(Container))
            .where((c) =>
                c.constraints?.maxHeight == 1 && c.color == expectedLineColor);
        expect(titleUnderline.length, 1);

        final table = tester.widget<Table>(find.byType(Table));
        final headerBorder = (table.children.first.decoration as BoxDecoration?)
            ?.border as Border?;
        expect(headerBorder?.bottom.width, 1);
        expect(headerBorder?.bottom.color, expectedLineColor);
      });
    }
  });

  group('国家选择底部弹窗', () {
    testWidgets('展示推荐（IP 所在地）与全部列表、支持搜索过滤及选中返回', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final cn = MSXCountry(id: 1, code: '86', name: '中国', shortName: 'CN');
      final gb = MSXCountry(id: 2, code: '44', name: '英国', shortName: 'GB');
      final jp = MSXCountry(id: 3, code: '81', name: '日本', shortName: 'JP');

      MSXCountry? picked;
      await tester.pumpWidget(_wrapWidget(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  picked = await showKycCountryPickerSheet(
                    context,
                    countries: [cn, gb, jp],
                    recommended: cn,
                    selected: gb,
                  );
                },
                child: const Text('选择国家'),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('选择国家'));
      await tester.pumpAndSettle();

      expect(find.text('推荐'), findsOneWidget);
      expect(find.text('IP 所在地'), findsOneWidget);
      expect(find.text('全部'), findsOneWidget);
      expect(find.text('中国'), findsOneWidget);
      expect(find.text('英国'), findsOneWidget);
      expect(find.text('日本'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '不存在的国家XYZ');
      await tester.pumpAndSettle();
      expect(find.text('暂无匹配结果'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'JP');
      await tester.pumpAndSettle();
      expect(find.text('日本'), findsOneWidget);
      expect(find.text('中国'), findsNothing);

      await tester.tap(find.text('日本'));
      await tester.pumpAndSettle();
      expect(picked?.id, 3);
    });

    for (final isDark in [false, true]) {
      testWidgets(
        '国家选择搜索框背景色在 ${isDark ? "dark 为 #2B2E33" : "light 为 #F2F4F6"}',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(_wrapWidget(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showKycCountryPickerSheet(
                        context,
                        countries: [
                          MSXCountry(
                            id: 1,
                            code: '86',
                            name: '中国',
                            shortName: 'CN',
                          ),
                        ],
                      );
                    },
                    child: const Text('选择国家'),
                  ),
                ),
              ),
            ),
            dark: isDark,
          ));
          await tester.pumpAndSettle();

          await tester.tap(find.text('选择国家'));
          await tester.pumpAndSettle();

          final searchBar = tester.widget<Container>(
            find.byKey(const ValueKey('kyc-country-search-bar')),
          );
          expect(
            (searchBar.decoration as BoxDecoration).color,
            isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6),
          );
        },
      );
    }
  });
}
