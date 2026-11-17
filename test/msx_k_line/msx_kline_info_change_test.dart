import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show appInfoProvider;
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_widgets/msx_app_info_widget.dart';

void main() {
  setUpAll(() async {
    // 使用项目字体，避免测试默认等宽字体使固定宽度浮窗出现无关溢出。
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
  });
  // 通过真实图表点击和浮窗断言，覆盖选中索引、前收传递和最终显示。
  // 价格保持截取格式，涨跌幅单独四舍五入，验证两种显示规则互不影响。
  testWidgets('跳空上涨按上一根收盘价计算并忽略旧 change ratio', (tester) async {
    final bars = [
      _bar(0, open: 99, close: 100),
      _bar(1, open: 108, close: 110)
        ..change = 999
        ..ratio = 999,
    ];
    await _pumpChart(tester, bars);
    await _selectBar(tester, 1);
    _expectChange('+10.00', '+10.00%');
  });

  testWidgets('当前收高但低于前收时浮窗显示下跌', (tester) async {
    await _pumpChart(tester, [
      _bar(0, open: 349, close: 350),
      _bar(1, open: 348, close: 349),
    ]);
    await _selectBar(tester, 1);
    _expectChange('-1.00', '-0.29%');
    expect(
      tester.widget<Text>(find.text('-0.29%')).style?.color,
      ChartColors().infoWindowDnColor,
    );
  });

  testWidgets('没有上一根的首根按自身开盘价计算并四舍五入两位', (tester) async {
    await _pumpChart(tester, [_bar(0, open: 349, close: 350)]);
    await _selectBar(tester, 0);
    _expectChange('+1.00', '+0.29%');
  });

  // 用整数价格构造第三位小数的临界值，覆盖正负半入、小于半和进位。
  for (final sample in const <int, String>{
    101004: '+1.00%',
    101005: '+1.01%',
    98996: '-1.00%',
    98995: '-1.01%',
    109995: '+10.00%',
    90005: '-10.00%',
  }.entries) {
    testWidgets('涨跌幅 ${sample.value} 按两位四舍五入展示', (tester) async {
      await _pumpChart(tester, [
        _bar(0, open: 100000, close: 100000),
        _bar(1, open: 100000, close: sample.key.toDouble()),
      ]);
      await _selectBar(tester, 1);
      expect(find.text(sample.value), findsOneWidget);
    });
  }

  testWidgets('实际页面仅对涨跌幅四舍五入，价格与成交量保持截取', (tester) async {
    await Lokalise.initMock();
    appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
    // 通过实际业务包装组件检查格式化函数的接线，避免只验证测试自带配置。
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              height: 300,
              child: MSXKlineChartWidget(
                isLoading: false,
                pricePrecision: 2,
                secondaryCharts: const [],
                klineDatas: [
                  _bar(0, open: 100000, close: 100000),
                  _bar(1, open: 100000, close: 101005)..amount = 1.239,
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final chart = tester.widget<KChartWidget>(find.byType(KChartWidget));
    expect(chart.percentNumFormat?.call(1.005), '1.01');
    expect(chart.priceNumFormat(1.239), '1.23');
    expect(chart.fixedNumFormat(1.239, 2), '1.23');
    await _selectBar(tester, 1);
    _expectChange('+1,005.00', '+1.01%');
    expect(find.text('1.23'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('前收与当前收盘相等时显示零涨跌', (tester) async {
    await _pumpChart(tester, [
      _bar(0, open: 99, close: 100),
      _bar(1, open: 108, close: 100),
    ]);
    await _selectBar(tester, 1);
    _expectChange('+0.00', '+0.00%');
  });

  testWidgets('补齐历史后原首根改用前收计算', (tester) async {
    final current = _bar(1, open: 108, close: 110);
    await _pumpChart(tester, [current]);
    await _selectBar(tester, 0);
    _expectChange('+2.00', '+1.85%');

    // 收起浮窗后在同一组件补历史，再选择相同时间的柱验证基准已更新。
    await _selectBar(tester, 0, extraX: 0.1);
    expect(find.text('+2.00'), findsNothing);
    await _pumpChart(tester, [_bar(0, open: 99, close: 100), current]);
    await _selectBar(tester, 1);
    _expectChange('+10.00', '+10.00%');
  });

  testWidgets('屏幕最左侧的柱仍使用屏幕外的上一根收盘价', (tester) async {
    final bars = [
      for (var index = 0; index < 200; index++)
        _bar(index, open: 108, close: 100),
    ];
    await _pumpChart(tester, bars);
    final painter =
        tester.widget<CustomPaint>(_chartPaint()).painter! as ChartPainter;
    var index = painter.mStartIndex;
    while (painter.translateXtoX(painter.getTranslateX(index)) <= 0) {
      index++;
    }
    expect(index, greaterThan(0));
    expect(
        painter.translateXtoX(painter.getTranslateX(index - 1)), lessThan(0));
    bars[index].close = 110;
    bars[index].high = 111;
    await _pumpChart(tester, bars);
    await _selectBar(tester, index);
    _expectChange('+10.00', '+10.00%');
  });

  testWidgets('切换整组 K 线后使用新数据的前收', (tester) async {
    await _pumpChart(tester, [
      _bar(0, open: 99, close: 100),
      _bar(1, open: 108, close: 110),
    ]);
    await _selectBar(tester, 1);
    _expectChange('+10.00', '+10.00%');
    await _pumpChart(tester, [
      _bar(0, open: 199, close: 200),
      _bar(1, open: 208, close: 210),
    ]);
    _expectChange('+10.00', '+5.00%');
  });

  testWidgets('最新柱实时更新后重新计算涨跌', (tester) async {
    final bars = [
      _bar(0, open: 99, close: 100),
      _bar(1, open: 108, close: 110),
    ];
    await _pumpChart(tester, bars);
    await _selectBar(tester, 1);
    _expectChange('+10.00', '+10.00%');

    bars[1].close = 112;
    bars[1].high = 113;
    await _pumpChart(tester, bars);
    _expectChange('+12.00', '+12.00%');
  });

  for (final hasPrevious in [false, true]) {
    testWidgets('基准为零时涨跌幅显示未知 hasPrevious=$hasPrevious', (tester) async {
      final bars = [
        if (hasPrevious) _bar(0, open: 1, close: 0),
        _bar(1, open: hasPrevious ? 100 : 0, close: 110),
      ];
      await _pumpChart(tester, bars);
      await _selectBar(tester, bars.length - 1);
      _expectChange('+110.00', '--');
    });
  }

  for (final invalid in [
    double.nan,
    double.infinity,
    double.negativeInfinity
  ]) {
    test('非法前收 $invalid 显示未知且不回退到开盘价', () {
      final info = InfoWindowEntity(_bar(1, open: 108, close: 110), null,
          previousClose: invalid);
      expect(info.priceChange, isNull);
      expect(info.priceChangePercent, isNull);
    });
    test('非法收盘 $invalid 显示未知', () {
      final info = InfoWindowEntity(_bar(1, open: 108, close: invalid), null,
          previousClose: 100);
      expect(info.priceChange, isNull);
      expect(info.priceChangePercent, isNull);
    });
  }

  // 回归：double 直接相减会得到 15.599999999998545，被截取格式化成 15.59。
  testWidgets('浮窗涨跌额按十进制精确计算：64820.10 - 64804.50 显示 +15.60',
      (tester) async {
    await _pumpChart(tester, [
      _bar(0, open: 64800.0, close: 64804.50),
      _bar(1, open: 64804.50, close: 64820.10),
    ]);
    await _selectBar(tester, 1);
    _expectChange('+15.60', '+0.02%');
    expect(find.text('+15.59'), findsNothing);
  });

  // 这些价格对在 double 相减后会略小于或略大于真实差值，截取两位会少 0.01。
  // 期望值是按十进制手算的结果，断言的是用户看到的截取两位文案。
  for (final sample in const <List<Object>>[
    [64820.10, 64804.50, '15.60'],
    [64820.10, 64804.51, '15.59'],
    [64820.10, 64804.49, '15.61'],
    [0.3, 0.1, '0.20'],
    [1.1, 1.0, '0.10'],
    [100.3, 100.1, '0.20'],
    [0.1, 0.3, '-0.20'],
    [64804.50, 64820.10, '-15.60'],
    [100.0, 100.0, '0.00'],
  ]) {
    test('涨跌额 ${sample[0]} - ${sample[1]} 展示为 ${sample[2]}', () {
      final info = InfoWindowEntity(
          _bar(1, open: 1, close: sample[0] as double), null,
          previousClose: sample[1] as double);
      expect(
        info.priceChange!.toDecimalString(
            minDigits: 2, scale: 2, isNeedGroupSeparator: false),
        sample[2],
      );
    });
  }

  test('涨跌幅沿用精确涨跌额：15.6 / 64804.5', () {
    final info = InfoWindowEntity(_bar(1, open: 1, close: 64820.10), null,
        previousClose: 64804.50);
    // 15.6 / 64804.5 * 100 = 0.0240722...
    expect(info.priceChangePercent!.toStringAsFixed(6), '0.024072');
  });

  test('极小价格以科学计数法表示时仍能精确计算', () {
    final info = InfoWindowEntity(_bar(1, open: 1, close: 3e-7), null,
        previousClose: 1e-7);
    expect(
      info.priceChange!.toDecimalString(
          minDigits: 8, scale: 8, isNeedGroupSeparator: false),
      '0.00000020',
    );
  });

  test('没有选中 K 线时涨跌均为未知', () {
    final info = InfoWindowEntity(null, null);
    expect(info.priceChange, isNull);
    expect(info.priceChangePercent, isNull);
  });
}

KLineEntity _bar(int index, {required double open, required double close}) =>
    KLineEntity.fromCustom(
      open: open,
      close: close,
      high: math.max(open, close) + 1,
      low: math.max(0, math.min(open, close) - 1),
      vol: 1,
      amount: 1,
      time: 1700000000000 + index * 900000,
    );

Future<void> _pumpChart(WidgetTester tester, List<KLineEntity> bars) async {
  // 直接使用各市场共用的组件，不连接行情或启动业务 Controller。
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: KChartWidget(
            bars,
            xFrontPadding: 0,
            chartStyle: ChartStyle()
              ..mainChartStyle.defaultTextStyle =
                  const TextStyle(fontFamily: 'Switzer'),
            chartColors: ChartColors(),
            mainCharts: const [],
            secondaryCharts: const [],
            supportZoomToLine: false,
            singleSecondaryChartHeight: 64,
            priceNumFormat: (number) =>
                number.toDecimalString(minDigits: 2, scale: 2) ?? '-',
            fixedNumFormat: (number, precision) =>
                number.toAbbreviationString(
                    minDigits: precision, scale: precision) ??
                '-',
            percentNumFormat: (number) =>
                number.toDecimalString(
                    minDigits: 2, scale: 2, mode: MSXRoundingMode.round) ??
                '-',
            translation: const ChartTranslations(),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump();
}

Finder _chartPaint() => find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is ChartPainter,
    );

Future<void> _selectBar(WidgetTester tester, int index,
    {double extraX = 0}) async {
  final chart = _chartPaint();
  final painter = tester.widget<CustomPaint>(chart).painter! as ChartPainter;
  // 稍偏离柱中心，兼容首末柱中心恰好落在图表边界的现有命中规则。
  final offset = index == painter.datas!.length - 1 && index > 0 ? -0.1 : 0.1;
  final x =
      painter.translateXtoX(painter.getTranslateX(index)) + offset + extraX;
  await tester.tapAt(tester.getTopLeft(chart) + Offset(x, 100));
  await tester.pump();
  await tester.pump();
}

void _expectChange(String amount, String percent) {
  expect(find.text(amount), findsOneWidget);
  expect(find.text(percent), findsOneWidget);
}
