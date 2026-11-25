import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final axis in VerticalTextAlignment.values) {
    test('主图 MA 文案与 ${axis.name} 侧价格轴保留间隔', () {
      const width = 352.0;
      final canvas = _TextCanvas();
      final renderer = MainRenderer(
        const Rect.fromLTWH(0, 30, width, 260),
        356.84,
        350.53,
        30,
        CandleType.Default,
        false,
        ChartStyle(),
        ChartColors(),
        1,
        axis,
        (value) => value.toStringAsFixed(12),
        [MainState.MA],
        null,
        null,
        20,
        const Rect.fromLTWH(0, 20, width, 270),
      );
      final candle = KLineEntity.fromCustom(
        open: 353,
        high: 357,
        low: 350,
        close: 354,
        vol: 1,
        amount: 1,
        time: 1700000000000,
      )..maValueList = [353.4342857142851, 353.832, 352.2105050505052];

      // 按实际绘制顺序先绘制刻度，再绘制同一高度附近的指标。
      renderer.drawVerticalText(canvas, const TextStyle(fontSize: 10), 4);
      renderer.drawText(canvas, candle, 5);
      expect(canvas.paragraphs, hasLength(6));
      final priceLabels = canvas.paragraphs.take(5);
      final legend = canvas.paragraphs.last;
      expect(legend.width, greaterThan(0));
      for (final label in priceLabels) {
        if (axis == VerticalTextAlignment.right) {
          expect(legend.right, lessThan(label.left));
        } else {
          expect(legend.left, greaterThan(label.right));
        }
      }
    });
  }
}

class _TextCanvas implements Canvas {
  final paragraphs = <Rect>[];
  Rect? _clip;

  @override
  void save() {}

  @override
  void restore() => _clip = null;

  @override
  void clipRect(Rect rect,
      {ui.ClipOp clipOp = ui.ClipOp.intersect, bool doAntiAlias = true}) {
    _clip = rect;
  }

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) {
    final rect = offset & Size(paragraph.longestLine, paragraph.height);
    paragraphs.add(_clip?.intersect(rect) ?? rect);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
