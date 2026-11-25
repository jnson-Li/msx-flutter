import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show appInfoProvider;
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params_state.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_trade_full_kline.dart';
import 'package:msx/msx_widgets/msx_app_info_widget.dart';

// 只隔离原生 MMKV 持久化；仍由真实 Provider 驱动指标按钮及副图重建。
class _Params extends MSXKlineDataParamsState {
  _Params()
      : super(MSXKlineDataParams(
            mainStates: [MainState.MA], secondaryStates: []));
  @override
  void updateMainStates(List<MainState> states) {
    state = MSXKlineDataParams(
        mainStates: states, secondaryStates: state?.secondaryStates);
  }

  @override
  void updateSecondaryStates(List<SecondaryState> states) {
    state = MSXKlineDataParams(
        mainStates: state?.mainStates, secondaryStates: states);
  }
}

void main() {
  setUpAll(() async => Lokalise.initMock());
  for (final market in [
    MSXKlineMarketType.spot,
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('$market 完整图表周期、指标和设置入口可用，副图不裁切', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 800);
      addTearDown(tester.view.reset);
      appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
      final params = _Params();
      final chartWidth = ValueNotifier<double>(620);
      addTearDown(chartWidth.dispose);
      var interval = MSXKlineInterval.minute15;
      var fullScreens = 0;
      var drawings = 0;
      var loads = 0;
      double? filledPrice;
      final bars = [
        for (var i = 0; i < 20; i++)
          KLineEntity.fromCustom(
            open: 10,
            high: 12,
            low: 8,
            close: 11,
            vol: 1,
            amount: 1,
            time: 1700000000000 + i * 900000,
          )
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [klineDataParamsProvider.overrideWith((ref) => params)],
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => SingleChildScrollView(
                  child: ValueListenableBuilder<double>(
                    valueListenable: chartWidth,
                    builder: (_, width, __) => SizedBox(
                      width: width,
                      child: MSXTradeFullKline(
                        marketType: market,
                        selectedInterval: interval,
                        pricePrecision: 2,
                        isLoading: false,
                        klineDatas: bars,
                        buyer1stPrice: 10,
                        seller1stPrice: 11,
                        onSelectedInterval: (value) =>
                            setState(() => interval = value),
                        onLoadMore: () => loads++,
                        onFullScreen: () => fullScreens++,
                        onDrawLine: () => drawings++,
                        onRetry: () {},
                        onCrossLinePriceChange: (value) => filledPrice = value,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final chartFinder = find.byType(MSXKChartMainWidget);
      var chart = tester.widget<MSXKChartMainWidget>(chartFinder);
      expect(chart.chartHeight, 384);
      expect(chart.showDepthChart, isFalse);
      expect(chart.klineDatas, same(bars));
      expect(find.text('EMA'), findsOneWidget);
      await tester.tap(find.text('EMA'));
      await tester.pump();
      expect(params.state?.mainStates, contains(MainState.EMA));
      final height = tester.getSize(chartFinder).height;
      await tester.tap(find.text('MACD'));
      await tester.pump();
      chart = tester.widget<MSXKChartMainWidget>(chartFinder);
      expect(chart.secondaryChartCount, 1);
      expect(tester.getSize(chartFinder).height, height + 64);
      final next = MSXKlineInterval.hour1.l10n(tester.element(chartFinder));
      await tester.tap(find.text(next).first);
      await tester.pump();
      expect(interval, MSXKlineInterval.hour1);
      final rendered =
          tester.widget<MSXKlineChartWidget>(find.byType(MSXKlineChartWidget));
      final priceFormatter =
          tester.widget<KChartWidget>(find.byType(KChartWidget)).priceNumFormat;
      expect(priceFormatter(353.4342857142851), '353.43');
      expect(rendered.buyer1stPrice, 10);
      expect(rendered.seller1stPrice, 11);
      rendered.onCrossLinePriceChange!(10.125);
      expect(filledPrice, 10.125);
      rendered.onLoadMore!();
      expect(loads, 1);
      chart.onFullScreen!();
      expect(fullScreens, 1);
      chart.onSetting!();
      await tester.pumpAndSettle();
      await tester.tap(
          find.text(Lt.of(tester.element(chartFinder)).k_line_draw_line_tool));
      await tester.pumpAndSettle();
      expect(drawings, 1);
      // 最窄展开宽度时主图仍保留至少 236；验证真实周期栏、指标及副图不溢出。
      chartWidth.value = 236;
      await tester.pump();
      expect(tester.getSize(chartFinder).width, 236);
      expect(
        tester.widget<MSXKChartMainWidget>(chartFinder).secondaryChartCount,
        1,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('完整图表加载中、空数据和失败重试均可达', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 700);
    addTearDown(tester.view.reset);
    appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
    var retries = 0;
    var failed = false;
    var loading = true;
    late StateSetter update;
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
        update = setState;
        return SingleChildScrollView(
            child: MSXTradeFullKline(
          marketType: MSXKlineMarketType.spot,
          selectedInterval: MSXKlineInterval.minute15,
          loadFailed: failed,
          isLoading: loading,
          onSelectedInterval: (_) {},
          onLoadMore: () {},
          onFullScreen: () {},
          onDrawLine: () {},
          onRetry: () => retries++,
        ));
      })),
    )));
    await tester.pump();
    expect(
        tester
            .widget<MSXKChartMainWidget>(find.byType(MSXKChartMainWidget))
            .isLoading,
        isTrue);
    expect(tester.takeException(), isNull);
    update(() => loading = false);
    await tester.pump();
    expect(find.byKey(const ValueKey('duo-full-kline-retry')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('duo-full-kline-retry')));
    await tester.pump();
    expect(retries, 1);
    update(() => failed = true);
    await tester.pump();
    final retry = find.byKey(const ValueKey('duo-full-kline-retry'));
    expect(retry, findsOneWidget);
    final failureImage =
        find.descendant(of: retry, matching: find.byType(SvgPicture));
    final loader =
        tester.widget<SvgPicture>(failureImage).bytesLoader as SvgAssetLoader;
    expect(loader.assetName, MsximageAsset.assetSvgMsxKLineLoadFailure2);
    expect(find.text(Lt.of(tester.element(retry)).kline_no_data_title),
        findsOneWidget);
    await tester.tap(retry);
    await tester.pump();
    expect(retries, 2);
    expect(tester.takeException(), isNull);
  });

  // 补充接线保护：真实页面必须把内屏标记同时传给入口和图表，
  // UI 行为则由上面的真实控件测试及交易双栏/输入测试覆盖。
  test('现货和合约页面均接入完整内屏图表，保留底部委托原调用链', () {
    for (final path in [
      'lib/msx_spot_trade/msx_spot_trade_page.dart',
      'lib/msx_home_futures/msx_futures_page_list.dart',
    ]) {
      final source = File(path).readAsStringSync();
      final start = source.indexOf('Widget _buildDuoChart(bool wide)');
      final end = source.indexOf('Widget _buildBottomMiniKline()', start);
      final wiring = source.substring(start, end);
      expect('expandedTrading: wide'.allMatches(wiring), hasLength(2),
          reason: path);
      expect(wiring, contains('position: _jcMiniKlinePosition'));
      expect(wiring, contains('expanded: miniKlineExpand'));
    }
  });
}
