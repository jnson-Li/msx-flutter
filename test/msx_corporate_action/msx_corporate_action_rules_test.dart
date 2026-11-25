import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_rules_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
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

  Future<void> mountRules(
    WidgetTester tester, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const MSXCorporateActionRulesPage(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  const splitTitle = '1.拆股与合股规则';
  const splitContent =
      '美东时间除权日盘前（04:00起）系统将自动停牌、冻结划转并撤销未成交挂单；合股产生的零碎股将按除权前收盘折算价自动结算为USDT 发放；调账及K 线前复权完成后自动恢复交易。';
  const dividendTitle = '2.现金派息规则';
  const dividendContent =
      '除权日（Ex-Date）盘前持有股票即可获得派息资格（状态为「待派息」）；派息日（PayDate）上游资金核对到账后，按 30% 默认预扣税率扣税并自动发放 USDT。';

  group('规则说明页内容与样式', () {
    testWidgets('标题栏居中显示「公司规则说明」，两段规则文案与设计稿逐字一致', (tester) async {
      await mountRules(tester);
      expect(find.text('公司规则说明'), findsOneWidget);
      expect(tester.getCenter(find.text('公司规则说明')).dx, closeTo(195, 1));
      expect(find.text(splitTitle), findsOneWidget);
      expect(find.text(splitContent), findsOneWidget);
      expect(find.text(dividendTitle), findsOneWidget);
      expect(find.text(dividendContent), findsOneWidget);
    });

    testWidgets('字号、字重、颜色对齐设计稿：标题 15 中粗主色，正文 14 次要色', (tester) async {
      await mountRules(tester);
      final light = MSXColors.light();
      for (final t in [splitTitle, dividendTitle]) {
        final style = tester.widget<Text>(find.text(t)).style!;
        expect(style.fontSize, 15, reason: t);
        expect(style.fontWeight, FontWeight.w500, reason: t);
        expect(style.color, light.textFirst, reason: t);
        expect(style.color, const Color(0xFF0D0E0F), reason: t);
        expect(style.height, 1.3, reason: t);
      }
      for (final t in [splitContent, dividendContent]) {
        final style = tester.widget<Text>(find.text(t)).style!;
        expect(style.fontSize, 14, reason: t);
        expect(style.fontWeight, FontWeight.w400, reason: t);
        expect(style.color, light.textSecond, reason: t);
        expect(style.color, const Color(0xFF87909F), reason: t);
        expect(style.height, 1.3, reason: t);
      }
    });

    testWidgets('间距对齐设计稿：左右 16、上 24、标题与正文 8、两段之间 24', (tester) async {
      await mountRules(tester);
      final scroll = tester.getTopLeft(
          find.byKey(const ValueKey('corporate_action_rules_scroll')));
      // 内容从标题栏下方开始，第一行标题距滚动区顶部 24
      final firstTitle = tester.getTopLeft(find.text(splitTitle));
      expect(firstTitle.dy - scroll.dy, closeTo(24, 0.5));
      expect(firstTitle.dx, closeTo(16, 0.5));

      // 标题底部到正文顶部 8
      final titleBottom = tester.getBottomLeft(find.text(splitTitle)).dy;
      final contentTop = tester.getTopLeft(find.text(splitContent)).dy;
      expect(contentTop - titleBottom, closeTo(8, 0.5));

      // 第一段正文底部到第二段标题顶部 24
      final contentBottom = tester.getBottomLeft(find.text(splitContent)).dy;
      final secondTop = tester.getTopLeft(find.text(dividendTitle)).dy;
      expect(secondTop - contentBottom, closeTo(24, 0.5));

      // 正文宽度 = 屏宽 390 - 左右各 16 = 358
      expect(tester.getSize(find.text(splitContent)).width, closeTo(358, 0.5));
    });

    testWidgets('内容超出一屏时可滚动，不溢出', (tester) async {
      await mountRules(tester, size: const Size(390, 300));
      expect(tester.takeException(), isNull);
      final scroll =
          find.byKey(const ValueKey('corporate_action_rules_scroll'));
      await tester.drag(scroll, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // 滚到底后第二段正文可见
      expect(find.text(dividendContent), findsOneWidget);
    });
  });

  testWidgets('暗色：标题 #F2F4F6、正文 #87909F、背景 #111214', (tester) async {
    await mountRules(tester, dark: true);
    final dark = MSXColors.dark();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, dark.bgFirst);
    expect(scaffold.backgroundColor, const Color(0xFF111214));
    expect(tester.widget<Text>(find.text(splitTitle)).style?.color,
        const Color(0xFFF2F4F6));
    expect(tester.widget<Text>(find.text(splitContent)).style?.color,
        const Color(0xFF87909F));
    expect(tester.widget<Text>(find.text(dividendTitle)).style?.color,
        dark.textFirst);
  });

  _punctuationTests();

  group('多语言', () {
    testWidgets('英文：标题与两段文案', (tester) async {
      await mountRules(tester, locale: const Locale('en'));
      expect(find.text('Corporate Action Rules'), findsOneWidget);
      expect(find.text('1. Split and reverse split rules'), findsOneWidget);
      expect(find.text('2. Cash dividend rules'), findsOneWidget);
      expect(
          find.textContaining('default 30% withholding tax'), findsOneWidget);
      expect(find.textContaining('04:00 ET'), findsOneWidget);
    });

    testWidgets('所有支持语言：标题、两段规则都非空、互不相同、无残留占位符且不溢出', (tester) async {
      for (final locale in Lt.supportedLocales) {
        await tester.pumpWidget(const SizedBox());
        await mountRules(tester, locale: locale);
        final texts = [
          for (final t in tester.widgetList<Text>(find.byType(Text)))
            t.data ?? '',
        ].where((t) => t.isNotEmpty).toList();
        // 标题栏 1 + 两段标题 2 + 两段正文 2
        expect(texts.length, greaterThanOrEqualTo(5), reason: '$locale');
        expect(texts.toSet().length, texts.length, reason: '$locale 文案重复');
        for (final text in texts) {
          expect(text.contains('{'), isFalse, reason: '$locale: $text');
        }
        // 每种语言的两段正文都提到 30% 预扣税和 04:00 这两个关键数值
        expect(texts.any((t) => t.contains('30')), isTrue, reason: '$locale');
        expect(texts.any((t) => t.contains('04:00')), isTrue,
            reason: '$locale');
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });
  });

  group('入口跳转', () {
    testWidgets('点击公司行动页右上角规则图标进入规则说明页，返回后回到公司行动页', (tester) async {
      final router = GoRouter(
        initialLocation: MSXCorporateActionRouters.corporateActionPath,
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
      expect(find.byType(MSXCorporateActionPage), findsOneWidget);
      expect(find.byType(MSXCorporateActionRulesPage), findsNothing);

      await tester
          .tap(find.byKey(const ValueKey('corporate_action_rule_button')));
      await tester.pumpAndSettle();
      expect(router.location, MSXCorporateActionRouters.rulesPath);
      expect(find.byType(MSXCorporateActionRulesPage), findsOneWidget);
      expect(find.text('公司规则说明'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(router.location, MSXCorporateActionRouters.corporateActionPath);
      expect(find.byType(MSXCorporateActionPage), findsOneWidget);
      expect(find.byType(MSXCorporateActionRulesPage), findsNothing);
    });

    testWidgets('规则页路径固定，直接打开不依赖登录态', (tester) async {
      expect(MSXCorporateActionRouters.rulesPath, '/corporate-action/rules');
      final router = GoRouter(
        initialLocation: MSXCorporateActionRouters.rulesPath,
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
      expect(find.byType(MSXCorporateActionRulesPage), findsOneWidget);
    });
  });
}

/// 中日繁韩等东亚语言的公司行动文案必须使用本语言的全角标点，
/// 避免半角括号、分号混入（设计稿评审中发现过中文文案混用的问题）。
void _punctuationTests() {
  testWidgets('简体、繁体中文与日语：公司行动文案的括号与分号使用全角', (tester) async {
    final keys = <String>[
      'corporate_action_type_split_ratio',
      'corporate_action_type_reverse_split_ratio',
      'corporate_action_withholding_tax_note',
      'corporate_action_rules_split_content',
      'corporate_action_rules_dividend_content',
      'corporate_action_note_position_change',
      'corporate_action_note_expected_payout',
      'corporate_action_note_expected_payout_no_amount',
    ];
    for (final locale in const [
      Locale('zh', 'CN'),
      Locale('zh', 'TW'),
      Locale('ja'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      late Lt l10n;
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(builder: (context) {
          l10n = Lt.of(context);
          return const SizedBox();
        }),
      ));
      await tester.pumpAndSettle();
      final values = <String>[
        l10n.corporate_action_type_split_ratio('1:10'),
        l10n.corporate_action_type_reverse_split_ratio('10:1'),
        l10n.corporate_action_withholding_tax_note('30'),
        l10n.corporate_action_rules_split_content,
        l10n.corporate_action_rules_dividend_content,
        l10n.corporate_action_note_position_change('100', '10'),
        l10n.corporate_action_note_expected_payout('175.00', 'USDT', '10-15'),
        l10n.corporate_action_note_expected_payout_no_amount('10-15'),
      ];
      expect(values.length, keys.length);
      for (var i = 0; i < values.length; i++) {
        expect(RegExp(r'[()]').hasMatch(values[i]), isFalse,
            reason: '$locale ${keys[i]} 含半角括号：${values[i]}');
        expect(values[i].contains(';'), isFalse,
            reason: '$locale ${keys[i]} 含半角分号：${values[i]}');
      }
    }
  });
}
