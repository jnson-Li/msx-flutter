import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';

void main() {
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
        iconSize: index == 2 ? 44 : 24,
      ),
    );

    // 模拟带 Home Indicator 的设备，验证安全区仍计入导航栏，同时 Trade
    // 图标上探的 13px 不再挤占正文，并能在导航栏边界外响应点击。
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
    expect(tradeRect.top, navRect.top - 13);

    await tester.tapAt(Offset(tradeRect.center.dx, navRect.top - 6));
    await tester.pump();
    expect(selectedIndex, 2);

    // 上探区域只有实际 Trade 图标拦截点击，两侧仍由页面内容正常响应。
    await tester.tapAt(Offset(20, navRect.top - 6));
    await tester.pump();
    expect(bodyTapCount, 1);
    expect(tester.takeException(), isNull);
  });
}
