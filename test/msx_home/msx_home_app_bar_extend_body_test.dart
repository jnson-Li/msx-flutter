import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      (_) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('sensors_analytics_flutter_plugin'),
      null,
    );
  });

  // 保留真实设备的 MediaQuery，仅覆盖场景所需的状态栏和字体缩放。
  Widget createSubject({
    EdgeInsets mediaQueryPadding = EdgeInsets.zero,
    Locale? locale,
    TextScaler textScaler = TextScaler.noScaling,
    bool dark = false,
  }) {
    return MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: mediaQueryPadding,
              textScaler: textScaler,
            ),
            child: const Scaffold(
              body: SingleChildScrollView(
                child: MSXHomeUnLoginTopView(),
              ),
            ),
          );
        }),
      ),
    );
  }

  testWidgets('未登录顶部礼盒图片固定从顶部8px开始布局，不因状态栏高度重复偏移', (tester) async {
    // 模拟带有状态栏高度 59 的设备
    await tester.pumpWidget(createSubject(
      mediaQueryPadding: const EdgeInsets.only(top: 59),
    ));
    await tester.pump();

    final imageFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/msxImage/msx_home_unlogin_gift_static.png',
    );
    expect(imageFinder, findsOneWidget);

    final viewTop = tester.getTopLeft(find.byType(MSXHomeUnLoginTopView)).dy;
    expect(tester.getTopLeft(imageFinder).dy - viewTop, 8.0);
  });

  testWidgets('未登录顶部高度由内容撑开且不使用叠层定位', (tester) async {
    await tester.pumpWidget(createSubject());
    await tester.pump();

    final viewFinder = find.byType(MSXHomeUnLoginTopView);
    final l10n = Lt.of(tester.element(viewFinder));
    final login = find.ancestor(
      of: find.text(l10n.partner_jc_login),
      matching: find.byType(InkWell),
    );
    expect(tester.getRect(viewFinder).bottom - tester.getRect(login).bottom, 16);
    expect(
      find.descendant(of: viewFinder, matching: find.byType(Stack)),
      findsNothing,
    );
    expect(
      find.descendant(of: viewFinder, matching: find.byType(Positioned)),
      findsNothing,
    );
  });

  // 在手机宽度及长文案下验证纵向排布，同时锁定原有双按钮的尺寸与间距。
  for (final scenario in [
    const _LayoutScenario(Locale('en'), 375, false),
    const _LayoutScenario(Locale('ja'), 360, true),
    const _LayoutScenario(Locale('zh', 'CN'), 430, false),
  ]) {
    testWidgets('未登录顶部 ${scenario.locale}/${scenario.width} 文案与双按钮不重叠', (tester) async {
      tester.view.physicalSize = Size(scenario.width, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createSubject(
        locale: scenario.locale,
        dark: scenario.dark,
        textScaler: const TextScaler.linear(1.3),
      ));
      await tester.pump();

      final context = tester.element(find.byType(MSXHomeUnLoginTopView));
      final l10n = Lt.of(context);
      final image = tester.getRect(find.byType(Image));
      final title = tester.getRect(
        find.text(l10n.home_your_crypto_journey_begins_here),
      );
      final subtitle = tester.getRect(
        find.text(l10n.home_sign_up_to_get, findRichText: true),
      );
      final login = tester.getRect(find.ancestor(
        of: find.text(l10n.partner_jc_login),
        matching: find.byType(InkWell),
      ));
      final register = tester.getRect(find.ancestor(
        of: find.text(l10n.jc_register),
        matching: find.byType(InkWell),
      ));

      expect(image.center.dx, scenario.width / 2);
      expect(title.top - image.bottom, 24);
      expect(subtitle.top - title.bottom, 8);
      expect(login.top - subtitle.bottom, 21);
      expect(login.width, 157);
      expect(register.width, 157);
      expect(register.left - login.right, 21);
      expect(register.top, login.top);
      expect(
        tester.getRect(find.byType(MSXHomeUnLoginTopView)).bottom,
        login.bottom + 16,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('首页卡片分发正常加载 MSXHomeUnLoginTopView', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        final card = MSXHomeCardWidget(
          card: MSXHomeCardModel(
            id: 'unlogin_gift',
            type: MSXHomeCardType.unLoginGift,
          ),
        );
        final result = card.build(context) as RepaintBoundary;
        expect(result.child, isA<MSXHomeUnLoginTopView>());
        return const SizedBox.shrink();
      }),
    ));
  });
}

// 使用项目当前语言版本支持的场景对象，组合本地化、手机宽度和主题。
class _LayoutScenario {
  const _LayoutScenario(this.locale, this.width, this.dark);

  final Locale locale;
  final double width;
  final bool dark;
}
