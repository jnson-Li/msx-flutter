import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:text_scroll/text_scroll.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  /// 挂载横幅：按需指定亮暗主题、语言和容器宽度（设计稿宽度 390）
  Future<void> mount(
    WidgetTester tester, {
    MSXCorporateActionNoticeType type = MSXCorporateActionNoticeType.split,
    String ratio = '1:10',
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
    double width = 390,
  }) async {
    await tester.pumpWidget(
      MSXAppTheme(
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
                child: MSXCorporateActionNoticeBanner(
                  type: type,
                  companyName: '苹果',
                  symbol: 'AAPL',
                  executeTime: '2026年10月13日 04:00',
                  ratio: ratio,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // 跑马灯带有周期计时器，不能 pumpAndSettle；只推进一帧让首次布局完成
    await tester.pump();
  }

  /// 测试结尾调用：卸载组件并推进时间，让跑马灯的延迟与周期计时器全部结束，
  /// 避免 flutter_test 报告 pending timer。
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  Container bannerContainer(WidgetTester tester) => tester.widget<Container>(
        find.descendant(
          of: find.byType(MSXCorporateActionNoticeBanner),
          matching: find.byType(Container),
        ),
      );

  const splitText = '公司行动提醒：苹果（AAPL）将于美东时间 2026年10月13日 04:00 执行 1:10 拆股。'
      '拆股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。';
  const reverseSplitText = '公司行动提醒：苹果（AAPL）将于美东时间 2026年10月13日 04:00 执行 10:1 合股。'
      '合股期间将暂停交易，届时所有未成交挂单将自动撤销，请您提前做好安排。';

  testWidgets('拆股文案按传入的公司名、代码、时间和比例渲染', (tester) async {
    await mount(tester);
    expect(find.text(splitText), findsOneWidget);
    await finish(tester);
  });

  testWidgets('合股文案使用合股模板与对应比例', (tester) async {
    await mount(
      tester,
      type: MSXCorporateActionNoticeType.reverseSplit,
      ratio: '10:1',
    );
    expect(find.text(reverseSplitText), findsOneWidget);
    expect(find.text(splitText), findsNothing);
    await finish(tester);
  });

  testWidgets('设计稿尺寸：高度 32、内边距 16/8、12 号字、跑马灯单行', (tester) async {
    await mount(tester);
    expect(
        tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).height, 32);
    expect(
        tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).width, 390);
    expect(
      bannerContainer(tester).padding,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
    final text = tester.widget<Text>(find.text(splitText));
    // 跑马灯模式：不再使用省略号，也不限制为带 ellipsis 的静态单行
    expect(find.byType(TextScroll), findsOneWidget);
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(text.softWrap, isNot(true));
    expect(text.style?.fontSize, 12);
    expect(text.style?.fontWeight, FontWeight.w400);
    await finish(tester);
  });

  testWidgets('亮色使用 bgOrange/textFirst：#FFFAEB 底、#0D0E0F 字', (tester) async {
    await mount(tester);
    final light = MSXColors.light();
    expect(bannerContainer(tester).color, light.bgOrange);
    expect(bannerContainer(tester).color, const Color(0xFFFFFAEB));
    final text = tester.widget<Text>(find.text(splitText));
    expect(text.style?.color, light.textFirst);
    expect(text.style?.color, const Color(0xFF0D0E0F));
    await finish(tester);
  });

  testWidgets('暗色使用 bgOrange/textFirst：#361B06 底、#F2F4F6 字', (tester) async {
    await mount(tester, dark: true);
    final dark = MSXColors.dark();
    expect(bannerContainer(tester).color, dark.bgOrange);
    expect(bannerContainer(tester).color, const Color(0xFF361B06));
    final text = tester.widget<Text>(find.text(splitText));
    expect(text.style?.color, dark.textFirst);
    expect(text.style?.color, const Color(0xFFF2F4F6));
    await finish(tester);
  });

  testWidgets('文案超出宽度时跑马灯循环滚动，无溢出异常、高度保持 32', (tester) async {
    await mount(tester, width: 200);
    final scrollable = find.descendant(
      of: find.byType(TextScroll),
      matching: find.byType(Scrollable),
    );
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrollable).position;
    expect(position().pixels, 0);

    // 等待起始延迟，之后文案复制成两段并开始向左滚动；动画需要连续多帧，按小步推进
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(position().pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
    expect(
        tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).height, 32);

    // 第一轮滚完后必须回到起点并重新开始：偏移量先到峰值，再掉回起点，之后再次增加。
    // 一轮约需十几秒（按 30px/s 的速度滚完整句），用模拟时间小步推进直到观察到重启。
    var peak = position().pixels;
    double? resetValue;
    var advancedAgain = false;
    for (var i = 0; i < 1500 && !advancedAgain; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final pixels = position().pixels;
      if (resetValue == null) {
        if (pixels > peak) peak = pixels;
        // 明显小于峰值说明已经 jumpTo 回起点，开始第二轮前的暂停或起步阶段
        if (pixels < peak - 1) resetValue = pixels;
      } else if (pixels > resetValue + 1) {
        advancedAgain = true;
      }
    }
    expect(resetValue, isNotNull, reason: '第一轮滚完后偏移量应回到起点');
    expect(resetValue!, lessThan(peak / 2), reason: '回到的是起点附近而不是中途');
    expect(advancedAgain, isTrue, reason: '回到起点后应重新向左滚动');
    expect(tester.takeException(), isNull);
    expect(
        tester.getSize(find.byType(MSXCorporateActionNoticeBanner)).height, 32);
    await finish(tester);
  });

  testWidgets('文案在宽度内放得下时保持静止，不滚动', (tester) async {
    // 测试视图默认仅 800 宽，会把 3000 宽的容器裁掉；加宽后整句才能放进一行
    tester.view.physicalSize = const Size(4000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(tester, width: 3000);
    final scrollable = find.descendant(
      of: find.byType(TextScroll),
      matching: find.byType(Scrollable),
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);
    // 仍是原始文案，没有被复制拼接
    expect(find.text(splitText), findsOneWidget);
    await finish(tester);
  });

  testWidgets('多语言：英文与繁体中文按语言选择拆股/合股模板', (tester) async {
    await mount(tester, locale: const Locale('en'));
    expect(
      find.text(
        'Corporate action notice: 苹果 (AAPL) will execute a 1:10 stock split '
        'at 2026年10月13日 04:00 ET. Trading will be suspended during the split, '
        'and all unfilled orders will be automatically canceled. Please plan ahead.',
      ),
      findsOneWidget,
    );

    await mount(
      tester,
      locale: const Locale('zh', 'TW'),
      type: MSXCorporateActionNoticeType.reverseSplit,
      ratio: '10:1',
    );
    expect(
      find.text(
        '公司行動提醒：苹果（AAPL）將於美東時間 2026年10月13日 04:00 執行 10:1 合股。'
        '合股期間將暫停交易，屆時所有未成交掛單將自動撤銷，請您提前做好安排。',
      ),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('所有支持语言的拆股/合股文案都带入四个参数且无残留占位符', (tester) async {
    for (final locale in Lt.supportedLocales) {
      for (final type in MSXCorporateActionNoticeType.values) {
        await mount(tester, locale: locale, type: type, ratio: '3:7');
        final text = tester
            .widget<Text>(find.descendant(
              of: find.byType(MSXCorporateActionNoticeBanner),
              matching: find.byType(Text),
            ))
            .data!;
        expect(text, contains('苹果'), reason: '$locale $type');
        expect(text, contains('AAPL'), reason: '$locale $type');
        expect(text, contains('2026年10月13日 04:00'), reason: '$locale $type');
        expect(text, contains('3:7'), reason: '$locale $type');
        expect(text.contains('{'), isFalse, reason: '$locale $type');
      }
    }
    await finish(tester);
  });
}
