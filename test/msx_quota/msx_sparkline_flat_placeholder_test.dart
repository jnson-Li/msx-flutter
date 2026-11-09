import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

void main() {
  testWidgets('不足两个点时默认不画线', (tester) async {
    final pixels = await _paint(
      tester,
      const MSXSparklineChartView(
        data: [],
        color: Color(0xFF6E7583),
        size: Size(136, 44),
        strokeWidth: 1,
        showEndDot: true,
      ),
    );

    expect(pixels.where((pixel) => pixel.opaque).toList(), isEmpty);
  });

  testWidgets('名人持仓曲线没数据时画一条平线和右端圆点', (tester) async {
    const size = Size(136, 44);
    final color = MSXColors.dark().textThird;
    final pixels = await _paint(
      tester,
      MSXSparklineChartView(
        data: const [],
        color: color,
        size: size,
        strokeWidth: 1,
        fillOpacity: 0.12,
        showEndDot: true,
        flatWhenShort: true,
      ),
    );

    _expectFlatLine(pixels, size: size, color: color);
  });

  testWidgets('只有一个点时也画同一条平线', (tester) async {
    const size = Size(136, 44);
    final color = MSXColors.dark().textThird;
    final pixels = await _paint(
      tester,
      MSXSparklineChartView(
        data: const [0],
        color: color,
        size: size,
        strokeWidth: 1,
        showEndDot: true,
        flatWhenShort: true,
      ),
    );

    _expectFlatLine(pixels, size: size, color: color);
  });

  testWidgets('有数据的曲线右端也有完整圆点', (tester) async {
    const size = Size(136, 44);
    const color = Color(0xFF00B42A);
    final pixels = await _paint(
      tester,
      const MSXSparklineChartView(
        data: [1, 1],
        color: color,
        size: size,
        strokeWidth: 1,
        fillOpacity: 0.12,
        showEndDot: true,
      ),
    );

    final opaque = pixels.where((pixel) => pixel.opaque).toList();
    // 右端圆点直径约 3，整颗留在画布里，不能只剩贴边的半个点。
    final end = opaque.where((pixel) => pixel.x >= size.width - 5).toList();
    expect(end.length, greaterThanOrEqualTo(6));
    final endTop = end.map((pixel) => pixel.y).reduce((a, b) => a < b ? a : b);
    final endBottom =
        end.map((pixel) => pixel.y).reduce((a, b) => a > b ? a : b);
    expect(endBottom - endTop, greaterThanOrEqualTo(1));
    expect(
      end.map((pixel) => pixel.x).reduce((a, b) => a > b ? a : b),
      greaterThanOrEqualTo(size.width - 2),
    );
    expect(
      end.any((pixel) =>
          pixel.red == _byte(color.r) &&
          pixel.green == _byte(color.g) &&
          pixel.blue == _byte(color.b)),
      isTrue,
    );
  });
}

/// 空数据平线：垂直居中、横贯图表、没有线下填充，右端圆点比线更厚。
void _expectFlatLine(
  List<_Pixel> pixels, {
  required Size size,
  required Color color,
}) {
  final opaque = pixels.where((pixel) => pixel.opaque).toList();
  expect(opaque, isNotEmpty);

  final midX = size.width ~/ 2;
  final mid = opaque.where((pixel) => pixel.x == midX).toList();
  expect(mid, isNotEmpty);
  expect(mid.length, lessThanOrEqualTo(2));
  expect(
    mid.every((pixel) => (pixel.y - size.height / 2).abs() <= 1),
    isTrue,
  );
  for (final pixel in mid) {
    expect(pixel.red, _byte(color.r));
    expect(pixel.green, _byte(color.g));
    expect(pixel.blue, _byte(color.b));
  }

  final left = opaque.where((pixel) => pixel.x <= 2).toList();
  expect(left, isNotEmpty);
  expect(
    left.every((pixel) => (pixel.y - size.height / 2).abs() <= 1),
    isTrue,
  );

  final below = opaque.where(
    (pixel) => pixel.x == midX && pixel.y > size.height / 2 + 2,
  );
  expect(below, isEmpty);

  final end = opaque.where((pixel) => pixel.x >= size.width - 4).toList();
  final endTop = end.map((pixel) => pixel.y).reduce((a, b) => a < b ? a : b);
  final endBottom = end.map((pixel) => pixel.y).reduce((a, b) => a > b ? a : b);
  expect(endBottom - endTop, greaterThanOrEqualTo(2));
  expect(end.map((pixel) => pixel.x).reduce((a, b) => a > b ? a : b),
      greaterThanOrEqualTo(size.width - 2));
}

Future<List<_Pixel>> _paint(WidgetTester tester, Widget chart) async {
  final key = GlobalKey();
  await tester.binding.setSurfaceSize(const Size(136, 44));
  tester.view.devicePixelRatio = 1;
  addTearDown(() async {
    tester.view.reset();
    await tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: SizedBox(
        width: 136,
        height: 44,
        child: chart,
      ),
    ),
  );
  await tester.pump();

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 1)))!;
  final bytes = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final pixels = <_Pixel>[];
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final offset = (y * image.width + x) * 4;
      pixels.add(_Pixel(
        x: x,
        y: y,
        red: bytes.getUint8(offset),
        green: bytes.getUint8(offset + 1),
        blue: bytes.getUint8(offset + 2),
        alpha: bytes.getUint8(offset + 3),
      ));
    }
  }
  image.dispose();
  return pixels;
}

class _Pixel {
  const _Pixel({
    required this.x,
    required this.y,
    required this.red,
    required this.green,
    required this.blue,
    required this.alpha,
  });

  final int x;
  final int y;
  final int red;
  final int green;
  final int blue;
  final int alpha;

  bool get opaque => alpha > 200;
}

int _byte(double channel) => (channel * 255).round().clamp(0, 255);
