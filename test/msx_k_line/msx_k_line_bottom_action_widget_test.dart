import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget host(Widget child) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Column(children: [const Spacer(), child])),
      );

  /// 按钮实际渲染出的背景与圆角来自 MSXGeneralButton 内部的 AnimatedContainer
  BoxDecoration decorationOf(WidgetTester tester, Finder button) {
    final container = tester.widget<AnimatedContainer>(
      find.descendant(of: button, matching: find.byType(AnimatedContainer)),
    );
    return container.decoration! as BoxDecoration;
  }

  // 普通现货、RWA 现货（stock）及各类合约统一暂停预警，交易入口与回调保留。
  for (final market in [
    MSXKlineMarketType.spot,
    MSXKlineMarketType.stock,
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.deUType,
    MSXKlineMarketType.deCType,
    MSXKlineMarketType.simUType,
    MSXKlineMarketType.simCType,
    MSXKlineMarketType.forceType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('${market.name} K 线底部隐藏预警且交易按钮铺满可用宽度', (tester) async {
      var warningTaps = 0;
      var tradeTaps = 0;
      await tester.pumpWidget(host(MSXKLineBottomActionWidget(
        marketType: market,
        symbol: 'btc_usdt',
        // 现货页当前不支持杠杆入口，合约入口已按设计稿移除
        isLever: false,
        isSpot: false,
        onBuy: () => tradeTaps++,
        onEarlyWarning: () => warningTaps++,
      )));
      await tester.pumpAndSettle();

      final buttons = find.byType(MSXGeneralButton);
      expect(buttons, findsOneWidget);
      expect(find.byType(MSXGeneralButtonIcon), findsNothing);

      final tradeButton = tester.widget<MSXGeneralButton>(buttons);
      expect(tradeButton.onlyIcon, isFalse);
      expect(tradeButton.style, MSXGeneralButtonStyle.primary);
      expect(tradeButton.size, MSXGeneralButtonSize.s40);
      expect(tradeButton.expanded, isTrue);
      expect(tester.getSize(buttons).width,
          tester.getSize(find.byType(Scaffold)).width - 32);
      await tester.tap(buttons);
      await tester.pumpAndSettle();
      expect(tradeTaps, 1);
      expect(warningTaps, 0);
      expect(tester.takeException(), isNull);
    });
  }

  for (final screenWidth in [320.0, 430.0]) {
    testWidgets('底部交易按钮在 $screenWidth 宽屏幕保持 40 高、圆角和两侧留白 16', (tester) async {
      tester.view.physicalSize = Size(screenWidth, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(host(MSXKLineBottomActionWidget(
        marketType: MSXKlineMarketType.spot,
        symbol: 'btc_usdt',
        onBuy: () {},
        onEarlyWarning: () {},
      )));
      await tester.pumpAndSettle();

      final buttons = find.byType(MSXGeneralButton);
      expect(buttons, findsOneWidget);
      expect(tester.getSize(buttons), Size(screenWidth - 32, 40));
      expect(tester.getTopLeft(buttons).dx, 16);
      expect(screenWidth - tester.getTopRight(buttons).dx, 16);

      // 交易按钮沿用设计系统圆角；删除预警后不残留图标间距。
      expect(
        decorationOf(tester, buttons).borderRadius,
        BorderRadius.circular(40),
      );

      expect(
        find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.width == 12),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate((widget) =>
            widget is Padding && widget.padding == const EdgeInsets.all(16)),
        findsOneWidget,
      );
    });
  }

  testWidgets('底部按钮组使用设计系统按钮色，与设计稿 token 取值一致', (tester) async {
    await tester.pumpWidget(host(MSXKLineBottomActionWidget(
      marketType: MSXKlineMarketType.spot,
      symbol: 'btc_usdt',
      onBuy: () {},
      onEarlyWarning: () {},
    )));
    await tester.pumpAndSettle();

    // 无主题包裹时取浅色主题，正对应设计稿的浅色态
    final colors = MSXColors.light();
    expect(colors.btnSoft, const Color(0xFFF2F4F6));
    expect(colors.btnPrimary, const Color(0xFF18191C));
    expect(colors.textInverseMain, const Color(0xFFF2F4F6));

    final buttons = find.byType(MSXGeneralButton);
    expect(buttons, findsOneWidget);
    expect(decorationOf(tester, buttons).color, colors.btnPrimary);
  });

  testWidgets('杠杆市场保留预警和交易按钮各自的回调', (tester) async {
    var warningTaps = 0;
    var buyTaps = 0;
    await tester.pumpWidget(host(MSXKLineBottomActionWidget(
      marketType: MSXKlineMarketType.margin,
      symbol: 'btc_usdt',
      onBuy: () => buyTaps++,
      onEarlyWarning: () => warningTaps++,
    )));
    await tester.pumpAndSettle();

    final buttons = find.byType(MSXGeneralButton);
    await tester.tap(buttons.at(0));
    await tester.pumpAndSettle();
    expect(warningTaps, 1);
    expect(buyTaps, 0);

    await tester.tap(buttons.at(1));
    await tester.pumpAndSettle();
    expect(buyTaps, 1);
    expect(warningTaps, 1);
  });

  testWidgets('杠杆 K 线保留现货入口，仍按圆形图标按钮渲染', (tester) async {
    await tester.pumpWidget(host(MSXKLineBottomActionWidget(
      marketType: MSXKlineMarketType.margin,
      symbol: 'btc_usdt',
      isSpot: true,
      onBuy: () {},
      onSpot: () {},
      onEarlyWarning: () {},
    )));
    await tester.pumpAndSettle();

    final buttons = find.byType(MSXGeneralButton);
    expect(buttons, findsNWidgets(3));
    expect(tester.widget<MSXGeneralButton>(buttons.at(1)).onlyIcon, isTrue);
    expect(tester.getSize(buttons.at(1)), const Size(40, 40));
    expect(tester.widget<MSXGeneralButton>(buttons.at(2)).expanded, isTrue);
  });

  testWidgets('股票和链上 K 线不展示预警，只保留交易按钮', (tester) async {
    await tester.pumpWidget(host(MSXKLineBottomActionWidget(
      marketType: MSXKlineMarketType.stock,
      symbol: '',
      isEnableWarning: false,
      onBuy: () {},
    )));
    await tester.pumpAndSettle();

    final buttons = find.byType(MSXGeneralButton);
    expect(buttons, findsOneWidget);
    expect(tester.widget<MSXGeneralButton>(buttons).expanded, isTrue);
    expect(
        find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.width == 12),
        findsNothing);
  });
}
