import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tabs.dart';
import 'fixtures/msx_corporate_action_list_fixture.dart';
import 'msx_corporate_action_fake_repository.dart';

void main() {
  setUp(() async {
    isolateCompanyLogoDirectory(addTearDown);
    await Lokalise.initMock();
  });

  /// 挂载公司行动主页：可指定亮暗主题和语言
  Future<void> mountPage(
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
  }

  /// 单独挂载一张卡片，便于校验字段缺失、异常数据等边界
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

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  group('公司行动主页', () {
    testWidgets('顶部 Tabs：进行中/已结束，默认选中进行中，右侧有筛选图标', (tester) async {
      await mountPage(tester);
      expect(find.byType(MSXTabs), findsOneWidget);
      expect(find.text('进行中'), findsOneWidget);
      expect(find.text('已结束'), findsOneWidget);
      expect(find.byKey(MSXTabs.suffixKey), findsOneWidget);
      // 选中项带 16×3 下划线，且只在进行中
      expect(find.byKey(MSXTabs.lineItemKey(0)), findsOneWidget);
      expect(find.byKey(MSXTabs.lineItemKey(1)), findsNothing);
      final tabs = tester.widget<MSXTabs>(find.byType(MSXTabs));
      expect(tabs.size, MSXTabsSize.size16);
    });

    testWidgets('进行中展示三条 mock 记录，数量与设计稿一致', (tester) async {
      await mountPage(tester);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));
      expect(find.text('苹果 AAPL.M'), findsOneWidget);
      expect(find.text('微软 MSFT.M'), findsOneWidget);
      expect(find.text('英伟达 NVDA.M'), findsOneWidget);
      expect(MSXCorporateActionListFixture.ongoing().length, 3);
    });

    testWidgets('标题栏：标题居中，右侧 20px 规则说明图标，亮暗色跟随文字色', (tester) async {
      await mountPage(tester);
      // 标题水平居中（屏幕宽 800），即使右侧有图标
      final title = find.text('公司行动');
      expect(title, findsOneWidget);
      expect(tester.getCenter(title).dx, closeTo(400, 1));

      final rule = find.byKey(const ValueKey('corporate_action_rule_button'));
      expect(rule, findsOneWidget);
      final icon = tester.widget<SvgPicture>(
          find.descendant(of: rule, matching: find.byType(SvgPicture)));
      expect(icon.width, 20);
      expect(icon.height, 20);
      expect(icon.bytesLoader, isA<SvgAssetLoader>());
      expect((icon.bytesLoader as SvgAssetLoader).assetName,
          ImagesIconAsset.assetSvgQuestion);
      expect(icon.colorFilter,
          ColorFilter.mode(MSXColors.light().textFirst, BlendMode.srcIn));
      // 点击图标进入规则说明页，跳转本身在 msx_corporate_action_rules_test.dart 里用真实路由验证

      await mountPage(tester, dark: true);
      final darkIcon = tester.widget<SvgPicture>(find.descendant(
          of: find.byKey(const ValueKey('corporate_action_rule_button')),
          matching: find.byType(SvgPicture)));
      expect(darkIcon.colorFilter,
          ColorFilter.mode(MSXColors.dark().textFirst, BlendMode.srcIn));
    });

    testWidgets('选中与未选中的 Tab 文字垂直位置一致，下划线贴在栏底部', (tester) async {
      await mountPage(tester);
      final tabs = find.byKey(const ValueKey('corporate_action_tabs'));
      final tabsRect = tester.getRect(tabs);
      // 进行中选中、已结束未选中：两个文字的垂直中心必须相同
      final selectedCenter =
          tester.getCenter(find.byKey(MSXTabs.labelKey(0))).dy;
      final unselectedCenter =
          tester.getCenter(find.byKey(MSXTabs.labelKey(1))).dy;
      expect(selectedCenter, closeTo(unselectedCenter, 0.01));
      // 文字中心就是 44 高栏的正中（扣除底部 0.5 分割线后误差不超过 1）
      expect(selectedCenter, closeTo(tabsRect.top + 22, 1));

      // 下划线 16×3，位于栏底部（分割线之上）
      final line = tester.getRect(find.byKey(MSXTabs.lineItemKey(0)));
      expect(line.width, 16);
      expect(line.height, 3);
      expect(line.bottom, closeTo(tabsRect.top + 44, 1));

      // 切换到已结束后，两个文字位置同样一致，且与切换前相同
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.byKey(MSXTabs.labelKey(0))).dy,
          closeTo(selectedCenter, 0.01));
      expect(tester.getCenter(find.byKey(MSXTabs.labelKey(1))).dy,
          closeTo(selectedCenter, 0.01));
    });

    testWidgets('进行中与已结束两个 Tab 切换展示各自列表', (tester) async {
      await mountPage(tester);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_list')),
          findsOneWidget);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));

      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('corporate_action_ended_list')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_ongoing_list')),
          findsNothing);
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(4));
      expect(find.byKey(MSXTabs.lineItemKey(1)), findsOneWidget);

      await tester.tap(find.text('进行中'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionItemCard), findsNWidgets(3));
      expect(find.byKey(const ValueKey('corporate_action_ended_list')),
          findsNothing);
    });
  });

  group('记录卡片：苹果拆股（执行中 + 持仓变动）', () {
    testWidgets('字段、尺寸与设计稿一致', (tester) async {
      await mountPage(tester);
      expect(find.text('类型'), findsNWidgets(3));
      expect(find.text('拆股（1:10）'), findsOneWidget);
      expect(find.text('停牌窗口'), findsOneWidget);
      expect(find.text('2026-10-06 04:00 - 09:00 ET'), findsOneWidget);
      expect(find.text('持仓变动：10股>100股（完成后自动复盘）'), findsOneWidget);
      expect(find.text('执行中'), findsOneWidget);

      // 整张卡片高 156：内边距 16×2 + 标题 24 + 两行描述（8+18）×2 + 间距 12 + 提示条 36
      final card =
          find.byKey(const ValueKey('corporate_action_item_mock-ongoing-1'));
      expect(tester.getSize(card).height, 156);
      expect(tester.getSize(card).width, 800);
      // 提示条高 36：上下内边距 8 + 行内边距 2 + 单行 16
      final note = find.descendant(
          of: card,
          matching: find.byKey(const ValueKey('corporate_action_note_bar')));
      expect(tester.getSize(note).height, 36);
    });

    testWidgets('亮色：橙色提示条 #FFFAEB，标题与值 #0D0E0F，标签文字橙色', (tester) async {
      await mountPage(tester);
      final colors = MSXColors.light();
      final card =
          find.byKey(const ValueKey('corporate_action_item_mock-ongoing-1'));
      final note = tester.widget<Container>(find.descendant(
          of: card,
          matching: find.byKey(const ValueKey('corporate_action_note_bar'))));
      final decoration = note.decoration as BoxDecoration;
      expect(decoration.color, colors.bgOrange);
      expect(decoration.color, const Color(0xFFFFFAEB));
      expect(decoration.borderRadius, BorderRadius.circular(6));
      expect(textColor(tester, '苹果 AAPL.M'), const Color(0xFF0D0E0F));
      expect(textColor(tester, '拆股（1:10）'), colors.textFirst);
      expect(textColor(tester, '停牌窗口'), colors.textSecond);
      expect(textColor(tester, '停牌窗口'), const Color(0xFF87909F));
      expect(textColor(tester, '执行中'), colors.textWarning);
    });
  });

  group('记录卡片：微软现金派息（待派息 + 预计实发）', () {
    testWidgets('字段与中性提示条', (tester) async {
      await mountPage(tester);
      expect(find.text('现金派息'), findsNWidgets(2));
      expect(find.text('快照持仓'), findsOneWidget);
      expect(find.text('100股'), findsOneWidget);
      expect(find.text('每股派息'), findsOneWidget);
      expect(find.text('\$0.25'), findsOneWidget);
      expect(find.text('预计实发：+175.00 USDT（预计10-15到账）'), findsOneWidget);
      expect(find.text('待派息'), findsOneWidget);

      final card =
          find.byKey(const ValueKey('corporate_action_item_mock-ongoing-2'));
      expect(tester.getSize(card).height, 182);
      final note = tester.widget<Container>(find.descendant(
          of: card,
          matching: find.byKey(const ValueKey('corporate_action_note_bar'))));
      expect((note.decoration as BoxDecoration).color,
          MSXColors.light().layerCard);
      expect((note.decoration as BoxDecoration).color, const Color(0xFFF7F8FA));
    });
  });

  group('记录卡片：英伟达现金派息（处理中 + 上游核对）', () {
    testWidgets('字段与红色提示条', (tester) async {
      await mountPage(tester);
      expect(find.text('原定派息日'), findsOneWidget);
      expect(find.text('2026-10-06 ET'), findsOneWidget);
      expect(find.text('上游结算核对中，完成后将自动到账'), findsOneWidget);
      expect(find.text('处理中'), findsOneWidget);

      final card =
          find.byKey(const ValueKey('corporate_action_item_mock-ongoing-3'));
      expect(tester.getSize(card).height, 156);
      final note = tester.widget<Container>(find.descendant(
          of: card,
          matching: find.byKey(const ValueKey('corporate_action_note_bar'))));
      expect((note.decoration as BoxDecoration).color, MSXColors.light().bgRed);
      expect((note.decoration as BoxDecoration).color, const Color(0xFFFEF2F2));
      expect(
          textColor(tester, '上游结算核对中，完成后将自动到账'), MSXColors.light().textError);
      expect(textColor(tester, '处理中'), MSXColors.light().textError);
    });
  });

  testWidgets('暗色模式：提示条与文字使用暗色主题色', (tester) async {
    await mountPage(tester, dark: true);
    final dark = MSXColors.dark();
    final card =
        find.byKey(const ValueKey('corporate_action_item_mock-ongoing-1'));
    final note = tester.widget<Container>(find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('corporate_action_note_bar'))));
    expect((note.decoration as BoxDecoration).color, dark.bgOrange);
    expect((note.decoration as BoxDecoration).color, const Color(0xFF361B06));
    expect(textColor(tester, '苹果 AAPL.M'), dark.textFirst);
    expect(textColor(tester, '苹果 AAPL.M'), const Color(0xFFF2F4F6));
    final red = tester.widget<Container>(find.descendant(
        of: find.byKey(const ValueKey('corporate_action_item_mock-ongoing-3')),
        matching: find.byKey(const ValueKey('corporate_action_note_bar'))));
    expect((red.decoration as BoxDecoration).color, dark.bgRed);
  });

  testWidgets('多语言：英文下 Tabs、类型、标签与提示条文案', (tester) async {
    await mountPage(tester, locale: const Locale('en'));
    expect(find.text('Ongoing'), findsOneWidget);
    expect(find.text('Ended'), findsOneWidget);
    expect(find.text('Split (1:10)'), findsOneWidget);
    expect(find.text('Cash dividend'), findsNWidgets(2));
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Dividend pending'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
    expect(
        find.text(
            'Position change: 10 shares > 100 shares (reviewed automatically after completion)'),
        findsOneWidget);
    expect(
        find.text(
            'Expected payout: +175.00 USDT (expected to arrive on 10-15)'),
        findsOneWidget);
    expect(find.text('100 shares'), findsOneWidget);
  });

  testWidgets('所有支持语言下卡片文案都带入占位参数且无残留 {}', (tester) async {
    for (final locale in Lt.supportedLocales) {
      await mountPage(tester, locale: locale);
      final texts = tester
          .widgetList<Text>(find.descendant(
            of: find.byType(MSXCorporateActionItemCard),
            matching: find.byType(Text),
          ))
          .map((t) => t.data ?? '')
          .toList();
      expect(texts, isNotEmpty, reason: '$locale');
      for (final text in texts) {
        expect(text.contains('{'), isFalse, reason: '$locale: $text');
      }
      expect(texts.any((t) => t.contains('1:10')), isTrue, reason: '$locale');
      expect(texts.any((t) => t.contains('175.00')), isTrue, reason: '$locale');
    }
  });

  group('卡片边界', () {
    testWidgets('合股展示合股文案与比例', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'rs',
          companyName: '特斯拉',
          symbol: 'TSLA',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.executing,
          ratio: '10:1',
          suspendWindow: '2026-11-01 04:00 - 09:00',
        ),
      );
      expect(find.text('合股（10:1）'), findsOneWidget);
      expect(find.text('特斯拉 TSLA.M'), findsOneWidget);
      // 没有提示信息时不渲染提示条
      expect(find.byKey(const ValueKey('corporate_action_note_bar')),
          findsNothing);
    });

    testWidgets('停牌窗口行：完整窗口、缺一项、两项都缺失时的展示', (tester) async {
      MSXCorporateActionItem item(String window) => MSXCorporateActionItem(
            id: 'w',
            companyName: '',
            symbol: 'AAPL',
            type: MSXCorporateActionType.split,
            status: MSXCorporateActionStatus.executing,
            ratio: '1:4',
            suspendWindow: window,
          );

      // 起止同一天：日期只写一次，后面追加 ET
      await mountCard(tester, item('2026-11-20 04:00 - 09:00'));
      expect(find.text('2026-11-20 04:00 - 09:00 ET'), findsOneWidget);

      // 缺结束时间：结束端用 —
      await mountCard(tester, item('2026-11-20 04:00 - —'));
      expect(find.text('2026-11-20 04:00 - — ET'), findsOneWidget);

      // 两端都缺失：两端都是 —，仍然带 ET
      await mountCard(tester, item('— - —'));
      expect(find.text('— - — ET'), findsOneWidget);
    });

    testWidgets('待派息提示条：金额或到账日缺失时显示 -，提示条仍然展示', (tester) async {
      MSXCorporateActionItem pending({String? amount, String? arrival}) =>
          MSXCorporateActionItem(
            id: 'p',
            companyName: '微软',
            symbol: 'MSFT',
            type: MSXCorporateActionType.cashDividend,
            status: MSXCorporateActionStatus.pendingDividend,
            expectedPayout: amount,
            expectedPayoutCurrency: 'USDT',
            expectedArrivalDate: arrival,
          );

      await mountCard(tester, pending(amount: '175.00', arrival: '10-15'));
      expect(find.text('预计实发：+175.00 USDT（预计10-15到账）'), findsOneWidget);

      await mountCard(tester, pending(amount: '175.00'));
      expect(find.text('预计实发：+175.00 USDT（预计-到账）'), findsOneWidget);

      // 金额缺失：金额位置直接显示 -，不带「+」和币种
      await mountCard(tester, pending(arrival: '10-15'));
      expect(find.text('预计实发：-（预计10-15到账）'), findsOneWidget);
      expect(find.textContaining('+'), findsNothing);
      expect(find.textContaining('USDT'), findsNothing);

      await mountCard(tester, pending());
      expect(find.byKey(const ValueKey('corporate_action_note_bar')),
          findsOneWidget);
      expect(find.text('预计实发：-（预计-到账）'), findsOneWidget);

      // 金额是空白字符串时同样按缺失处理
      await mountCard(tester, pending(amount: '  ', arrival: '10-15'));
      expect(find.text('预计实发：-（预计10-15到账）'), findsOneWidget);
    });

    testWidgets('所有支持语言：金额缺失的预计实发文案带入日期，不含「+」和币种', (tester) async {
      for (final locale in Lt.supportedLocales) {
        await mountCard(
          tester,
          const MSXCorporateActionItem(
            id: 'p',
            companyName: '微软',
            symbol: 'MSFT',
            type: MSXCorporateActionType.cashDividend,
            status: MSXCorporateActionStatus.pendingDividend,
            expectedPayoutCurrency: 'USDT',
            expectedArrivalDate: '10-15',
          ),
          locale: locale,
        );
        final note = tester
            .widget<Text>(find.descendant(
                of: find.byKey(const ValueKey('corporate_action_note_bar')),
                matching: find.byType(Text)))
            .data!;
        expect(note.contains('10-15'), isTrue, reason: '$locale: $note');
        expect(note.contains('{'), isFalse, reason: '$locale: $note');
        expect(note.contains('+'), isFalse, reason: '$locale: $note');
        expect(note.contains('USDT'), isFalse, reason: '$locale: $note');
        expect(note.contains('-'), isTrue, reason: '$locale: $note');
      }
    });

    testWidgets('缺少比例时显示占位 --，不崩溃', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'x',
          companyName: '某公司',
          symbol: 'ABCD',
          type: MSXCorporateActionType.split,
          status: MSXCorporateActionStatus.executing,
        ),
      );
      expect(find.text('拆股（--）'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('无内置图标的公司显示灰底首字母兜底', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'n',
          companyName: '英伟达',
          symbol: 'nvda',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.processing,
        ),
      );
      expect(find.text('N'), findsOneWidget);
      expect(MSXCorporateActionItemCard.logoAssetOf('NVDA'), isNull);
      expect(MSXCorporateActionItemCard.logoAssetOf('aapl'), isNotNull);
      expect(MSXCorporateActionItemCard.logoAssetOf('GOOGL'),
          MSXCorporateActionItemCard.logoAssetOf('GOOG'));
    });

    testWidgets('超长公司名与值单行省略，不溢出', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'long',
          companyName: '一个名字非常非常非常非常非常非常非常非常非常长的公司',
          symbol: 'LONGSYMBOL',
          type: MSXCorporateActionType.split,
          status: MSXCorporateActionStatus.executing,
          ratio: '1:10',
          suspendWindow: '2026-10-06 04:00 - 09:00',
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('精度：股数与每股派息保持后端原始字符串，不做浮点换算', (tester) async {
      await mountCard(
        tester,
        const MSXCorporateActionItem(
          id: 'p',
          companyName: '微软',
          symbol: 'MSFT',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.pendingDividend,
          snapshotShares: '100.123456',
          dividendPerShare: '0.000001',
          expectedPayout: '12345678901234.56789012',
          expectedPayoutCurrency: 'USDT',
          expectedArrivalDate: '10-15',
        ),
      );
      expect(find.text('100.123456股'), findsOneWidget);
      expect(find.text('\$0.000001'), findsOneWidget);
      expect(find.textContaining('12345678901234.56789012'), findsOneWidget);
    });
  });
}
