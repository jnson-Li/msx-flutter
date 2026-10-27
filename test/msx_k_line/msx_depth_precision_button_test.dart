import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_depth_precision_button.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

void main() {
  /// 复刻盘口表头的真实布局：宽度充足的 Stack 中间放步进按钮，
  /// 左右两端分别是卖盘、买盘标题，用来校验按钮不会挤占标题位置。
  Widget host(Widget button) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 358,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned(left: 0, child: Text('Sell')),
                Positioned(child: button),
                const Positioned(right: 0, child: Text('Buy')),
              ],
            ),
          ),
        ),
      );

  Container boxOf(WidgetTester tester) => tester.widget<Container>(
        find.descendant(
          of: find.byType(MSXDepthPrecisionButton),
          matching: find.byType(Container),
        ),
      );

  testWidgets('按钮按内容宽度收缩，不会撑满整行盖住买卖标题', (tester) async {
    await tester.pumpWidget(host(
      const MSXDepthPrecisionButton(value: '0.0001'),
    ));

    final size = tester.getSize(find.byType(MSXDepthPrecisionButton));
    expect(size.width, MSXDepthPrecisionButton.buttonWidth);
    expect(size.height, MSXDepthPrecisionButton.buttonHeight);

    // 按钮居中且与两端标题不重叠，标题才能正常显示
    final button = tester.getRect(find.byType(MSXDepthPrecisionButton));
    expect(button.center.dx, closeTo(179, 0.01));
    expect(button.left, greaterThan(tester.getRect(find.text('Sell')).right));
    expect(button.right, lessThan(tester.getRect(find.text('Buy')).left));
  });

  testWidgets('步进位数变化时按钮宽度保持一致，避免表头抖动', (tester) async {
    await tester.pumpWidget(host(
      const MSXDepthPrecisionButton(value: '1'),
    ));
    final narrow = tester.getSize(find.byType(MSXDepthPrecisionButton));

    await tester.pumpWidget(host(
      const MSXDepthPrecisionButton(value: '0.00000001'),
    ));
    final wide = tester.getSize(find.byType(MSXDepthPrecisionButton));

    expect(narrow, wide);
  });

  testWidgets('还原设计稿样式：容器色底、细描边、4 圆角、12 号常规字', (tester) async {
    await tester.pumpWidget(host(
      const MSXDepthPrecisionButton(value: '0.0001'),
    ));

    // 无主题包裹时取浅色主题，正对应设计稿的浅色态
    final colors = MSXColors.light();
    final decoration = boxOf(tester).decoration as BoxDecoration;
    expect(decoration.color, colors.container);
    expect(decoration.borderRadius,
        BorderRadius.circular(MSXDepthPrecisionButton.cornerRadius));
    expect(
      decoration.border,
      Border.all(
        width: MSXDepthPrecisionButton.borderWidth,
        color: colors.borderSubtle,
      ),
    );

    final text = tester.widget<Text>(find.text('0.0001'));
    expect(text.style?.fontSize, 12);
    expect(text.style?.fontWeight, FontWeight.w400);
    expect(text.style?.color, colors.textFirst);
    expect(text.textAlign, TextAlign.center);
  });

  testWidgets('点击按钮回调步进选择', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(host(
      MSXDepthPrecisionButton(value: '0.0001', onTap: () => tapped++),
    ));

    await tester.tap(find.byType(MSXDepthPrecisionButton));
    await tester.pumpAndSettle();

    expect(tapped, 1);
  });
}
