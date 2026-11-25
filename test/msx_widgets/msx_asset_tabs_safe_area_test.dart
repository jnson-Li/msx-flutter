import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tab_controller.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget host({required ValueChanged<int> onSelected, bool assetTabs = true}) =>
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Builder(builder: (context) {
            final l10n = Lt.of(context);
            // 与资产入口相同的账户顺序，隔离账户请求和登录生命周期，保留真实标签控件。
            final titles = [
              l10n.wallet_overview,
              l10n.wallet_new_funding_account,
              l10n.wallet_rwa_spot_tab,
              l10n.wallet_rwa_contract_tab,
              l10n.wallet_crypto_spot_account,
              l10n.wallet_crypto_contract_account,
              l10n.wallet_pre_ipo_tab,
            ];
            return MSXJCTabController(
              duoSidebar: assetTabs,
              titles: titles,
              marginTop: 6,
              isShowLine: true,
              normalCallback: onSelected,
              callback: (_) {},
              tabPages: List.generate(
                  titles.length, (index) => Center(child: Text('body-$index'))),
            );
          })),
        ),
      );

  // 资产入口共用的真实账户容器：正文与标签必须使用同一安全边界，旋转后不重置账户。
  testWidgets('资产正文随外屏安全区左右切换并按可用宽度回退布局', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(onSelected: (_) {}));
    await tester.pumpAndSettle();
    final originalController = tester.widget<TabBarView>(find.byType(TabBarView)).controller;
    originalController!.animateTo(1);
    await tester.pumpAndSettle();
    for (final size in [
      const Size(390, 844),
      const Size(466, 678),
      const Size(669, 951),
      const Size(951, 669),
      const Size(550, 700),
      const Size(1200, 800),
    ]) {
      tester.view.physicalSize = size;
      for (final padding in [
        const FakeViewPadding(),
        const FakeViewPadding(right: 84),
        const FakeViewPadding(left: 84),
        const FakeViewPadding(left: 64, right: 84),
      ]) {
        tester.view.padding = padding;
        await tester.pumpAndSettle();
        final pages = tester.getRect(find.byType(TabBarView));
        final wide = size.width - padding.left - padding.right >= 840;
        if (wide) {
          expect(pages.left, greaterThan(padding.left));
        } else {
          expect(pages.left, padding.left);
        }
        expect(pages.right, size.width - padding.right);
        expect(tester.widget<TabBarView>(find.byType(TabBarView)).controller,
            same(originalController));
        expect(originalController.index, 1);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('外屏资产标签滚到末尾后Pre-IPO完整避让右侧且可点击', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selected = 0;
    for (final padding in [
      const FakeViewPadding(right: 84),
      const FakeViewPadding(left: 32, right: 64),
    ]) {
      tester.view.physicalSize = const Size(466, 840);
      tester.view.padding = padding;
      await tester.pumpWidget(host(onSelected: (value) => selected = value));
      await tester.pumpAndSettle();
      final tabBar = find.byType(TabBar);
      final viewport = tester.getRect(tabBar);
      expect(viewport.left, padding.left);
      expect(viewport.right, 466 - padding.right);
      await tester.drag(tabBar, const Offset(-1600, 0));
      await tester.pumpAndSettle();
      final lastTab =
          find.ancestor(of: find.text('Pre-IPO'), matching: find.byType(Tab));
      final rect = tester.getRect(lastTab);
      expect(rect.left, greaterThanOrEqualTo(viewport.left));
      expect(rect.right, lessThanOrEqualTo(viewport.right));
      await tester.tapAt(Offset(rect.right - 1, rect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 6);
      expect(find.text('body-6'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('普通屏幕标签保持原宽度高度和16边距，外屏切换不重置选择', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(onSelected: (_) {}));
    await tester.pumpAndSettle();
    final tabs = find.byType(TabBar);
    final original = tester.getRect(tabs);
    final bar = tester.widget<TabBar>(tabs);
    expect(original, const Rect.fromLTWH(0, 6, 390, 48));
    expect(bar.padding, const EdgeInsets.symmetric(horizontal: 16));
    bar.controller!.animateTo(6);
    await tester.pumpAndSettle();
    tester.view.padding = const FakeViewPadding(right: 84);
    await tester.pumpAndSettle();
    expect(tester.widget<TabBar>(tabs).controller!.index, 6);
    expect(tester.getRect(tabs).right, 306);
    tester.view.padding = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(tester.getRect(tabs), original);
    expect(tester.widget<TabBar>(tabs).controller!.index, 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('非资产页的公共标签栏保留既有布局', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(right: 84);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(assetTabs: false, onSelected: (_) {}));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TabBar)).right, 390);
    expect(tester.takeException(), isNull);
  });

  testWidgets('资产内屏侧栏长名称及大字号完整换行，折叠保留选中账户', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.reset);
    const labels = [
      '总览',
      'RWA合约账户',
      'Cryptocurrency futures account',
      'Pre-IPO'
    ];
    final scale = ValueNotifier<double>(1);
    addTearDown(scale.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: ValueListenableBuilder<double>(
          valueListenable: scale,
          builder: (context, value, _) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(value)),
            child: Scaffold(
                body: MSXJCTabController(
              duoSidebar: true,
              titles: labels,
              marginTop: 6,
              callback: (_) {},
              tabPages: List.generate(labels.length, (i) => Text('account-$i')),
            )),
          ),
        ),
      ),
    ));
    for (final value in [1.0, 1.5]) {
      scale.value = value;
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ListTile).first).width, 200 * value);
      for (final label in labels) {
        final paragraph =
            tester.renderObject<RenderParagraph>(find.text(label));
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        expect(paragraph.maxLines, isNull, reason: label);
        final tile = tester.getRect(find.ancestor(
            of: find.text(label), matching: find.byType(ListTile)));
        final text = tester.getRect(find.text(label));
        expect(text.top, greaterThanOrEqualTo(tile.top));
        expect(text.bottom, lessThanOrEqualTo(tile.bottom));
      }
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.text('Pre-IPO'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(466, 840);
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 3);
    expect(find.text('account-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
