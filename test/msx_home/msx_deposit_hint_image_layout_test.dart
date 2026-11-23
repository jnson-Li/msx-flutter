import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_assets_limit.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Lokalise.initMock();
  });

  setUp(() {
    Get.testMode = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      (_) async => null,
    );
  });

  tearDown(() {
    Get.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      null,
    );
  });

  test('充值图片可从资源包解码，三倍图与 121×112 展示比例一致', () async {
    final data = await rootBundle.load(MsximageAsset.assetPngMsxHomeDepositNow);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    ));
    addTearDown(codec.dispose);
    final frame = await codec.getNextFrame();
    addTearDown(frame.image.dispose);

    expect(frame.image.width, 121 * 3);
    expect(frame.image.height, 112 * 3);
  });

  for (final dark in [false, true]) {
    testWidgets(
        '首页充值提示在${dark ? '深' : '浅'}色下保持图片比例及内容顺序',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MSXAppTheme(
        theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
        child: MaterialApp(
          theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: MSXAssetsLimit(),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final subject = find.byType(MSXAssetsLimit);
      final l10n = Lt.of(tester.element(subject));
      final imageFinder = find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              MsximageAsset.assetPngMsxHomeDepositNow);
      expect(imageFinder, findsOneWidget);
      final image = tester.getRect(imageFinder);
      final title = tester.getRect(find.text(
        l10n.home_to_deposit_trade_hint,
      ));
      final button = find.descendant(
        of: subject,
        matching: find.byType(MSXCommonButton),
      );

      expect(image.size, const Size(121, 112));
      expect(image.center.dx, 187.5);
      expect(title.top - image.bottom, 12);
      expect(tester.getRect(button).top, greaterThanOrEqualTo(title.bottom));
      expect(
        find.text(l10n.home_deposit_now),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
