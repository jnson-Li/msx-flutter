import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

/// 长按选中 K 线后，行情刷新或新增 K 线时选中状态必须绑定 K 线时间，
/// 而不是停留在屏幕像素位置上。
void main() {
  setUpAll(() async {
    // 使用项目字体，避免测试默认字体使固定宽度浮窗出现无关溢出。
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
  });

  testWidgets('长按选中后新增一根 K 线，十字光标与浮窗仍是原 K 线', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final selectedIndex = _visibleIndex(tester);
    final gesture = await _longPressBar(tester, selectedIndex);
    expect(_dialogHasBar(selectedIndex), isTrue);

    // 手指保持不动，下一分钟产生新 K 线。
    await _pumpChart(tester, [...bars, _bar(bars.length)]);

    expect(_dialogHasBar(selectedIndex), isTrue);
    expect(_dialogHasBar(selectedIndex + 1), isFalse);
    final painter = _painter(tester);
    // 十字光标随原 K 线一起左移，仍落在原 K 线中心。
    expect(painter.calculateSelectedX(painter.selectX), selectedIndex);
    await gesture.up();
  });

  testWidgets('松手后保持选中，连续新增多根 K 线仍绑定原 K 线', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final selectedIndex = _visibleIndex(tester);
    final gesture = await _longPressBar(tester, selectedIndex);
    await gesture.up();
    await tester.pump();

    final grown = [...bars];
    for (var i = 0; i < 3; i++) {
      grown.add(_bar(grown.length));
      await _pumpChart(tester, grown);
      expect(_dialogHasBar(selectedIndex), isTrue,
          reason: '新增第 ${i + 1} 根后浮窗应仍为原 K 线');
    }
  });

  testWidgets('选中的 K 线数据原地更新时浮窗跟随更新', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final selectedIndex = _visibleIndex(tester);
    final gesture = await _longPressBar(tester, selectedIndex);
    await gesture.up();
    await tester.pump();
    expect(_dialogText('999.00'), findsNothing);

    // 实时行情只更新同一根 K 线的收盘价，选中不变，浮窗显示新数据。
    bars[selectedIndex].close = 999;
    bars[selectedIndex].high = 1000;
    await _pumpChart(tester, bars);
    expect(_dialogHasBar(selectedIndex), isTrue);
    expect(_dialogText('999.00'), findsOneWidget);
  });

  testWidgets('选中当前最新一根后新增 K 线，浮窗仍是原最新 K 线', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final last = bars.length - 1;
    // 默认滚动位置下最新一根在可视区之外，先拖到最新位置再选中。
    await tester.drag(_chartPaint(), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(_painter(tester).mStopIndex, last);
    // 与线上场景一致：选中的是正在更新的最新一根，下一分钟生成新 K 线。
    final gesture = await _longPressBar(tester, last, dx: -0.1);
    await gesture.up();
    await tester.pump();
    expect(_dialogHasBar(last), isTrue);

    await _pumpChart(tester, [...bars, _bar(bars.length)]);

    expect(_dialogHasBar(last), isTrue);
    expect(_dialogHasBar(last + 1), isFalse);
  });

  testWidgets('选中 K 线被新增数据推出可视区后隐藏浮窗，不跳到其他 K 线', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final painter = _painter(tester);
    final selectedIndex = painter.mStartIndex + 2;
    final gesture = await _longPressBar(tester, selectedIndex);
    await gesture.up();
    await tester.pump();
    expect(_dialogHasBar(selectedIndex), isTrue);

    final grown = [...bars];
    for (var i = 0; i < 20; i++) {
      grown.add(_bar(grown.length));
    }
    await _pumpChart(tester, grown);

    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('拖动图表后取消选中，之后重新长按可选中其他 K 线', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    final selectedIndex = _visibleIndex(tester);
    final gesture = await _longPressBar(tester, selectedIndex);
    await gesture.up();
    await tester.pump();

    await tester.drag(_chartPaint(), const Offset(-30, 0));
    await tester.pump();
    expect(find.byType(ListView), findsNothing);

    final other = _visibleIndex(tester) - 3;
    final next = await _longPressBar(tester, other);
    expect(_dialogHasBar(other), isTrue);
    await next.up();
  });

  // 拖动会清空选中的 K 线时间；之后在完全相同的像素位置重新长按，
  // 长按开始必须重新绑定手指下的 K 线，否则新增 K 线时选中会退回按像素漂移。
  for (final useRaw in [true, false]) {
    testWidgets('同一位置重复长按：重新绑定当前手指下的 K 线（${useRaw ? '原始手势' : '监听手势'}）',
        (tester) async {
      final bars = _bars(200);
      await _pumpChart(tester, bars, useRawGesture: useRaw, alignTopLeft: true);
      final painter = _painter(tester);
      final origin = tester.getTopLeft(_chartPaint());
      final point = origin +
          Offset(
              painter.translateXtoX(
                      painter.getTranslateX(_visibleIndex(tester))) +
                  0.1,
              100);

      final first = await tester.startGesture(point);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await tester.pump();
      await first.up();
      await tester.pump();

      // 拖动图表：选中的 K 线时间被清空，图表内容平移。
      await tester.drag(_chartPaint(), const Offset(-30, 0));
      await tester.pump();
      expect(find.byType(ListView), findsNothing);

      // 在与上次完全相同的像素位置重新长按。
      final expected =
          _painter(tester).calculateSelectedX(point.dx - origin.dx);
      final second = await tester.startGesture(point);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await tester.pump();
      await tester.pump();
      expect(_dialogHasBar(expected), isTrue);

      // 手指不动，新增一根 K 线：浮窗仍是长按时手指下的那一根。
      await _pumpChart(tester, [...bars, _bar(bars.length)],
          useRawGesture: useRaw, alignTopLeft: true);
      expect(_dialogHasBar(expected), isTrue);
      await second.up();
    });
  }

  testWidgets('浮窗按开盘价行识别 K 线，相邻 K 线的高低价不会误判', (tester) async {
    final bars = _bars(200);
    await _pumpChart(tester, bars);
    // 第 100 根的最高价等于第 102 根的开盘价，最低价等于第 98 根的开盘价。
    for (var i = 0; i < 30; i++) {
      final painter = _painter(tester);
      if (painter.mStartIndex <= 100 && 100 <= painter.mStopIndex) break;
      final towardOlder = 100 < painter.mStartIndex;
      await tester.drag(_chartPaint(), Offset(towardOlder ? 120 : -120, 0));
      await tester.pump();
    }
    expect(_painter(tester).mStartIndex, lessThanOrEqualTo(100));
    expect(_painter(tester).mStopIndex, greaterThanOrEqualTo(100));

    final gesture = await _longPressBar(tester, 100);
    expect(_dialogHasBar(100), isTrue);
    expect(_dialogHasBar(98), isFalse);
    expect(_dialogHasBar(102), isFalse);
    await gesture.up();
  });
}

