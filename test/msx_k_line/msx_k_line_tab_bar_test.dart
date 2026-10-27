import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_tab_bar.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

void main() {
  /// 把标签栏放进宽度固定的可用空间，便于校验留白与间距的绝对坐标
  Widget host(Widget child) => MaterialApp(
        home: Scaffold(
          body: Align(alignment: Alignment.topLeft, child: child),
        ),
      );

  Finder itemAt(int index) => find.byType(MSX_TabItem).at(index);

  Material materialOf(WidgetTester tester, int index) =>
      tester.widget<Material>(
        find.descendant(of: itemAt(index), matching: find.byType(Material)),
      );

  TextStyle textStyleOf(WidgetTester tester, int index) => tester
      .widget<Text>(
          find.descendant(of: itemAt(index), matching: find.byType(Text)))
      .style!;

  testWidgets('选中标签填充组件容器色，未选中标签无底色', (tester) async {
    await tester.pumpWidget(host(MSXKLineTabBar(
      tabs: const ['Order Book', 'Trades'],
      onChanged: (_) {},
    )));
    await tester.pumpAndSettle();

    // 无主题包裹时取浅色主题，正对应设计稿的浅色态
    final colors = MSXColors.light();
    expect(colors.container, const Color(0xFFF2F4F6));
    expect(colors.textFirst, const Color(0xFF0D0E0F));
    expect(colors.textThird, const Color(0xFFA2A9B6));

    expect(materialOf(tester, 0).color, colors.container);
    expect(materialOf(tester, 1).color, Colors.transparent);

    expect(textStyleOf(tester, 0).color, colors.textFirst);
    expect(textStyleOf(tester, 1).color, colors.textThird);
  });

  testWidgets('标签文案统一使用 12 号常规字阶', (tester) async {
    await tester.pumpWidget(host(MSXKLineTabBar(
      tabs: const ['Order Book', 'Trades'],
      onChanged: (_) {},
    )));
    await tester.pumpAndSettle();

    for (final index in [0, 1]) {
      final style = textStyleOf(tester, index);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
    }
  });

  testWidgets('还原设计稿几何：标签高 28、胶囊圆角、间距 16、左侧留白 16', (tester) async {
    await tester.pumpWidget(host(MSXKLineTabBar(
      tabs: const ['Order Book', 'Trades'],
      onChanged: (_) {},
    )));
    await tester.pumpAndSettle();

    expect(tester.getSize(itemAt(0)).height, MSX_TabItem.tabHeight);
    expect(tester.getSize(itemAt(1)).height, MSX_TabItem.tabHeight);

    // 圆角取标签高度的一半，渲染为胶囊
    expect(
      materialOf(tester, 0).borderRadius,
      BorderRadius.circular(MSX_TabItem.tabHeight / 2),
    );

    expect(tester.getTopLeft(itemAt(0)).dx, 16);
    expect(
        tester.getTopLeft(itemAt(1)).dx - tester.getTopRight(itemAt(0)).dx, 16);

    // 吸顶区整体仍为 40，标签在其中垂直居中
    expect(tester.getSize(find.byType(MSXKLineTabBar)).height,
        MSXKLineTabBar.barHeight);
    expect(tester.getTopLeft(itemAt(0)).dy, MSXKLineTabBar.verticalPadding);
  });

  testWidgets('点击标签切换选中态并同步 TabController', (tester) async {
    final controller = TabController(length: 2, vsync: const TestVSync());
    addTearDown(controller.dispose);

    await tester.pumpWidget(host(MSXKLineTabBar(
      controller: controller,
      tabs: const ['Order Book', 'Trades'],
      onChanged: (_) {},
    )));
    await tester.pumpAndSettle();

    await tester.tap(itemAt(1));
    await tester.pumpAndSettle();

    expect(controller.index, 1);
    final colors = MSXColors.light();
    expect(materialOf(tester, 1).color, colors.container);
    expect(materialOf(tester, 0).color, Colors.transparent);
    expect(textStyleOf(tester, 1).color, colors.textFirst);
    expect(textStyleOf(tester, 0).color, colors.textThird);
  });
}
