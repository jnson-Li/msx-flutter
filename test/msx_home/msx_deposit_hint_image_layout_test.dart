import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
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

  test('充值引导使用设计稿钱包插画', () async {
    final data = await rootBundle.load('assets/msxImage/msx_home_deposit_guide.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    ));
    addTearDown(codec.dispose);
    final frame = await codec.getNextFrame();
    addTearDown(frame.image.dispose);

    expect(frame.image.width, 1024);
    expect(frame.image.height, 768);
  });

  for (final dark in [false, true]) {
    testWidgets('首页充值提示在${dark ? '深' : '浅'}色下保持图片比例及内容顺序', (tester) async {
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
              'assets/msxImage/msx_home_deposit_guide.png');
      expect(imageFinder, findsOneWidget);
      final image = tester.getRect(imageFinder);
      final title = tester.getRect(find.text(
        l10n.home_to_deposit_trade_hint,
      ));
      final button = find.descendant(
        of: subject,
        matching: find.byType(MSXCommonButton),
      );

      expect(image.size, const Size(262, 153));
      expect(image.center.dx, 187.5);
      expect(image.top, 23);
      expect(title.top - image.bottom, 32);
      expect(tester.getRect(button).top - title.bottom, 16);
      expect(tester.getRect(button).height, 48);
      expect(tester.getRect(button).left, 16);
      expect(tester.getRect(button).right, 359);
      expect(
        find.text(l10n.wallet_recharge),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