// 每根 K 线开盘价为 100 + 序号。最高价比开盘价高 2，最低价低 2，
// 因此只认开盘价行，避免把相邻 K 线的高低价当成这一根。
KLineEntity _bar(int index) => KLineEntity.fromCustom(
      open: 100.0 + index,
      close: 100.5 + index,
      high: 102.0 + index,
      low: 98.0 + index,
      vol: 1,
      amount: 1,
      time: 1700000000000 + index * 60000,
    );

List<KLineEntity> _bars(int count) => [for (var i = 0; i < count; i++) _bar(i)];

Future<void> _pumpChart(
  WidgetTester tester,
  List<KLineEntity> bars, {
  bool useRawGesture = true,
  // 贴左上角摆放，使局部坐标与全局坐标一致，便于覆盖手势回调里的坐标比较。
  bool alignTopLeft = false,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: alignTopLeft ? Alignment.topLeft : Alignment.center,
        child: SizedBox(
          width: 400,
          height: 300,
          child: KChartWidget(
            bars,
            useRawGesture: useRawGesture,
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

ChartPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_chartPaint()).painter! as ChartPainter;

/// 取当前屏幕中间偏右、完整可见的一根 K 线下标。
int _visibleIndex(WidgetTester tester) {
  final painter = _painter(tester);
  return painter.mStopIndex - 10;
}

/// 在指定 K 线中心附近长按并保持手指不抬起，返回手势供调用方释放。
Future<TestGesture> _longPressBar(WidgetTester tester, int index,
    {double dx = 0.1}) async {
  final painter = _painter(tester);
  final x = painter.translateXtoX(painter.getTranslateX(index)) + dx;
  final gesture = await tester
      .startGesture(tester.getTopLeft(_chartPaint()) + Offset(x, 100));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
  await tester.pump();
  await tester.pump();
  return gesture;
}

Finder _dialogText(String text) =>
    find.descendant(of: find.byType(ListView), matching: find.text(text));

/// 浮窗行顺序是日期、开盘、最高、最低、收盘。只匹配开盘价那一行。
bool _dialogHasBar(int index) {
  final open = (100.0 + index).toStringAsFixed(2);
  final rows = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Row),
  );
  if (rows.evaluate().length < 2) return false;
  return find
      .descendant(of: rows.at(1), matching: find.text(open))
      .evaluate()
      .isNotEmpty;
}
