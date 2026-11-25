import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_selector.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mountSheet(
    WidgetTester tester, {
    MSXCorporateActionFilter initial = const MSXCorporateActionFilter(),
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    // 与设计稿一致的画布：宽 390；测试里没有底部安全区，所以弹层本体高 380（设计稿 414 含 34 的 Home 区）
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MSXCorporateActionFilterSheet(initial: initial),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  const eventKey = MSXCorporateActionFilterSheet.eventKey;
  const timeKey = MSXCorporateActionFilterSheet.timeKey;

  double sheetTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(MSXCorporateActionFilterSheet)).dy;

  /// 相对弹层顶部的 y，对应设计稿里弹层顶部为 0 的坐标
  double y(WidgetTester tester, Finder f) =>
      tester.getTopLeft(f).dy - sheetTop(tester);

  /// 取芯片自身的背景装饰（含描边）
  BoxDecoration chipBox(WidgetTester tester, Key key) {
    final boxes = find
        .descendant(of: find.byKey(key), matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => e.widget as DecoratedBox)
        .where((w) =>
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color != null);
    return boxes.first.decoration as BoxDecoration;
  }

  Finder badgeOf(Key key) => find.descendant(
        of: find.byKey(key),
        matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is MSXSelectorCheckPainter),
      );

  group('结构与尺寸（对照设计稿 9186:419501）', () {
    testWidgets('标题、分组与全部选项文案', (tester) async {
      await mountSheet(tester);
      expect(find.text('筛选'), findsOneWidget);
      expect(find.text('事件类型'), findsOneWidget);
      expect(find.text('时间范围'), findsOneWidget);
      for (final text in ['拆股', '合股', '派息', '近7天', '近30天', '近90天']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('全部'), findsNWidgets(2));
      expect(find.text('重置'), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
    });

    testWidgets('纵向位置逐项对齐设计稿', (tester) async {
      await mountSheet(tester);
      expect(tester.getSize(find.byType(MSXCorporateActionFilterSheet)).height,
          380);
      expect(y(tester, find.text('筛选')), 16);
      expect(y(tester, find.text('事件类型')), 58);
      expect(y(tester, find.byKey(eventKey(MSXCorporateActionEventFilter.all))),
          86);
      expect(
          y(tester,
              find.byKey(eventKey(MSXCorporateActionEventFilter.reverseSplit))),
          128);
      expect(y(tester, find.text('时间范围')), 192);
      expect(y(tester, find.byKey(timeKey(MSXCorporateActionTimeFilter.all))),
          220);
      expect(
          y(tester,
              find.byKey(timeKey(MSXCorporateActionTimeFilter.last30Days))),
          262);
      final reset = find.byKey(MSXCorporateActionFilterSheet.resetKey);
      expect(y(tester, reset), 324);
      expect(tester.getSize(reset).height, 40);
    });

    testWidgets('芯片高 34、两列等宽、列间距 8、左右边距 16', (tester) async {
      await mountSheet(tester);
      final all = tester
          .getRect(find.byKey(eventKey(MSXCorporateActionEventFilter.all)));
      final split = tester
          .getRect(find.byKey(eventKey(MSXCorporateActionEventFilter.split)));
      expect(all.height, 34);
      expect(all.left, 16);
      expect(all.width, closeTo((390 - 32 - 8) / 2, 0.01));
      expect(split.left - all.right, 8);
      expect(split.right, 390 - 16);
    });

    testWidgets('头部与字体：标题 18 中粗、分组标题 14 中粗、芯片 14 常规', (tester) async {
      await mountSheet(tester);
      final title = tester.widget<Text>(find.text('筛选'));
      expect(title.style?.fontSize, 18);
      expect(title.style?.fontWeight, FontWeight.w500);
      final group = tester.widget<Text>(find.text('事件类型'));
      expect(group.style?.fontSize, 14);
      expect(group.style?.fontWeight, FontWeight.w500);
      final chip = tester.widget<Text>(find.text('拆股'));
      expect(chip.style?.fontSize, 14);
      expect(chip.style?.fontWeight, FontWeight.w400);
      final close =
          tester.getRect(find.byKey(MSXCorporateActionFilterSheet.closeKey));
      expect(close.right, 390 - 16);
      expect(y(tester, find.byKey(MSXCorporateActionFilterSheet.closeKey)), 12);
    });

    testWidgets('底部按钮：重置在左、确认在右，等宽、间距 16', (tester) async {
      await mountSheet(tester);
      final reset =
          tester.getRect(find.byKey(MSXCorporateActionFilterSheet.resetKey));
      final confirm =
          tester.getRect(find.byKey(MSXCorporateActionFilterSheet.confirmKey));
      expect(reset.left, 16);
      expect(confirm.right, 390 - 16);
      expect(confirm.left - reset.right, 16);
      expect(reset.width, confirm.width);
      expect(reset.height, 40);
    });

    testWidgets('顶部圆角 12', (tester) async {
      await mountSheet(tester);
      final deco = tester
          .widget<DecoratedBox>(find
              .descendant(
                  of: find.byType(MSXCorporateActionFilterSheet),
                  matching: find.byType(DecoratedBox))
              .first)
          .decoration as BoxDecoration;
      expect(deco.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(12)));
    });
  });

  group('颜色（亮色 / 暗色，对照设计稿两个节点）', () {
    testWidgets('亮色：弹层 #FFFFFF，选中芯片 #F2F4F6 + 1px #0D0E0F 描边 + 角标',
        (tester) async {
      await mountSheet(tester);
      final light = MSXColors.light();
      final sheet = tester
          .widget<DecoratedBox>(find
              .descendant(
                  of: find.byType(MSXCorporateActionFilterSheet),
                  matching: find.byType(DecoratedBox))
              .first)
          .decoration as BoxDecoration;
      expect(sheet.color, light.layerModel);
      expect(sheet.color, const Color(0xFFFFFFFF));

      final selected =
          chipBox(tester, eventKey(MSXCorporateActionEventFilter.all));
      expect(selected.color, light.bgInput);
      expect(selected.color, const Color(0xFFF2F4F6));
      expect(selected.border?.top.color, light.borderInput);
      expect(selected.border?.top.color, const Color(0xFF0D0E0F));
      expect(selected.border?.top.width, 1);
      expect(selected.borderRadius, BorderRadius.circular(6));
      expect(
          badgeOf(eventKey(MSXCorporateActionEventFilter.all)), findsOneWidget);

      // 未选中：同底色、无描边、无角标
      final plain =
          chipBox(tester, eventKey(MSXCorporateActionEventFilter.split));
      expect(plain.color, const Color(0xFFF2F4F6));
      expect(plain.border, isNull);
      expect(
          badgeOf(eventKey(MSXCorporateActionEventFilter.split)), findsNothing);

      // 文字：分组标题与芯片 #0D0E0F
      expect(tester.widget<Text>(find.text('事件类型')).style?.color,
          const Color(0xFF0D0E0F));
      expect(tester.widget<Text>(find.text('拆股')).style?.color,
          const Color(0xFF0D0E0F));
    });

    testWidgets('暗色：弹层 #222429，芯片 #2B2E33 + 1px #F2F4F6 描边，文字 #F2F4F6',
        (tester) async {
      await mountSheet(tester, dark: true);
      final dark = MSXColors.dark();
      final sheet = tester
          .widget<DecoratedBox>(find
              .descendant(
                  of: find.byType(MSXCorporateActionFilterSheet),
                  matching: find.byType(DecoratedBox))
              .first)
          .decoration as BoxDecoration;
      expect(sheet.color, dark.layerModel);
      expect(sheet.color, const Color(0xFF222429));

      final selected =
          chipBox(tester, eventKey(MSXCorporateActionEventFilter.all));
      expect(selected.color, dark.bgInput);
      expect(selected.color, const Color(0xFF2B2E33));
      expect(selected.border?.top.color, dark.borderInput);
      expect(selected.border?.top.color, const Color(0xFFF2F4F6));
      final plain =
          chipBox(tester, eventKey(MSXCorporateActionEventFilter.split));
      expect(plain.color, const Color(0xFF2B2E33));
      expect(plain.border, isNull);
      expect(tester.widget<Text>(find.text('筛选')).style?.color,
          const Color(0xFFF2F4F6));
      expect(tester.widget<Text>(find.text('拆股')).style?.color,
          const Color(0xFFF2F4F6));
    });
  });
}
