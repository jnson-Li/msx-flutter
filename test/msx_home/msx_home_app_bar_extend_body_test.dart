import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_home_view.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:pull_to_refresh/src/internals/slivers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';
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

  testWidgets('未登录顶部促销图从正文顶部开始，不因状态栏高度重复偏移', (tester) async {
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
              'assets/msxImage/msx_home_hero_figma_v2.png',
    );
    expect(imageFinder, findsOneWidget);

    final viewTop = tester.getTopLeft(find.byType(MSXHomeUnLoginTopView)).dy;
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('home_promo_artwork_viewport'))).dy - viewTop,
      0.0,
    );
  });

  testWidgets('未登录顶部高度由内容撑开且文案叠在主图阴影区', (tester) async {
    await tester.pumpWidget(createSubject());
    await tester.pump();

    final viewFinder = find.byType(MSXHomeUnLoginTopView);
    final l10n = Lt.of(tester.element(viewFinder));
    final login = find.ancestor(
      of: find.text(l10n.home_login_regiser),
      matching: find.byType(InkWell),
    );
    // 按钮底边与组件底边对齐，下方间距由后续行情区 top 提供。
    expect(
        tester.getRect(viewFinder).bottom - tester.getRect(login).bottom, 0);
    expect(
      find.ancestor(of: find.text(l10n.home_unlogin_promo_subtitle), matching: find.byType(Stack)),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: find.text(l10n.home_unlogin_promo_subtitle), matching: find.byType(Positioned)),
      findsOneWidget,
    );
  });

  // 在手机宽度及长文案下验证纵向排布，锁定单按钮全宽胶囊布局。
  for (final scenario in [
    const _LayoutScenario(Locale('en'), 375, false),
    const _LayoutScenario(Locale('ja'), 360, true),
    const _LayoutScenario(Locale('zh', 'CN'), 430, false),
  ]) {
    testWidgets('未登录顶部 ${scenario.locale}/${scenario.width} 文案与登录入口不重叠',
        (tester) async {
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
      final image = tester.getRect(find.byKey(const ValueKey('home_promo_artwork_viewport')));
      final subtitle = tester.getRect(
        find.text(l10n.home_unlogin_promo_subtitle),
      );
      final login = tester.getRect(find.ancestor(
        of: find.text(l10n.home_login_regiser),
        matching: find.byType(InkWell),
      ));

      expect(image.center.dx, scenario.width / 2);
      // 主图背景铺满正文宽度，内容高度与原先的主图区域保持一致。
      expect(image.width, scenario.width);
      expect(
        image.height,
        closeTo(
          (image.width - 48) / MSXHomeUnLoginTopView.promoImageAspectRatio + 8,
          1.0,
        ),
      );
      // 文案叠在主图倒影下沿：副标题底边距主图底为设计换算 inset。
      expect(subtitle.bottom, lessThan(image.bottom));
      expect(
        image.bottom - subtitle.bottom,
        closeTo(MSXHomeUnLoginTopView.promoCopyBottomInset, 1.0),
      );
      // 文案底到按钮仍为设计稿 gap 20（主图底到按钮 = 20 - inset）。
      expect(login.top, greaterThan(image.bottom));
      expect(
        login.top - image.bottom,
        closeTo(MSXHomeUnLoginTopView.promoImageToButtonGap, 0.1),
      );
      expect(
        login.top - subtitle.bottom,
        closeTo(
          MSXHomeUnLoginTopView.promoCopyBottomInset +
              MSXHomeUnLoginTopView.promoImageToButtonGap,
          1.0,
        ),
      );
      expect(login.height, closeTo(48, 0.1));
      expect(login.left, 16);
      expect(login.right, scenario.width - 16);
      expect(
        tester.getRect(find.byType(MSXHomeUnLoginTopView)).bottom,
        login.bottom,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final statusBarHeight in [44.0, 59.0]) {
    testWidgets('状态栏高度 $statusBarHeight 时文案和按钮对齐设计位置', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.dark(),
        child: MaterialApp(
          theme: MSXJCThemeData.dark,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXHomeUnLoginTopView(topInset: statusBarHeight + 44),
            ),
          ),
        ),
      ));
      await tester.pump();
      final l10n = Lt.of(tester.element(find.byType(MSXHomeUnLoginTopView)));
      final title = find.textContaining(MSXHomeUnLoginTopView.promoBonusAmount);
      final button = find.ancestor(
        of: find.text(l10n.home_login_regiser),
        matching: find.byType(InkWell),
      );
      expect(tester.getTopLeft(title).dy, closeTo(312 + statusBarHeight - 44, 2));
      expect(tester.getTopLeft(button).dy, closeTo(398 + statusBarHeight - 44, 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('沉浸式头图下拉刷新在导航下方绘制并触发刷新', (tester) async {
    final refresh = RefreshController();
    final scroll = ScrollController();
    final userDragging = ValueNotifier(false);
    addTearDown(userDragging.dispose);
    addTearDown(refresh.dispose);
    addTearDown(scroll.dispose);
    var refreshCount = 0;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(toolbarHeight: 56),
          body: Stack(children: [
            MSXHomeScrollingPromoBackground(
              scrollController: scroll,
              userDragging: userDragging,
              topInset: 100,
            ),
            NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.depth == 0) {
                  if (notification is ScrollStartNotification && notification.dragDetails != null) {
                    userDragging.value = true;
                  } else if (notification is ScrollUpdateNotification) {
                    userDragging.value = notification.dragDetails != null;
                  } else if (notification is ScrollEndNotification) {
                    userDragging.value = false;
                  }
                }
                return false;
              },
              child: SmartRefresher(
            controller: refresh,
            scrollController: scroll,
            header: const MSXHomeLogoRefreshHeader(offset: 100),
            onRefresh: () { refreshCount++; },
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: MSX_HomeListView(
                  cards: [MSXHomeCardModel(id: 'unlogin_gift', type: MSXHomeCardType.unLoginGift)],
                  promoTopInset: 100,
                  externalPromoBackground: true,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 1000)),
            ]),
          ),
          ),
          ]),
        ),
      ),
    ));
    await tester.pump();
    final image = find.byType(Image);
    final originalImageTop = tester.getTopLeft(image).dy;
    final gesture = await tester.startGesture(const Offset(200, 300));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 350));
    await tester.pump();
    expect(scroll.offset, lessThan(0));
    expect(tester.getTopLeft(find.byKey(const ValueKey('home_promo_artwork_viewport'))).dy, greaterThan(originalImageTop));
    expect(tester.getTopLeft(image).dy, closeTo(originalImageTop, 0.1));
    final sliver = tester.renderObject<RenderSliverRefresh>(find.byType(SliverRefresh));
    expect(sliver.paintOffsetY, 100);
    expect(sliver.geometry!.visible, isTrue);
    await gesture.up();
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(image).dy, closeTo(originalImageTop, 0.1), reason: '刷新回弹第 $i 帧');
    }
    expect(refreshCount, 1);
    final upward = await tester.startGesture(const Offset(200, 400));
    await upward.moveBy(const Offset(0, -40));
    await tester.pump();
    await upward.moveBy(const Offset(0, -120));
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
    expect(tester.getTopLeft(image).dy, closeTo(originalImageTop - scroll.offset, 0.1));
    await upward.up();
    await tester.pump();
    scroll.jumpTo(0);
    await tester.pump();
    refresh.refreshCompleted();
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(image).dy, closeTo(originalImageTop, 0.1), reason: '完成收起第 $i 帧');
    }
    scroll.jumpTo(120);
    await tester.pump();
    expect(tester.getTopLeft(image).dy, closeTo(originalImageTop - 120, 0.1));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('home_promo_artwork_viewport'))).dy,
      closeTo(originalImageTop - 120, 0.1),
    );
    scroll.jumpTo(0);
    await tester.pump();
    expect(tester.getTopLeft(image).dy, closeTo(originalImageTop, 0.1));
  });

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
