import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'msx_corporate_action_fake_repository.dart';

void main() {
  setUp(() async {
    isolateCompanyLogoDirectory(addTearDown);
    await Lokalise.initMock();
  });

  Future<void> mountPage(
    WidgetTester tester, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
    bool empty = true,
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCorporateActionPage(
            repository: MSXCorporateActionFakeRepository(empty: empty)),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> openEnded(WidgetTester tester, {String label = '已结束'}) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  const ongoingEmpty = ValueKey('corporate_action_ongoing_empty');
  const endedEmpty = ValueKey('corporate_action_ended_empty');
  const description = '当您持有的美股发生拆股、合股或派息时，将在此展示进度与明细';

  group('进行中空状态', () {
    testWidgets('标题与描述，描述里写的是「美股」而不是「每股」', (tester) async {
      await mountPage(tester);
      expect(find.byKey(ongoingEmpty), findsOneWidget);
      expect(find.byKey(endedEmpty), findsNothing);
      expect(find.byType(MSXCorporateActionItemCard), findsNothing);
      expect(find.byType(MSXEmpty), findsOneWidget);
      expect(find.text('暂无进行中的公司行动'), findsOneWidget);
      expect(find.text(description), findsOneWidget);
      // 设计稿误写为「每股」，已按产品要求改为「美股」
      expect(find.textContaining('每股'), findsNothing);
    });

    testWidgets('尺寸与样式对齐设计稿：56 插画、14 中粗标题、12 次要色描述', (tester) async {
      await mountPage(tester);
      final light = MSXColors.light();
      final empty = tester.widget<MSXEmpty>(find.byType(MSXEmpty));
      expect(empty.size, MSXEmptySize.small);
      expect(empty.showButton, isFalse);

      final icon = tester.getSize(find.byKey(MSXEmpty.iconKey));
      expect(icon, const Size(56, 56));

      final title = tester.widget<Text>(find.byKey(MSXEmpty.titleKey));
      expect(title.style?.fontSize, 14);
      expect(title.style?.fontWeight, FontWeight.w500);
      expect(title.style?.color, light.textFirst);
      expect(title.style?.color, const Color(0xFF0D0E0F));
      expect(title.textAlign, TextAlign.center);

      final desc = tester.widget<Text>(find.byKey(MSXEmpty.descriptionKey));
      expect(desc.style?.fontSize, 12);
      expect(desc.style?.color, light.textSecond);
      expect(desc.style?.color, const Color(0xFF87909F));
      expect(desc.textAlign, TextAlign.center);
    });

    testWidgets('位置：距列表区顶部 80，左右各留 48，整体水平居中', (tester) async {
      await mountPage(tester);
      final tabsBottom = tester
          .getBottomLeft(find.byKey(const ValueKey('corporate_action_tabs')))
          .dy;
      // 插画顶部距 Tab 栏底部 = 80（栏本身含 0.5 分割线，允许 1 的误差）
      final iconTop = tester.getTopLeft(find.byKey(MSXEmpty.iconKey)).dy;
      expect(iconTop - tabsBottom, closeTo(80, 1));
      // 插画水平居中
      expect(
          tester.getCenter(find.byKey(MSXEmpty.iconKey)).dx, closeTo(400, 0.5));
      // 文案区左右至少各 48 的边距
      final descRect = tester.getRect(find.byKey(MSXEmpty.descriptionKey));
      expect(descRect.left, greaterThanOrEqualTo(48));
      expect(800 - descRect.right, greaterThanOrEqualTo(48));
      // 插画 56 + 间距 4 + 标题与描述（8 间距）
      final iconBottom = tester.getBottomLeft(find.byKey(MSXEmpty.iconKey)).dy;
      final titleTop = tester.getTopLeft(find.byKey(MSXEmpty.titleKey)).dy;
      expect(titleTop - iconBottom, closeTo(4, 0.01));
      final titleBottom =
          tester.getBottomLeft(find.byKey(MSXEmpty.titleKey)).dy;
      final descTop = tester.getTopLeft(find.byKey(MSXEmpty.descriptionKey)).dy;
      expect(descTop - titleBottom, closeTo(8, 0.01));
    });
  });

  group('已结束空状态', () {
    testWidgets('标题为「暂无已结束的公司行动」，描述与进行中一致', (tester) async {
      await mountPage(tester);
      await openEnded(tester);
      expect(find.byKey(endedEmpty), findsOneWidget);
      expect(find.byKey(ongoingEmpty), findsNothing);
      expect(find.text('暂无已结束的公司行动'), findsOneWidget);
      expect(find.text('暂无进行中的公司行动'), findsNothing);
      expect(find.text(description), findsOneWidget);
    });

    testWidgets('两个 Tab 来回切换，各自展示对应空状态', (tester) async {
      await mountPage(tester);
      await openEnded(tester);
      expect(find.byKey(endedEmpty), findsOneWidget);
      await tester.tap(find.text('进行中'));
      await tester.pumpAndSettle();
      expect(find.byKey(ongoingEmpty), findsOneWidget);
      expect(find.byKey(endedEmpty), findsNothing);
    });
  });

  group('亮暗色', () {
    testWidgets('暗色：标题 #F2F4F6，描述 #87909F', (tester) async {
      await mountPage(tester, dark: true);
      final dark = MSXColors.dark();
      final title = tester.widget<Text>(find.byKey(MSXEmpty.titleKey));
      expect(title.style?.color, dark.textFirst);
      expect(title.style?.color, const Color(0xFFF2F4F6));
      final desc = tester.widget<Text>(find.byKey(MSXEmpty.descriptionKey));
      expect(desc.style?.color, dark.textSecond);
      expect(desc.style?.color, const Color(0xFF87909F));
      await openEnded(tester);
      expect(find.text('暂无已结束的公司行动'), findsOneWidget);
    });
  });

  group('多语言', () {
    testWidgets('英文：两个 Tab 标题不同、描述相同且写的是 US stock', (tester) async {
      await mountPage(tester, locale: const Locale('en'));
      expect(find.text('No ongoing corporate actions'), findsOneWidget);
      const en =
          'When a US stock you hold has a split, reverse split, or dividend, its progress and details will appear here.';
      expect(find.text(en), findsOneWidget);
      await openEnded(tester, label: 'Ended');
      expect(find.text('No ended corporate actions'), findsOneWidget);
      expect(find.text(en), findsOneWidget);
    });

    testWidgets('所有支持语言：两个 Tab 的空状态都有标题与描述且互不相同', (tester) async {
      for (final locale in Lt.supportedLocales) {
        // 先卸载上一轮的页面，否则 State 会被保留，Tab 还停在上一轮的「已结束」
        await tester.pumpWidget(const SizedBox());
        await mountPage(tester, locale: locale);
        final ongoingTitle =
            tester.widget<Text>(find.byKey(MSXEmpty.titleKey)).data!;
        final ongoingDesc =
            tester.widget<Text>(find.byKey(MSXEmpty.descriptionKey)).data!;
        expect(ongoingTitle, isNotEmpty, reason: '$locale');
        expect(ongoingDesc, isNotEmpty, reason: '$locale');

        // 通过 Tabs 第二项切换，避免依赖各语言的「已结束」文案
        await tester.tap(find.byKey(const Key('msx_tabs_item_1')));
        await tester.pumpAndSettle();
        final endedTitle =
            tester.widget<Text>(find.byKey(MSXEmpty.titleKey)).data!;
        final endedDesc =
            tester.widget<Text>(find.byKey(MSXEmpty.descriptionKey)).data!;
        expect(endedTitle, isNotEmpty, reason: '$locale');
        expect(endedTitle, isNot(ongoingTitle), reason: '$locale');
        expect(endedDesc, ongoingDesc, reason: '$locale');
        for (final text in [ongoingTitle, endedTitle, ongoingDesc]) {
          expect(text.contains('{'), isFalse, reason: '$locale: $text');
        }
      }
    });
  });

  testWidgets('接口有数据时不出现空状态', (tester) async {
    await mountPage(tester, empty: false);
    expect(find.byType(MSXEmpty), findsNothing);
    expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));
    await openEnded(tester);
    expect(find.byType(MSXEmpty), findsNothing);
    expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(4));
  });
}
