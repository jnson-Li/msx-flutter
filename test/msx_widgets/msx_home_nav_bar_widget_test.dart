import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

void main() {
  test('底部 Tab Lottie 资源路径按主题与选中态拼接，且五个 Tab 资源均存在', () {
    expect(msxTabLottiePath('msx', isDark: true, isActive: true), 'assets/lottie/msx_tab_msx_dark_hover.json');
    expect(msxTabLottiePath('wallet', isDark: false, isActive: false), 'assets/lottie/msx_tab_wallet_light_normal.json');
    for (final key in ['msx', 'market', 'trade', 'wallet', 'assets']) {
      for (final dark in [true, false]) {
        for (final active in [true, false]) {
          final path = msxTabLottiePath(key, isDark: dark, isActive: active);
          expect(File(path).existsSync(), isTrue, reason: path);
        }
      }
    }
  });

  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('五个 Tab 在左右安全区变化时仍按全宽均分，底部间距及上探点击保持不变', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final tappedIndices = <int>[];
    final tabs = List.generate(
      5,
      (index) => MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
        label: 'Tab $index',
        iconSize: index == 2 ? kMSXMainTradeIconSize : 24,
      ),
    );

    // 侧边状态区不压缩底部导航项，左右或双侧 inset 变化后仍按窗口均分；
    // padding.bottom 为零时仍保留 viewPadding 的底部留白。
    for (final padding in const [
      EdgeInsets.only(right: 80, bottom: 34),
      EdgeInsets.only(left: 60, bottom: 34),
      EdgeInsets.only(left: 20, right: 60),
      EdgeInsets.only(bottom: 34),
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            padding: padding,
            viewPadding: padding.copyWith(bottom: 34),
          ),
          child: Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: MSXHomeNavBarWidget(
              tabs: tabs,
              currentIndex: 0,
              onTap: tappedIndices.add,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final navRect = tester.getRect(find.byType(MSXHomeNavBarWidget));
      final tabWidth = navRect.width / 5;
      expect(navRect.left, 0);
      expect(navRect.width, 400);
      expect(navRect.height, 52 + 34);
      for (var index = 0; index < 5; index++) {
        final tab = find.byType(MSXHomeTabWidget).at(index);
        final rect = tester.getRect(tab);
        expect(rect.width, closeTo(tabWidth, 0.001));
        expect(rect.left, closeTo(navRect.left + index * tabWidth, 0.001));
        expect(rect.bottom, navRect.bottom - 34 - 4);
        await tester.tap(tab);
        await tester.pump();
        expect(tappedIndices.last, index);
      }

      final tradeRect = tester.getRect(find.byType(MSXHomeTabWidget).at(2));
      expect(tradeRect.top, navRect.top - kMSXMainTradeOverflow);
      await tester.tapAt(Offset(tradeRect.center.dx, navRect.top - 1));
      await tester.pump();
      expect(tappedIndices.last, 2);
      expect(tester.takeException(), isNull);
    }
    expect(
      tappedIndices,
      List.generate(4, (_) => [0, 1, 2, 3, 4, 2])
          .expand((indices) => indices)
          .toList(),
    );
  });

  testWidgets('导航栏仅占标准高度，Trade 上探区域仍可点击', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selectedIndex = -1;
    var bodyTapCount = 0;

    final tabs = List.generate(
      5,
      (index) => MSXNavItemData(
        path: index == 2
            ? MsximageAsset.assetSvgMsxIconsNavTabTradeInactive
            : MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
        activePath: index == 2
            ? MsximageAsset.assetSvgMsxIconsNavTabTradeActive
            : MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
        label: 'Tab $index',
        iconSize: index == 2 ? kMSXMainTradeIconSize : 24,
      ),
    );

    // 模拟带 Home Indicator 的设备，验证安全区仍计入导航栏，同时 Trade
    // 图标上探的 3px 不再挤占正文，并能在导航栏边界外响应点击。
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          padding: EdgeInsets.only(bottom: 34),
          viewPadding: EdgeInsets.only(bottom: 34),
        ),
        child: Scaffold(
          body: GestureDetector(
            key: const ValueKey('main-body'),
            behavior: HitTestBehavior.opaque,
            onTap: () => bodyTapCount++,
          ),
          bottomNavigationBar: MSXHomeNavBarWidget(
            tabs: tabs,
            currentIndex: 0,
            loginRequiredTabIndex: 99,
            onTap: (index) => selectedIndex = index,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final nav = find.byType(MSXHomeNavBarWidget);
    final navRect = tester.getRect(nav);
    final bodyRect = tester.getRect(find.byKey(const ValueKey('main-body')));
    final tradeRect = tester.getRect(find.byType(MSXHomeTabWidget).at(2));

    expect(navRect.height, 52 + 34);
    expect(bodyRect.bottom, navRect.top);
    // 交易图标按 34×34 展示，上探高度由 kMSXMainTradeOverflow 约定
    expect(tradeRect.top, navRect.top - kMSXMainTradeOverflow);

    await tester.tapAt(Offset(tradeRect.center.dx, navRect.top - 1));
    await tester.pump();
    expect(selectedIndex, 2);

    // 上探区域只有实际 Trade 图标拦截点击，两侧仍由页面内容正常响应。
    await tester.tapAt(Offset(20, navRect.top - 1));
    await tester.pump();
    expect(bodyTapCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('主页底部第4个Tab由资讯替换为钱包（XCard入口），未登录拦截跳转登录，登录后可正常切入',
      (tester) async {
    var isLoggedIn = false;
    var loginRedirectCount = 0;
    final tappedIndices = <int>[];
    late List<MSXNavItemData> builtTabs;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(
          builder: (context) {
            builtTabs = buildMSXMainNavTabs(context);
            return Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: MSXHomeNavBarWidget(
                tabs: builtTabs,
                currentIndex: 0,
                loginRequiredTabIndices: kMSXMainLoginRequiredTabIndices,
                isLoggedIn: () => isLoggedIn,
                onLoginRequired: () => loginRedirectCount++,
                onTap: tappedIndices.add,
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 验证底部5个Tab配置：第4个Tab已替换为钱包（使用 wallet.svg），不再展示“资讯”
    expect(builtTabs, hasLength(5));
    // 交易 Tab 图标 34×34，其余 4 个 Tab 为 24×24
    expect(builtTabs[kMSXMainTradeTabIndex].iconSize, 34);
    expect(builtTabs[kMSXMainTradeTabIndex].iconSize, kMSXMainTradeIconSize);
    for (final index in [0, 1, 3, 4]) {
      expect(builtTabs[index].iconSize, 24, reason: 'tab $index');
    }
    // 即使在中文语言环境下，第4个Tab文案也固定为英文 Xcard
    expect(builtTabs[kMSXMainXcardTabIndex].label, 'Xcard');
    expect(
      builtTabs[kMSXMainXcardTabIndex].path,
      ImagesIconAsset.assetSvgWallet,
    );
    expect(
      builtTabs[kMSXMainXcardTabIndex].activePath,
      ImagesIconAsset.assetSvgWallet,
    );
    expect(find.text('Xcard'), findsOneWidget);
    expect(find.text('钱包'), findsNothing);
    expect(find.text('资讯'), findsNothing);
    expect(
      resolveMSXMainBottomTabTrackName(kMSXMainXcardTabIndex),
      MSXHomeBottomTabNames.wallet,
    );
    expect(resolveMSXMainAppTabEventType(kMSXMainXcardTabIndex), 'wallet');

    // 未登录态：点击公开 Tab（行情 index=1）正常切换；点击钱包(index=3)或资产(index=4)均拦截并触发登录回调
    await tester.tap(find.byType(MSXHomeTabWidget).at(1));
    await tester.pump();
    expect(tappedIndices, [1]);
    expect(loginRedirectCount, 0);

    await tester.tap(find.byType(MSXHomeTabWidget).at(kMSXMainXcardTabIndex));
    await tester.pump();
    expect(loginRedirectCount, 1);
    expect(tappedIndices, [1]);

    await tester.tap(find.byType(MSXHomeTabWidget).at(kMSXMainAssetsTabIndex));
    await tester.pump();
    expect(loginRedirectCount, 2);
    expect(tappedIndices, [1]);

    // 已登录态：再次点击钱包（XCard入口）Tab，正常切入并回调 index=3
    isLoggedIn = true;
    await tester.tap(find.byType(MSXHomeTabWidget).at(kMSXMainXcardTabIndex));
    await tester.pump();
    expect(loginRedirectCount, 2);
    expect(tappedIndices, [1, kMSXMainXcardTabIndex]);
  });
}
