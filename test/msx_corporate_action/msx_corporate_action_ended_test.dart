import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'fixtures/msx_corporate_action_list_fixture.dart';
import 'msx_corporate_action_fake_repository.dart';

void main() {
  setUp(() async {
    isolateCompanyLogoDirectory(addTearDown);
    await Lokalise.initMock();
  });

  /// 挂载公司行动主页并切到「已结束」
  Future<void> mountEnded(
    WidgetTester tester, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCorporateActionPage(
            repository: MSXCorporateActionFakeRepository()),
      ),
    ));
    await tester.pumpAndSettle();
    final endedLabel = locale.languageCode == 'en' ? 'Ended' : '已结束';
    await tester.tap(find.text(endedLabel));
    await tester.pumpAndSettle();
  }

  Future<void> mountCard(
    WidgetTester tester,
    MSXCorporateActionItem item, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
              child: MSXCorporateActionItemCard(item: item)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder card(int n) =>
      find.byKey(ValueKey('corporate_action_item_mock-ended-$n'));

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text).first).style?.color;

  /// 取卡片里带富文本的值（Text.rich），返回其纯文本
  String richText(WidgetTester tester, Finder within) {
    final text = tester.widget<Text>(find.descendant(
      of: within,
      matching: find.byWidgetPredicate((w) => w is Text && w.textSpan != null),
    ));
    return text.textSpan!.toPlainText();
  }

  group('已结束列表：整体结构', () {
    testWidgets('四条 mock 记录，卡片高度与设计稿一致', (tester) async {
      await mountEnded(tester);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(4));
      expect(MSXCorporateActionListFixture.ended().length, 4);
      // 设计稿：134 / 160 / 152 / 134（均无底部提示条）
      expect(tester.getSize(card(1)).height, 134);
      expect(tester.getSize(card(2)).height, 160);
      expect(tester.getSize(card(3)).height, 152);
      expect(tester.getSize(card(4)).height, 134);
      // 已结束列表没有底部提示条
      expect(find.byKey(const ValueKey('corporate_action_note_bar')),
          findsNothing);
      expect(find.text('苹果 AAPL.M'), findsNWidgets(4));
    });
  });

  group('已结束列表：每条记录字段', () {
    testWidgets('拆股：类型、结束时间、变动结果', (tester) async {
      await mountEnded(tester);
      expect(find.text('拆股（1:10）'), findsOneWidget);
      expect(find.text('结束时间'), findsNWidgets(4));
      expect(find.text('2026-10-06'), findsNWidgets(4));
      expect(find.text('变动结果'), findsNWidgets(3));
      expect(find.text('10.0000股>100.0000股'), findsOneWidget);
    });

    testWidgets('合股：变动结果与碎股补偿金额（带正号）', (tester) async {
      await mountEnded(tester);
      expect(find.text('合股（10:1）'), findsOneWidget);
      expect(find.text('15.0000股>1.0000股'), findsOneWidget);
      expect(find.text('碎股补偿'), findsOneWidget);
      expect(find.text('+10.00 USDT'), findsOneWidget);
    });

    testWidgets('现金派息：实发金额绿色，预扣税另起一行，高度 152', (tester) async {
      await mountEnded(tester);
      final text = richText(tester, card(3));
      expect(text, '实发+105.00USDT\n（已扣30%预扣税）');
      expect(tester.getSize(card(3)).height, 152);

      // 金额片段为成功色，文字片段为主文字色
      final rich = tester.widget<Text>(find.descendant(
        of: card(3),
        matching:
            find.byWidgetPredicate((w) => w is Text && w.textSpan != null),
      ));
      final spans = (rich.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans[0].text, '实发');
      expect(spans[0].style?.color, MSXColors.light().textFirst);
      expect(spans[1].text, '+105.00USDT');
      expect(spans[1].style?.color, MSXColors.light().textSuccess);
      expect(spans[1].style?.color, const Color(0xFF22C55E));
      expect(spans[2].text, contains('（已扣30%预扣税）'));
    });

    testWidgets('已取消：说明文案与灰色标签', (tester) async {
      await mountEnded(tester);
      expect(find.text('说明'), findsOneWidget);
      expect(find.text('上游公司行动取消，本次不再派发'), findsOneWidget);
      expect(find.text('已取消'), findsOneWidget);
    });
  });

  group('已结束列表：状态标签颜色（亮色）', () {
    testWidgets('已完成绿底绿字，已取消灰底次要色字', (tester) async {
      await mountEnded(tester);
      final light = MSXColors.light();
      final done = find.text('已完成');
      expect(done, findsNWidgets(3));
      expect(textColor(tester, '已完成'), light.textSuccess);
      expect(textColor(tester, '已完成'), const Color(0xFF22C55E));
      expect(textColor(tester, '已取消'), light.textSecond);
      expect(textColor(tester, '已取消'), const Color(0xFF87909F));

      Color? tagBg(int n) {
        final tag = find.descendant(
            of: card(n),
            matching:
                find.byKey(const ValueKey('corporate_action_status_tag')));
        final box = tester.widget<Container>(
            find.descendant(of: tag, matching: find.byType(Container)).first);
        return (box.decoration as BoxDecoration).color;
      }

      expect(tagBg(1), light.bgGreen);
      expect(tagBg(1), const Color(0xFFF0FDF4));
      expect(tagBg(4), light.bgGray);
      expect(tagBg(4), const Color(0xFFF2F4F6));
    });

    testWidgets('暗色：绿底 #022B1B、灰底 #33373D', (tester) async {
      await mountEnded(tester, dark: true);
      final dark = MSXColors.dark();
      Color? tagBg(int n) {
        final tag = find.descendant(
            of: card(n),
            matching:
                find.byKey(const ValueKey('corporate_action_status_tag')));
        final box = tester.widget<Container>(
            find.descendant(of: tag, matching: find.byType(Container)).first);
        return (box.decoration as BoxDecoration).color;
      }

      expect(tagBg(1), dark.bgGreen);
      expect(tagBg(1), const Color(0xFF022B1B));
      expect(tagBg(4), dark.bgGray);
      expect(tagBg(4), const Color(0xFF33373D));
      expect(textColor(tester, '已完成'), const Color(0xFF22C55E));
      expect(textColor(tester, '已取消'), const Color(0xFF87909F));
      expect(textColor(tester, '苹果 AAPL.M'), const Color(0xFFF2F4F6));
    });
  });

  testWidgets('多语言：英文下已结束字段与预扣税文案', (tester) async {
    await mountEnded(tester, locale: const Locale('en'));
    expect(find.text('Completed'), findsNWidgets(3));
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('End time'), findsNWidgets(4));
    expect(find.text('Result'), findsNWidgets(3));
    expect(find.text('10.0000 shares > 100.0000 shares'), findsOneWidget);
    expect(find.text('Fractional share compensation'), findsOneWidget);
    expect(find.textContaining('30% withholding tax deducted'), findsOneWidget);
    expect(
        find.text(
            'The upstream corporate action was canceled. No dividend will be paid this time.'),
        findsOneWidget);
  });

  testWidgets('所有支持语言下已结束卡片无残留占位符且包含关键数值', (tester) async {
    for (final locale in Lt.supportedLocales) {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: [
                for (final item in MSXCorporateActionListFixture.ended())
                  MSXCorporateActionItemCard(item: item),
              ]),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final texts = <String>[
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          t.data ?? t.textSpan?.toPlainText() ?? '',
      ];
      for (final text in texts) {
        expect(text.contains('{'), isFalse, reason: '$locale: $text');
      }
      expect(texts.any((t) => t.contains('100.0000')), isTrue,
          reason: '$locale');
      expect(texts.any((t) => t.contains('30')), isTrue, reason: '$locale');
    }
  });

  group('已结束卡片边界', () {
    testWidgets('预扣税缺失时实发为单行，高度回到 18，不换行', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'p',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.completed,
          endDate: '2026-10-06',
          actualPayout: '105.00',
          actualPayoutCurrency: 'USDT',
        ),
      );
      // 134：与不含「说明」的普通三行记录一致
      expect(
          tester
              .getSize(
                  find.byKey(const ValueKey('corporate_action_item_p')).first)
              .height,
          134);
      expect(find.textContaining('预扣税'), findsNothing);
    });

    testWidgets('精度：补偿与实发金额、股数保持后端原始字符串', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'x',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
          ratio: '10:1',
          resultSharesBefore: '123456789.1234',
          resultSharesAfter: '12345678.9123',
          fractionalCompensation: '0.00000001',
          fractionalCompensationCurrency: 'usdt',
        ),
      );
      expect(find.text('123456789.1234股>12345678.9123股'), findsOneWidget);
      expect(find.text('+0.00000001 USDT'), findsOneWidget);
    });

    testWidgets('零值不加正号，非法金额显示 --', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'z',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
          ratio: '10:1',
          fractionalCompensation: '0.00',
          fractionalCompensationCurrency: 'USDT',
        ),
      );
      expect(find.text('0.00 USDT'), findsOneWidget);
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'bad',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
          ratio: '10:1',
          fractionalCompensation: 'abc',
        ),
      );
      expect(find.text('--'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
