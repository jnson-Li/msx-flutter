import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show appInfoProvider;
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_page_layout.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_info_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_app_info_widget.dart';
import 'package:msx/msx_widgets/msx_button.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
  });

  // 使用正式图表、行情统计及操作按钮，隔离页面业务 Controller 的 HTTP/WS。
  // 同一窗口改变左右安全区时，图表与统计跟随正文收窄，导航不能重复扣减边距。
  for (final market in [
    MSXKlineMarketType.spot,
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.stock,
    MSXKlineMarketType.onChainType,
  ]) {
    testWidgets('$market K线统计和图表避让侧边区域，导航及底部按钮可点击', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
      var shareTaps = 0;
      var tradeTaps = 0;
      var infoTaps = 0;
      final bars = [
        for (var i = 0; i < 20; i++)
          KLineEntity.fromCustom(
            open: 2270,
            close: 2271,
            high: 2272,
            low: 2269,
            vol: 1,
            amount: 1,
            time: 1700000000000 + i * 900000,
          )
      ];

      for (final window in const [
        MapEntry(466.0, EdgeInsets.only(top: 24, right: 84, bottom: 34)),
        MapEntry(466.0, EdgeInsets.only(top: 24, bottom: 34)),
        MapEntry(951.0, EdgeInsets.only(top: 24, left: 64, bottom: 34)),
        MapEntry(951.0, EdgeInsets.only(top: 24, left: 20, right: 64, bottom: 34)),
      ]) {
        final width = window.key;
        final padding = window.value;
        final shareGap = width == 466 ? 16 : 24;
        final size = Size(width, 900);
        tester.view.physicalSize = size;
        await tester.pumpWidget(ProviderScope(
            child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(
                size: size,
                padding: padding,
                viewPadding: padding),
            child: Scaffold(
                body: MSXKlinePageLayout(
              child: Column(key: const ValueKey('content'), children: [
                SizedBox(height: padding.top),
                MSXJCAppBar(
                  spaceBar: false,
                  isDark: false,
                  backIconShow: false,
                  titleWidgetCenter: true,
                  titleWidget: const Text('ETH/USDT'),
                  actions: [
                    TextButton(
                      key: const ValueKey('share'),
                      onPressed: () => shareTaps++,
                      child: const Text('分享'),
                    )
                  ],
                ),
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      const Expanded(child: Text('2,270.81', maxLines: 1)),
                      MSXMarketInfoWidget(
                        stacked: true,
                        item1Title: '24h最高价',
                        item1Value: '2300.00',
                        onTapItem1: () => infoTaps++,
                        item2Title: '24h最低价',
                        item2Value: '2200.00',
                        item3Title: '24h VOL(ETH)',
                        item3Value: '1000',
                        item4Title: '24h VOL(USD)',
                        item4Value: '1996.5万',
                      ),
                    ])),
                Expanded(
                    child: SingleChildScrollView(
                  child: SizedBox(
                    height: 400,
                    width: double.infinity,
                    child: MSXKlineChartWidget(
                      isLoading: false,
                      pricePrecision: 2,
                      secondaryCharts: const [],
                      klineDatas: bars,
                    ),
                  ),
                )),
                SizedBox(
                  height: 72 + padding.bottom,
                  child: MSXKLineBottomActionWidget(
                    marketType: market,
                    symbol: 'eth_usdt',
                    isSpot: false,
                    onBuy: () => tradeTaps++,
                  ),
                ),
              ]),
            )),
          ),
        )));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final content = tester.getRect(find.byKey(const ValueKey('content')));
        expect(content.left, padding.left);
        expect(content.right, width - padding.right);
        expect(content.top, 0);
        expect(content.height, 900);
        final chart = tester.getRect(find.byType(KChartWidget));
        expect(chart.left, content.left);
        expect(chart.width, content.width);
        expect(chart.height, 400);
        final value = tester.getRect(find.text('2300.00'));
        expect(value.right, lessThanOrEqualTo(content.right - 16));
        final share = tester.getRect(find.byKey(const ValueKey('share')));
        expect(share.right, content.right - shareGap);
        final tradeFinder = find.byWidgetPredicate(
            (widget) => widget is MSXGeneralButton && !widget.onlyIcon);
        final trade = tester.getRect(tradeFinder);
        expect(tester.getRect(find.byType(MSXGeneralButton).first).left,
            content.left + 16);
        expect(trade.left, greaterThanOrEqualTo(content.left + 16));
        expect(trade.right, content.right - 16);
        await tester.tap(find.byKey(const ValueKey('share')));
        await tester.tap(find.text('2300.00'));
        await tester.tap(tradeFinder);
        await tester.tapAt(chart.center);
        // 十字线会持续闪烁，等待交互帧完成即可，不能等待所有动画停止。
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      }
      expect(shareTaps, 4);
      expect(infoTaps, 4);
      expect(tradeTaps, 4);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
