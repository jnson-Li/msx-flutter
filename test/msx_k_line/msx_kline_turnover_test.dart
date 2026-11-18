import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_repository.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_utils/msx_realtime_kline_merger.dart';

/// K 线浮窗：成交量与成交额分行展示。
/// 合约：成交量取 `a`，成交额取 `v`。
/// 币币现货与 RWA 现货：成交量取 `q`，成交额取 `v`。股票、链上保持原映射。
void main() {
  setUpAll(() async {
    // 使用项目字体，避免测试默认字体使固定宽度浮窗出现无关溢出。
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
  });

  // HTTP `/q/kline` 与 WS kline 推送共用同一个解析入口，字段键一致。
  Map<String, dynamic> raw({String a = '12.34', String v = '987.65'}) => {
        's': 'btc_usdt',
        't': 1700000000000,
        'o': '100',
        'h': '110',
        'l': '90',
        'c': '105',
        'a': a,
        'v': v,
      };

  group('合约 K 线字段映射', () {
    test('a 是成交量，v 是成交额', () {
      final entity = MSXFuturesKline.fromJson(raw()).toKLineEntity();
      expect(entity.amount, 12.34);
      expect(entity.turnover, 987.65);
    });

    test('字段缺失或非法时安全回退，不抛异常', () {
      final entity = MSXFuturesKline.fromJson({
        ...raw(),
        'v': 'abc',
      }).toKLineEntity();
      expect(entity.amount, 12.34);
      expect(entity.turnover, isNull);
      final missing = MSXFuturesKline.fromJson({
        's': 'btc_usdt',
        't': 1,
        'o': '1',
        'h': '1',
        'l': '1',
        'c': '1',
      }).toKLineEntity();
      expect(missing.amount, 0);
      expect(missing.turnover, isNull);
    });

    test('服务端 K 线合并时保留成交额', () {
      final server = MSXFuturesKline.fromJson(raw()).toKLineEntity();
      final merged = MSXRealtimeKlineMerger.mergeServerBars(
        serverBars: [server],
        displayedBars: null,
      );
      expect(merged.single.amount, 12.34);
      expect(merged.single.turnover, 987.65);
    });

    test('WS 更新已有 K 线时成交量和成交额一起更新', () async {
      final bars = [MSXFuturesKline.fromJson(raw()).toKLineEntity()];
      final update =
          MSXFuturesKline.fromJson(raw(a: '20.5', v: '1500.5')).toKLineEntity();
      final result = await DataUtil.mergeWsData(
          bars, update, MainChartStyle(), SecondaryChartStyle());
      expect(result!.single.amount, 20.5);
      expect(result.single.turnover, 1500.5);
    });
  });

  // 币币现货与 RWA 现货共用 MSXSpotKlineRepository，HTTP 与 WS 字段键一致。
  Map<String, dynamic> spotRaw({String q = '12.34', String v = '987.65'}) => {
        's': 'btc_usdt',
        't': 1700000000000,
        'i': '1m',
        'o': '100',
        'h': '110',
        'l': '90',
        'c': '105',
        'q': q,
        'v': v,
      };

  group('现货 K 线字段映射', () {
    test('HTTP：q 是成交量，v 是成交额', () {
      final entity =
          MSXSpotKline.fromJson(spotRaw(), symbol: 'btc_usdt', interval: '1m')
              .toSpotKLineEntity();
      expect(entity.amount, 12.34);
      expect(entity.vol, 12.34);
      expect(entity.turnover, 987.65);
    });

    test('WS：q 是成交量，v 是成交额', () {
      final entity = MSXSpotKline.fromWsJson(spotRaw()).toSpotKLineEntity();
      expect(entity.amount, 12.34);
      expect(entity.turnover, 987.65);
    });

    test('成交额缺失或非法时为空，成交量不受影响', () {
      final missing = MSXSpotKline.fromWsJson({
        ...spotRaw(),
        'v': null,
      }).toSpotKLineEntity();
      expect(missing.amount, 12.34);
      expect(missing.turnover, isNull);
      final invalid =
          MSXSpotKline.fromWsJson(spotRaw(v: 'abc')).toSpotKLineEntity();
      expect(invalid.turnover, isNull);
    });

    test('股票和链上沿用原映射，不产生成交额', () {
      final raw = MSXSpotKline.fromWsJson(spotRaw());
      expect(raw.toKLineEntity().turnover, isNull);
      expect(raw.toKLineEntity().amount, 12.34);
      expect(raw.toOnChainKLineEntity().turnover, isNull);
      expect(raw.toOnChainKLineEntity().amount, 12.34);
    });

    test('现货 WS 更新已有 K 线时成交量和成交额一起更新', () async {
      final bars = [MSXSpotKline.fromWsJson(spotRaw()).toSpotKLineEntity()];
      final update = MSXSpotKline.fromWsJson(spotRaw(q: '20.5', v: '1500.5'))
          .toSpotKLineEntity();
      final result = await DataUtil.mergeWsData(
          bars, update, MainChartStyle(), SecondaryChartStyle());
      expect(result!.single.amount, 20.5);
      expect(result.single.turnover, 1500.5);
    });
  });

  group('浮窗展示', () {
    testWidgets('成交量下方多一行成交额，行名与数值一一对应', (tester) async {
      await _pump(tester, [_bar(amount: 12.34, turnover: 987.65)]);
      await _select(tester, 0);

      expect(_dialog('Amount'), findsOneWidget);
      expect(_dialog('12.34'), findsOneWidget);
      expect(_dialog('Turnover'), findsOneWidget);
      expect(_dialog('987.65'), findsOneWidget);
      // 成交额在成交量下面，同一行的名称与数值垂直居中对齐。
      expect(tester.getTopLeft(_dialog('Turnover')).dy,
          greaterThan(tester.getTopLeft(_dialog('Amount')).dy));
      expect(tester.getCenter(_dialog('Turnover')).dy,
          closeTo(tester.getCenter(_dialog('987.65')).dy, 1));
      expect(tester.getCenter(_dialog('Amount')).dy,
          closeTo(tester.getCenter(_dialog('12.34')).dy, 1));
    });

    testWidgets('没有成交额的市场不显示成交额行，原有成交量行不变', (tester) async {
      await _pump(tester, [_bar(amount: 12.34)]);
      await _select(tester, 0);

      expect(_dialog('Amount'), findsOneWidget);
      expect(_dialog('12.34'), findsOneWidget);
      expect(_dialog('Turnover'), findsNothing);
    });

    testWidgets('成交量为空但成交额有值时，成交额不会套用成交量的名称', (tester) async {
      await _pump(tester, [_bar(turnover: 987.65)]);
      await _select(tester, 0);

      expect(_dialog('Amount'), findsNothing);
      expect(_dialog('Turnover'), findsOneWidget);
      expect(_dialog('987.65'), findsOneWidget);
    });
  });
}

KLineEntity _bar({double? amount, double? turnover}) => KLineEntity.fromCustom(
      open: 100,
      close: 105,
      high: 110,
      low: 90,
      vol: 1,
      amount: amount,
      turnover: turnover,
      time: 1700000000000,
    );

Future<void> _pump(WidgetTester tester, List<KLineEntity> bars) async {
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

Future<void> _select(WidgetTester tester, int index) async {
  final chart = _chartPaint();
  final painter = tester.widget<CustomPaint>(chart).painter! as ChartPainter;
  // 单根 K 线时中心恰在边界，稍作偏移以命中。
  final x = painter.translateXtoX(painter.getTranslateX(index)) + 0.1;
  await tester.tapAt(tester.getTopLeft(chart) + Offset(x, 100));
  await tester.pump();
  await tester.pump();
}

Finder _dialog(String text) =>
    find.descendant(of: find.byType(ListView), matching: find.text(text));
