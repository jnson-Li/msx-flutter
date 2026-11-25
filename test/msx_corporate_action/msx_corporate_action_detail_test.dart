import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_detail_page.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_rules_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'fixtures/msx_corporate_action_list_fixture.dart';
import 'msx_corporate_action_fake_repository.dart';

void main() {
  // 路由页面使用不访问网络的假仓库
  setUp(() {
    isolateCompanyLogoDirectory(addTearDown);
    MSXCorporateActionRouters.repositoryOverride =
        MSXCorporateActionFakeRepository();
  });
  tearDown(() {
    MSXCorporateActionRouters.repositoryOverride = null;
  });

  setUp(() async {
    await Lokalise.initMock();
  });

  MSXCorporateActionItem ended(int n) =>
      MSXCorporateActionListFixture.ended()[n - 1];
  MSXCorporateActionItem ongoing(int n) =>
      MSXCorporateActionListFixture.ongoing()[n - 1];

  Future<void> mountDetail(
    WidgetTester tester,
    MSXCorporateActionItem item, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCorporateActionDetailPage(
            item: item, repository: MSXCorporateActionFakeRepository()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// 读出详情卡片里每一行的 (标签, 值)，按从上到下的顺序。
  List<List<String>> cardRows(WidgetTester tester) {
    final card = find.byKey(const ValueKey('corporate_action_detail_card'));
    final texts = tester
        .widgetList<Text>(
            find.descendant(of: card, matching: find.byType(Text)))
        .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
        .toList();
    return [
      for (var i = 0; i + 1 < texts.length; i += 2) [texts[i], texts[i + 1]],
    ];
  }

  Color? valueColor(WidgetTester tester, String value) =>
      tester.widget<Text>(find.text(value)).style?.color;

  group('详情1：拆股·已完成（对照设计稿 9051:435821）', () {
    testWidgets('字段、顺序、文案与设计稿逐行一致', (tester) async {
      await mountDetail(tester, ended(1));
      expect(find.text('公司行动详情'), findsOneWidget);
      expect(find.text('苹果 AAPL.M'), findsOneWidget);
      expect(find.text('已完成'), findsOneWidget);
      expect(cardRows(tester), [
        ['类型', '拆股'],
        ['拆股比例', '1:10'],
        ['快照时间（ET）', '2026-10-13 04:00'],
        ['变动前股数', '10.0000股'],
        ['变动后股数', '100.0000股'],
        ['原持仓均价', '\$200.00 USD'],
        ['调整后均价', '\$20.00 USD'],
        ['除权除息日（ET）', '2026-10-13'],
        ['停牌窗口（ET）', '2026-10-13 04:00 - 09:00'],
      ]);
    });

    testWidgets('尺寸：卡片内边距 16、行间距 16、圆角 8，顶部标题 20px', (tester) async {
      await mountDetail(tester, ended(1));
      final card = find.byKey(const ValueKey('corporate_action_detail_card'));
      final box = tester.widget<Container>(card);
      expect(box.padding, const EdgeInsets.all(16));
      final deco = box.decoration as BoxDecoration;
      expect(deco.borderRadius, BorderRadius.circular(8));
      expect(deco.color, MSXColors.light().bgSecond);
      expect(deco.color, const Color(0xFFF7F8FA));
      // 行间距 16：相邻两行标签顶部之差 = 标签行高 + 16。
      // 不用整卡高度断言：测试环境没有加载 Switzer，值会因回退字体偏宽而换行，与真机无关。
      final typeLabel = tester.getRect(find.text('类型'));
      final ratioLabel = tester.getRect(find.text('拆股比例'));
      expect(
          ratioLabel.top - typeLabel.top, closeTo(typeLabel.height + 16, 0.5));
      // 第一行标签距卡片顶部 16，距卡片左边 16
      final cardRect = tester.getRect(card);
      expect(typeLabel.top - cardRect.top, closeTo(16, 0.5));
      expect(typeLabel.left - cardRect.left, closeTo(16, 0.5));
      // 标签 14px 次要色常规字重
      final label = tester.widget<Text>(find.text('类型'));
      expect(label.style?.fontSize, 14);
      expect(label.style?.fontWeight, FontWeight.w400);
      // 顶部标题 20px 中粗
      final title = tester.widget<Text>(find.text('苹果 AAPL.M'));
      expect(title.style?.fontSize, 20);
      expect(title.style?.fontWeight, FontWeight.w500);
      // 卡片左右边距 16
      expect(tester.getTopLeft(card).dx, 16);
      expect(tester.getSize(card).width, 390 - 32);
    });

    testWidgets('颜色：标签 #87909F、值 #0D0E0F、已完成标签绿色', (tester) async {
      await mountDetail(tester, ended(1));
      final light = MSXColors.light();
      expect(tester.widget<Text>(find.text('拆股比例')).style?.color,
          light.textSecond);
      expect(tester.widget<Text>(find.text('拆股比例')).style?.color,
          const Color(0xFF87909F));
      expect(valueColor(tester, '1:10'), const Color(0xFF0D0E0F));
      expect(valueColor(tester, '已完成'), const Color(0xFF22C55E));
    });
  });

  group('详情2：合股·已完成（对照设计稿 9051:436144）', () {
    testWidgets('字段与设计稿一致，碎股补偿金额不带颜色', (tester) async {
      await mountDetail(tester, ended(2));
      expect(cardRows(tester), [
        ['类型', '合股'],
        ['合股比例', '10:1'],
        ['快照时间（ET）', '2026-10-05 04:00'],
        // 设计稿此处「15.0000 股」数字与单位之间有空格，其余行没有
        ['变动前股数', '15.0000 股'],
        ['合股后整股', '1.0000股'],
        ['产生碎股', '0.5000股'],
        ['碎股参考价', '\$20.00 USD'],
        ['碎股补偿金额', '+10.0000 USDT'],
        ['除权除息日（ET）', '2026-10-05'],
      ]);
      // 设计稿中碎股补偿金额是普通文字色，不是成功色
      expect(valueColor(tester, '+10.0000 USDT'), const Color(0xFF0D0E0F));
    });
  });

  group('详情3：现金派息·待派息（对照设计稿 9051:436355）', () {
    testWidgets('字段与设计稿一致，预扣税红色、预计实发绿色', (tester) async {
      await mountDetail(tester, ongoing(2));
      expect(find.text('待派息'), findsOneWidget);
      expect(cardRows(tester), [
        ['类型', '现金派息'],
        ['快照股数', '1,000.0000股'],
        ['每股派息', '\$0.25 USD'],
        ['应得毛额', '\$250.00 USD'],
        ['预扣税率（30%）', '-\$75.00 USD'],
        ['预计实发金额', '+175.0000 USDT'],
        ['除权日（ET）', '2026-10-06'],
        ['派息日（ET）', '2026-10-15'],
      ]);
      expect(valueColor(tester, '-\$75.00 USD'), const Color(0xFFEF4444));
      expect(valueColor(tester, '+175.0000 USDT'), const Color(0xFF22C55E));
      // 待派息尚未到账：没有「到账时间」
      expect(find.text('到账时间'), findsNothing);
    });
  });

  group('详情4：现金派息·已完成（对照设计稿 9051:436568）', () {
    testWidgets('比待派息多一行到账时间，其余字段一致', (tester) async {
      await mountDetail(tester, ended(3));
      expect(find.text('已完成'), findsOneWidget);
      expect(cardRows(tester), [
        ['类型', '现金派息'],
        ['快照股数', '1,000.0000股'],
        ['每股派息', '\$0.25 USD'],
        ['应得毛额', '\$250.00 USD'],
        ['预扣税率（30%）', '-\$75.00 USD'],
        ['预计实发金额', '+175.0000 USDT'],
        ['除权日（ET）', '2026-10-06'],
        ['派息日（ET）', '2026-10-15'],
        ['到账时间', '2026-10-15 09:05:12'],
      ]);
    });
  });

  group('暗色模式', () {
    testWidgets('背景 #111214、卡片 #000000、标题与值 #F2F4F6，强调色不变', (tester) async {
      await mountDetail(tester, ended(3), dark: true);
      final dark = MSXColors.dark();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          const Color(0xFF111214));
      final deco = tester
          .widget<Container>(
              find.byKey(const ValueKey('corporate_action_detail_card')))
          .decoration as BoxDecoration;
      expect(deco.color, dark.bgSecond);
      expect(deco.color, const Color(0xFF000000));
      expect(tester.widget<Text>(find.text('苹果 AAPL.M')).style?.color,
          const Color(0xFFF2F4F6));
      expect(valueColor(tester, '2026-10-06'), const Color(0xFFF2F4F6));
      expect(tester.widget<Text>(find.text('快照股数')).style?.color,
          const Color(0xFF87909F));
      expect(valueColor(tester, '-\$75.00 USD'), const Color(0xFFEF4444));
      expect(valueColor(tester, '+175.0000 USDT'), const Color(0xFF22C55E));
    });
  });

  group('多语言', () {
    testWidgets('英文：标题、字段、状态与单位', (tester) async {
      await mountDetail(tester, ended(3), locale: const Locale('en'));
      expect(find.text('Corporate Action Details'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      final rows = cardRows(tester);
      expect(rows.first, ['Type', 'Cash dividend']);
      expect(rows[1], ['Snapshot shares', '1,000.0000 shares']);
      expect(rows[4][0], 'Withholding tax (30%)');
      expect(rows.last[0], 'Arrival time');
    });

    testWidgets('所有支持语言：三种类型的详情都完整、无空值、无占位符残留', (tester) async {
      for (final locale in Lt.supportedLocales) {
        for (final item in [ended(1), ended(2), ended(3), ongoing(2)]) {
          await tester.pumpWidget(const SizedBox());
          await mountDetail(tester, item, locale: locale);
          final rows = cardRows(tester);
          expect(rows.length, greaterThanOrEqualTo(8),
              reason: '$locale ${item.id}');
          for (final row in rows) {
            expect(row[0], isNotEmpty, reason: '$locale ${item.id}');
            expect(row[1], isNotEmpty, reason: '$locale ${item.id}');
            expect(row[0].contains('{') || row[1].contains('{'), isFalse,
                reason: '$locale ${item.id}: $row');
          }
          expect(tester.takeException(), isNull, reason: '$locale ${item.id}');
        }
      }
    });
  });

  group('边界', () {
    testWidgets('拆股缺失的字段全部显示 -，行数与有值时一致，不隐藏行', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'sparse',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.split,
          status: MSXCorporateActionStatus.completed,
          ratio: '1:10',
        ),
      );
      expect(cardRows(tester), [
        ['类型', '拆股'],
        ['拆股比例', '1:10'],
        ['快照时间（ET）', '-'],
        ['变动前股数', '-'],
        ['变动后股数', '-'],
        ['原持仓均价', '-'],
        ['调整后均价', '-'],
        ['除权除息日（ET）', '-'],
        ['停牌窗口（ET）', '-'],
      ]);
    });

    testWidgets('合股缺失的字段全部显示 -', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'sparse-rs',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
        ),
      );
      final rows = cardRows(tester);
      expect(rows.first, ['类型', '合股']);
      // 除类型外，所有字段都没有值，值一律是 -
      for (final row in rows.skip(1)) {
        expect(row[1], '-', reason: row[0]);
      }
      expect(rows.length, 9);
    });

    testWidgets('现金派息缺失：应得毛额、预扣税率、派息日等都显示 -，预扣税标题不带括号和百分比', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'sparse-div',
          companyName: '台积电',
          symbol: 'TSM',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.completed,
          detail: MSXCorporateActionDetail(
            snapshotShares: '5.0298',
            dividendPerShare: '0.23344222',
            expectedPayout: '1.17416767',
            expectedPayoutCurrency: 'USDT',
            exDate: '2005-06-13',
            arrivedAt: '2026-11-24 00:56:38',
          ),
        ),
      );
      expect(cardRows(tester), [
        ['类型', '现金派息'],
        ['快照股数', '5.0298股'],
        ['每股派息', '\$0.23344222 USD'],
        ['应得毛额', '-'],
        ['预扣税率', '-'],
        ['预计实发金额', '+1.17416767 USDT'],
        ['除权日（ET）', '2005-06-13'],
        ['派息日（ET）', '-'],
        ['到账时间', '2026-11-24 00:56:38'],
      ]);
    });

    testWidgets('所有支持语言：税率缺失时预扣税标题不带括号和百分比，有税率时仍带百分比', (tester) async {
      const withRate = MSXCorporateActionItem(
        id: 'rate',
        companyName: '台积电',
        symbol: 'TSM',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.completed,
        withholdingTaxPercent: '30',
        detail: MSXCorporateActionDetail(snapshotShares: '100'),
      );
      const noRate = MSXCorporateActionItem(
        id: 'norate',
        companyName: '台积电',
        symbol: 'TSM',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.completed,
        detail: MSXCorporateActionDetail(snapshotShares: '100'),
      );
      for (final locale in Lt.supportedLocales) {
        await mountDetail(tester, withRate, locale: locale);
        final l10n = Lt.of(tester.element(find.byType(Scaffold)));
        final titled = l10n.corporate_action_detail_withholding_rate('30');
        expect(cardRows(tester).map((e) => e[0]), contains(titled),
            reason: '$locale 有税率');

        await mountDetail(tester, noRate, locale: locale);
        final plain = l10n.corporate_action_detail_withholding_rate_unknown;
        final labels = cardRows(tester).map((e) => e[0]).toList();
        expect(plain, isNotEmpty, reason: '$locale');
        expect(labels, contains(plain), reason: '$locale 无税率');
        // 无税率时标题没有百分号、没有占位 -、没有残留占位符
        expect(plain.contains('%'), isFalse, reason: '$locale: $plain');
        expect(plain.contains('{'), isFalse, reason: '$locale: $plain');
        expect(plain.contains('-'), isFalse, reason: '$locale: $plain');
        expect(
            labels.where((l) => l.contains('-%') || l.contains('- %')), isEmpty,
            reason: '$locale');
      }
    });

    testWidgets('空值不染色：缺失的预扣税、实发金额用主文字色，不显示红色或绿色', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'color',
          companyName: '台积电',
          symbol: 'TSM',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.pendingDividend,
          detail: MSXCorporateActionDetail(snapshotShares: '100'),
        ),
      );
      final dashes = tester.widgetList<Text>(find.text('-'));
      expect(dashes, isNotEmpty);
      for (final text in dashes) {
        expect(text.style?.color, const Color(0xFF0D0E0F));
      }
    });

    testWidgets('待派息尚未到账：没有「到账时间」这一行，其余缺失项显示 -', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'pending',
          companyName: '台积电',
          symbol: 'TSM',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.pendingDividend,
          detail: MSXCorporateActionDetail(snapshotShares: '100'),
        ),
      );
      final labels = cardRows(tester).map((e) => e[0]).toList();
      expect(labels.contains('到账时间'), isFalse);
      expect(labels.contains('派息日（ET）'), isTrue);
      expect(labels.contains('应得毛额'), isTrue);
    });

    testWidgets('已完成的派息没有到账时间：到账时间行显示 -', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'done',
          companyName: '台积电',
          symbol: 'TSM',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.completed,
          detail: MSXCorporateActionDetail(snapshotShares: '100'),
        ),
      );
      final rows = cardRows(tester);
      expect(rows.last, ['到账时间', '-']);
    });

    testWidgets('值是空白字符串时同样显示 -', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'blank',
          companyName: '台积电',
          symbol: 'TSM',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.completed,
          detail: MSXCorporateActionDetail(
            snapshotShares: '100',
            exDate: '   ',
            payDate: '',
          ),
        ),
      );
      final rows = cardRows(tester);
      final byLabel = {for (final r in rows) r[0]: r[1]};
      expect(byLabel['除权日（ET）'], '-');
      expect(byLabel['派息日（ET）'], '-');
    });

    testWidgets('千分位只作用于整数部分，保留后端小数位', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'big',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.cashDividend,
          status: MSXCorporateActionStatus.pendingDividend,
          detail: MSXCorporateActionDetail(
            snapshotShares: '1234567890.123456',
            dividendPerShare: '0.000001',
          ),
        ),
      );
      expect(find.text('1,234,567,890.123456股'), findsOneWidget);
      expect(find.text('\$0.000001 USD'), findsOneWidget);
    });

    testWidgets('非法金额显示 --，零值不加正号', (tester) async {
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'bad',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
          ratio: '10:1',
          detail: MSXCorporateActionDetail(
            fractionalCompensation: 'abc',
            fractionalCompensationCurrency: 'USDT',
          ),
        ),
      );
      expect(find.text('--'), findsOneWidget);
      await mountDetail(
        tester,
        const MSXCorporateActionItem(
          id: 'zero',
          companyName: '苹果',
          symbol: 'AAPL',
          type: MSXCorporateActionType.reverseSplit,
          status: MSXCorporateActionStatus.completed,
          ratio: '10:1',
          detail: MSXCorporateActionDetail(
            fractionalCompensation: '0.00',
            fractionalCompensationCurrency: 'usdt',
          ),
        ),
      );
      expect(find.text('0.00 USDT'), findsOneWidget);
    });

    testWidgets('超长字段在小屏下可滚动，不溢出', (tester) async {
      tester.view.physicalSize = const Size(360, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCorporateActionDetailPage(
              item: ended(3), repository: MSXCorporateActionFakeRepository()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
          find.byKey(const ValueKey('corporate_action_detail_scroll')),
          const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('2026-10-15 09:05:12'), findsOneWidget);
    });
  });

  group('跳转', () {
    Future<GoRouter> mountRouter(WidgetTester tester,
        {String initial =
            MSXCorporateActionRouters.corporateActionPath}) async {
      final router = GoRouter(
        initialLocation: initial,
        routes: MSXCorporateActionRouters.routersList,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('进行中列表点击记录进入对应详情，返回后回到列表', (tester) async {
      final router = await mountRouter(tester);
      await tester.tap(
          find.byKey(const ValueKey('corporate_action_tap_mock-ongoing-2')));
      await tester.pumpAndSettle();
      expect(router.location, MSXCorporateActionRouters.detailPath);
      expect(find.byType(MSXCorporateActionDetailPage), findsOneWidget);
      expect(find.text('微软 MSFT.M'), findsOneWidget);
      expect(find.text('待派息'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionPage), findsOneWidget);
      expect(find.byType(MSXCorporateActionDetailPage), findsNothing);
    });

    testWidgets('已结束列表点击记录进入详情，字段对应所点击的记录', (tester) async {
      await mountRouter(tester);
      await tester.tap(find.text('已结束'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('corporate_action_tap_mock-ended-2')));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCorporateActionDetailPage), findsOneWidget);
      expect(find.text('合股比例'), findsOneWidget);
      expect(find.text('10:1'), findsOneWidget);
    });

    testWidgets('详情页右上角规则图标进入规则说明页', (tester) async {
      final router = await mountRouter(tester);
      await tester.tap(
          find.byKey(const ValueKey('corporate_action_tap_mock-ongoing-1')));
      await tester.pumpAndSettle();
      await tester.tap(
          find.byKey(const ValueKey('corporate_action_detail_rule_button')));
      await tester.pumpAndSettle();
      expect(router.location, MSXCorporateActionRouters.rulesPath);
      expect(find.byType(MSXCorporateActionRulesPage), findsOneWidget);
    });

    testWidgets('直接打开详情路径但没有携带记录时回到公司行动主页，不崩溃', (tester) async {
      await mountRouter(tester, initial: MSXCorporateActionRouters.detailPath);
      expect(find.byType(MSXCorporateActionDetailPage), findsNothing);
      expect(find.byType(MSXCorporateActionPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
