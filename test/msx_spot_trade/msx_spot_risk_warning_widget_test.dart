import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_risk_warning_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget buildTestApp({
    required MSXTradeRiskWaringItem item,
    required bool isDarkOverride,
    required VoidCallback onClose,
  }) {
    return MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        Lt.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXSpotRiskWarningWidget(
          tradeRiskWaringItem: item,
          isDarkOverride: isDarkOverride,
          callback: onClose,
        ),
      ),
    );
  }

  group('MSXSpotRiskWarningWidget 休市提醒对齐样式测试', () {
    testWidgets('Light 模式背景、圆角、字号与颜色均与休市提醒横幅一致，并支持关闭回调', (tester) async {
      bool closed = false;
      final item = MSXTradeRiskWaringItem(
        content: '当前币种存在较高波动风险，请注意仓位控制。',
        tipsType: 2,
      );

      await tester.pumpWidget(
        buildTestApp(
          item: item,
          isDarkOverride: false,
          onClose: () => closed = true,
        ),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find.byKey(const ValueKey('msx_spot_risk_warning_banner')),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, MSXKlineStockNoticeBanner.lightBackgroundColor);
      expect(decoration.borderRadius, BorderRadius.circular(8));

      final richText = tester.widget<EasyRichText>(
        find.descendant(
          of: find.byKey(const ValueKey('msx_spot_risk_warning_banner')),
          matching: find.byType(EasyRichText),
        ),
      );
      expect(richText.defaultStyle?.fontSize, 12);
      expect(richText.defaultStyle?.fontWeight, FontWeight.w400);
      expect(richText.defaultStyle?.height, 18 / 12);
      expect(
        richText.defaultStyle?.color,
        MSXKlineStockNoticeBanner.lightTextColor,
      );

      expect(
        tester
            .getSize(find.byKey(const ValueKey('msx_spot_risk_warning_icon')))
            .height,
        18,
      );

      await tester.tap(
        find.byKey(const ValueKey('msx_spot_risk_warning_close_button')),
      );
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('Dark 模式使用 #361B06 背景与纯白 12px 文案', (tester) async {
      final item = MSXTradeRiskWaringItem(
        content: '暗色模式币种风险提示内容。',
        link: 'https://msx.com/risk',
        tipsType: 3,
      );

      await tester.pumpWidget(
        buildTestApp(
          item: item,
          isDarkOverride: true,
          onClose: () {},
        ),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find.byKey(const ValueKey('msx_spot_risk_warning_banner')),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, MSXKlineStockNoticeBanner.darkBackgroundColor);

      final richText = tester.widget<EasyRichText>(
        find.descendant(
          of: find.byKey(const ValueKey('msx_spot_risk_warning_banner')),
          matching: find.byType(EasyRichText),
        ),
      );
      expect(
        richText.defaultStyle?.color,
        MSXKlineStockNoticeBanner.darkTextColor,
      );
    });
  });
}
