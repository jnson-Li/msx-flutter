import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget host(Widget child, {bool dark = false, Locale? locale}) => MSXAppTheme(
        theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
        child: MaterialApp(
          locale: locale ?? const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Column(children: [const Spacer(), child])),
        ),
      );

  Future<void> mount(
    WidgetTester tester, {
    required bool halted,
    MSXKlineMarketType market = MSXKlineMarketType.stock,
    bool dark = false,
    Locale? locale,
    List<int>? taps,
  }) async {
    final counter = taps ?? <int>[];
    await tester.pumpWidget(host(
      MSXKLineBottomActionWidget(
        marketType: market,
        symbol: 'aapl_usdt',
        isEnableWarning: false,
        tradeHalted: halted,
        onBuy: () => counter.add(1),
      ),
      dark: dark,
      locale: locale,
    ));
    await tester.pumpAndSettle();
  }

  Finder button() => find.byType(MSXGeneralButton);

  bool tappable(WidgetTester tester) =>
      tester
          .widget<GestureDetector>(find.descendant(
              of: button(), matching: find.byKey(MSXGeneralButton.tapKey)))
          .onTap !=
      null;

  BoxDecoration decorationOf(WidgetTester tester) => tester
      .widget<AnimatedContainer>(find.descendant(
          of: button(), matching: find.byType(AnimatedContainer)))
      .decoration! as BoxDecoration;

  testWidgets('未停牌：按钮文案为「交易」，可点击并触发回调', (tester) async {
    final taps = <int>[];
    await mount(tester, halted: false, taps: taps);

    expect(find.text('交易'), findsOneWidget);
    expect(find.text('暂停交易'), findsNothing);
    expect(tester.widget<MSXGeneralButton>(button()).enabled, isTrue);
    expect(tappable(tester), isTrue);
    await tester.tap(button());
    await tester.pumpAndSettle();
    expect(taps, hasLength(1));
  });

  testWidgets('停牌：按钮置灰、文案改为「暂停交易」，点击不触发回调', (tester) async {
    final taps = <int>[];
    await mount(tester, halted: true, taps: taps);

    expect(find.text('暂停交易'), findsOneWidget);
    expect(find.text('交易'), findsNothing);
    expect(tester.widget<MSXGeneralButton>(button()).enabled, isFalse);
    expect(tappable(tester), isFalse);

    await tester.tap(button(), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('停牌态使用设计系统禁用色：亮色与暗色均与 MSXGeneralButtonVisual 一致', (tester) async {
    for (final dark in [false, true]) {
      await mount(tester, halted: true, dark: dark);
      final colors = tester.element(button()).cvColors();
      final expected = MSXGeneralButtonVisual.resolve(
        colors: colors,
        style: MSXGeneralButtonStyle.primary,
        enabled: false,
        pressed: false,
      );
      expect(decorationOf(tester).color, expected.background,
          reason: 'dark=$dark');
      expect(expected.background, colors.btnSoft, reason: 'dark=$dark');
    }
  });

  testWidgets('停牌按钮尺寸、圆角与未停牌一致，只改变颜色和文案', (tester) async {
    await mount(tester, halted: false);
    final normalSize = tester.getSize(button());
    final normalRadius = decorationOf(tester).borderRadius;

    await mount(tester, halted: true);
    expect(tester.getSize(button()), normalSize);
    expect(tester.getSize(button()).height, 40);
    expect(decorationOf(tester).borderRadius, normalRadius);
  });

  testWidgets('所有支持语言：停牌文案使用各语言的「暂停交易」词条且不为空', (tester) async {
    for (final locale in Lt.supportedLocales) {
      await mount(tester, halted: true, locale: locale);
      final l10n = Lt.of(tester.element(button()));
      expect(l10n.pause_trade, isNotEmpty, reason: '$locale');
      expect(find.text(l10n.pause_trade), findsOneWidget, reason: '$locale');
      expect(find.text(l10n.home_trade), findsNothing, reason: '$locale');
    }
  });

  for (final market in [
    MSXKlineMarketType.spot,
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType,
  ]) {
    testWidgets('${market.name}：组件只按参数展示，由调用方决定是否传入停牌', (tester) async {
      final taps = <int>[];
      await mount(tester, halted: true, market: market, taps: taps);
      expect(tappable(tester), isFalse);
      await tester.tap(button(), warnIfMissed: false);
      expect(taps, isEmpty);
    });
  }

  testWidgets('默认不停牌：不传 tradeHalted 时保持原有行为', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(host(MSXKLineBottomActionWidget(
      marketType: MSXKlineMarketType.stock,
      symbol: 'aapl_usdt',
      isEnableWarning: false,
      onBuy: () => taps.add(1),
    )));
    await tester.pumpAndSettle();
    expect(tester.widget<MSXGeneralButton>(button()).enabled, isTrue);
    await tester.tap(button());
    expect(taps, hasLength(1));
  });

  group('行情 ss 是否停牌', () {
    test('只有 HALTED 算停牌，大小写和首尾空白不影响', () {
      for (final value in [
        'HALTED',
        'halted',
        'Halted',
        ' HALTED ',
        '\tHALTED\n'
      ]) {
        expect(msxRwaTickerIsHalted(value), isTrue, reason: '"$value"');
      }
    });

    test('其他时段、缺失值和未知值都不算停牌，避免误禁用交易', () {
      for (final value in [
        null,
        '',
        '   ',
        'REGULAR',
        'PRE_MARKET',
        'POST_MARKET',
        'CLOSED',
        'UNKNOWN',
        'HALT',
        'HALTED_X',
        'true',
        '1',
      ]) {
        expect(msxRwaTickerIsHalted(value), isFalse, reason: '"$value"');
      }
    });
  });
}
