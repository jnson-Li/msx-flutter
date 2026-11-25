import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:text_scroll/text_scroll.dart';

/// 服务端文案（C-4 `banner.text`）：与本地化模板文案不同，用来区分展示的是哪一种。
const _serverText = '公司行动提醒：AAPL（AAPL.M）将于美东时间 2026-11-20 执行 1:4 拆股。'
    '期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mount(
    WidgetTester tester, {
    String text = _serverText,
    bool dark = false,
    double width = 390,
    Locale locale = const Locale('zh', 'CN'),
    Widget? banner,
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: banner ?? MSXCorporateActionNoticeBanner.text(text: text),
            ),
          ),
        ),
      ),
    ));
    // 跑马灯带周期计时器，不能 pumpAndSettle
    await tester.pump();
  }

  /// 卸载并推进时间，让跑马灯的延迟与周期计时器全部结束
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('直接展示服务端文案，原样显示不做拼接', (tester) async {
    await mount(tester);
    expect(find.text(_serverText), findsOneWidget);
    await finish(tester);
  });

  testWidgets('服务端文案换成任意语言和内容都原样展示，不套用本地化模板', (tester) async {
    const english =
        'Corporate action notice: AAPL will split 1:4. Trading is halted.';
    await mount(tester, text: english, locale: const Locale('en'));
    expect(find.text(english), findsOneWidget);
    expect(find.textContaining('公司行动提醒'), findsNothing);
    await finish(tester);
  });

  testWidgets('样式与模板用法一致：高 32、内边距 16/8、12 号字、跑马灯', (tester) async {
    await mount(tester);
    final banner = find.byType(MSXCorporateActionNoticeBanner);
    expect(tester.getSize(banner).height, 32);
    expect(tester.getSize(banner).width, 390);
    final container = tester.widget<Container>(
        find.descendant(of: banner, matching: find.byType(Container)));
    expect(container.padding,
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8));
    expect(find.byType(TextScroll), findsOneWidget);
    final text = tester.widget<Text>(find.text(_serverText));
    expect(text.style?.fontSize, 12);
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    await finish(tester);
  });

  testWidgets('亮色 #FFFAEB 底 #0D0E0F 字，暗色 #361B06 底 #F2F4F6 字', (tester) async {
    await mount(tester);
    final light = MSXColors.light();
    var container = tester.widget<Container>(find.descendant(
        of: find.byType(MSXCorporateActionNoticeBanner),
        matching: find.byType(Container)));
    expect(container.color, light.bgOrange);
    expect(container.color, const Color(0xFFFFFAEB));
    expect(tester.widget<Text>(find.text(_serverText)).style?.color,
        const Color(0xFF0D0E0F));
    await finish(tester);

    await mount(tester, dark: true);
    container = tester.widget<Container>(find.descendant(
        of: find.byType(MSXCorporateActionNoticeBanner),
        matching: find.byType(Container)));
    expect(container.color, const Color(0xFF361B06));
    expect(tester.widget<Text>(find.text(_serverText)).style?.color,
        const Color(0xFFF2F4F6));
    await finish(tester);
  });

  testWidgets('窄屏下文案超出宽度也不溢出，高度保持 32', (tester) async {
    await mount(tester, width: 200);
    expect(tester.takeException(), isNull);
    expect(
        tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).height, 32);
    await finish(tester);
  });

  testWidgets('原有模板用法不受影响：仍按类型拼接本地化文案', (tester) async {
    await mount(
      tester,
      banner: const MSXCorporateActionNoticeBanner(
        type: MSXCorporateActionNoticeType.split,
        companyName: '苹果',
        symbol: 'AAPL',
        executeTime: '2026年10月13日 04:00',
        ratio: '1:10',
      ),
    );
    expect(
        find.text('公司行动提醒：苹果（AAPL）将于美东时间 2026年10月13日 04:00 执行 1:10 拆股。'
            '拆股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。'),
        findsOneWidget);
    await finish(tester);
  });
}
