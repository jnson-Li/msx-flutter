import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'msx_xcard_main_tab_entry_test.dart' show TabEntryTestXCardRepository;

// 真实钱包页的空卡列表与卡种数据，只隔离网络/认证，不替换页面布局。
class _LayoutRepository extends TabEntryTestXCardRepository {
  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    cardTypeFetchCount++;
    return {
      'card_base_info': [
        {
          'cardTypeId': 'layout',
          'type': 'Physical',
          'organization': 'Visa',
          'country': 'SG',
          'cardPriceCurrency': 'USD'
        }
      ],
      'card_ext_info': [
        for (final card in MSXXCardActivationController.defaultCards)
          {
            'card_level': card['card_level'],
            'min_recharge_card': '10',
            'max_recharge_card': '10000',
            'recharge_card_rate': '0.015',
            'recharge_card_fix_rate': '0'
          }
      ],
    };
  }
}

Widget _host(
  Widget child, {
  bool showHeader = false,
  double scale = 1,
  double bottomBarHeight = 72,
}) =>
    MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Builder(
              builder: (context) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: Scaffold(
                      appBar: showHeader
                          ? const MSXJCAppBar(
                              title: 'XCard', backIconShow: false)
                          : null,
                      bottomNavigationBar: SizedBox(
                          key: const ValueKey('wallet-tabs'),
                          height: bottomBarHeight),
                      body: child,
                    ),
                  )),
        ));

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });
  tearDown(Get.reset);

  testWidgets('Duo 横向未绑卡单列居中，首屏完整显示手续费和绑定按钮', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(951, 669);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final repo = _LayoutRepository();
    Get.put(MSXXCardActivationController(
        repository: repo, authInfoFetcher: () async => null));
    final controller =
        MSXXcardController(repository: repo, isLoggedIn: () => true);
    // 复现内屏横向窗口及主导航的 52 高度与 34 底部安全区。
    await tester.pumpWidget(_host(
        MSXXcardMainPage(controller: controller, showBackIcon: false),
        bottomBarHeight: 86));
    await tester.pumpAndSettle();

    final activation = find.byType(MSXXCardActivationWidget);
    final l10n = Lt.of(tester.element(activation));
    final feeLabel = find.text(l10n.xcard_recharge_fee);
    final feeValue = find.text('1.50%');
    final feeViewport = tester.getRect(find
        .ancestor(of: feeLabel, matching: find.byType(SingleChildScrollView))
        .first);
    for (final fee in [feeLabel, feeValue]) {
      final rect = tester.getRect(fee);
      expect(rect.top, greaterThanOrEqualTo(feeViewport.top));
      expect(rect.bottom, lessThanOrEqualTo(feeViewport.bottom));
      expect(fee.hitTestable(), findsOneWidget);
    }

    final bind = find.byKey(const Key('xcard_bind_bottom_btn'));
    final bindRect = tester.getRect(bind);
    expect(bindRect.top, greaterThan(feeViewport.bottom));
    final bottomBar = find.byKey(const ValueKey('wallet-tabs'));
    expect(bindRect.bottom, lessThan(tester.getTopLeft(bottomBar).dy));
    expect(bind.hitTestable(), findsOneWidget);

    final card = tester.getRect(find.byType(PageView));
    expect(card.height, closeTo(card.width * 216 / 343 * .85, .01));
    const safeCenter = (951 - 84) / 2;
    expect(card.center.dx, closeTo(safeCenter, .01));
    expect(bindRect.center.dx, closeTo(safeCenter, .01));
    expect(
        find.byKey(const Key('xcard_activation_introduction')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('真实钱包未绑卡内容在不对称安全区内居中，矮窗口可滚动且绑定固定', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.padding =
        const FakeViewPadding(top: 24, left: 64, right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final repo = _LayoutRepository();
    Get.put(MSXXCardActivationController(
        repository: repo, authInfoFetcher: () async => null));
    final controller =
        MSXXcardController(repository: repo, isLoggedIn: () => true);
    await tester.pumpWidget(
        _host(MSXXcardMainPage(controller: controller, showBackIcon: false)));
    await tester.pumpAndSettle();
    final activation = find.byType(MSXXCardActivationWidget);
    expect(activation, findsOneWidget);
    final card = tester.getRect(
        find.descendant(of: activation, matching: find.byType(PageView)));
    expect(card.width, lessThanOrEqualTo(420));
    expect(card.height, lessThanOrEqualTo(265));
    expect(card.left, greaterThanOrEqualTo(64));
    final t = Lt.of(tester.element(activation));
    expect(
        find.byKey(const Key('xcard_activation_introduction')), findsNothing);
    const safeCenter = (64 + 1100 - 84) / 2;
    expect(card.center.dx, closeTo(safeCenter, .01));
    for (final label in [
      t.xcard_country_currency,
      t.xcard_recharge_range,
      t.xcard_recharge_fee
    ]) {
      expect(find.text(label).hitTestable(), findsOneWidget);
      expect(tester.getRect(find.text(label)).left,
          greaterThanOrEqualTo(card.left));
    }
    final button =
        tester.getRect(find.byKey(const Key('xcard_bind_bottom_btn')));
    expect(find.byKey(const Key('xcard_bind_bottom_btn')).hitTestable(),
        findsOneWidget);
    expect(button.center.dx, closeTo(safeCenter, .01));
    expect(
        button.bottom,
        lessThan(
            tester.getTopLeft(find.byKey(const ValueKey('wallet-tabs'))).dy));
    // 较矮的内屏可滚动查看卡片参数，滚动不移动绑定按钮。
    tester.view.physicalSize = const Size(1100, 620);
    await tester.pumpAndSettle();
    final rechargeFee = find.text(t.xcard_recharge_fee);
    final bindFinder = find.byKey(const Key('xcard_bind_bottom_btn'));
    final shortBindRect = tester.getRect(bindFinder);
    await tester.ensureVisible(rechargeFee);
    await tester.pumpAndSettle();
    expect(rechargeFee.hitTestable(), findsOneWidget);
    expect(tester.getRect(rechargeFee).bottom, lessThan(shortBindRect.top));
    expect(tester.getRect(bindFinder), shortBindRect);
    expect(bindFinder.hitTestable(), findsOneWidget);
    expect(repo.cardListFetchCount, 1);
    expect(repo.cardTypeFetchCount, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('展开折叠保留已选卡种和轮播，窄屏短窗口参数可滚动且绑定保持可点击', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    addTearDown(tester.view.reset);
    final repo = _LayoutRepository();
    final controller = Get.put(MSXXCardActivationController(
        repository: repo, authInfoFetcher: () async => null));
    var binds = 0;
    final page = MSXXCardActivationWidget(
        controller: controller, onTapBind: () => binds++);
    await tester.pumpWidget(_host(page, showHeader: true));
    await tester.pumpAndSettle();
    final intro = find.byKey(const Key('xcard_activation_introduction'));
    expect(intro, findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(controller.selectedCardLevel.value, 'level_gold');
    final original = tester.state(find.byType(PageView));
    final requests = repo.cardTypeFetchCount;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    await tester.pumpAndSettle();
    expect(intro, findsNothing);
    expect(identical(tester.state(find.byType(PageView)), original), isTrue);
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page,
        closeTo(1, .001));
    expect(controller.selectedCardLevel.value, 'level_gold');
    await tester.tap(find.byKey(const Key('xcard_bind_bottom_btn')));
    await tester.pump();
    expect(binds, 1);
    // 短窗口与大字号仍能滚动看到最后一项参数，不依赖隐藏或删减说明。
    tester.view.physicalSize = const Size(390, 600);
    await tester.pumpWidget(_host(page, showHeader: true, scale: 1.5));
    await tester.pumpAndSettle();
    expect(intro, findsNothing);
    final fee = find.text(
        Lt.of(tester.element(find.byType(MSXXCardActivationWidget)))
            .xcard_recharge_fee);
    await tester.ensureVisible(fee);
    await tester.pumpAndSettle();
    expect(fee.hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('xcard_bind_bottom_btn')).hitTestable(),
        findsOneWidget);
    expect(controller.selectedCardLevel.value, 'level_gold');
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.padding = const FakeViewPadding();
    await tester.pumpWidget(_host(page, showHeader: true));
    await tester.pumpAndSettle();
    expect(intro, findsNothing);
    expect(identical(tester.state(find.byType(PageView)), original), isTrue);
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page,
        closeTo(1, .001));
    expect(repo.cardTypeFetchCount, requests);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
