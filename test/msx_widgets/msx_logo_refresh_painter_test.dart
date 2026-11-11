import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_logo_loading_frames.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

/// 像素级校验 [MSXLogoRefreshPainter] 的绘制结果：
/// 把画面渲染到离屏图像，在路径上取点，检查该点是描边色还是轨道色。
const Color _track = Color(0xFF0000FF);
const Color _stroke = Color(0xFFFF0000);

/// 渲染后的像素缓冲，提供按坐标读取颜色的能力。
class _Pixels {
  _Pixels(this.width, this.bytes);

  final int width;
  final ByteData bytes;

  Color at(double x, double y) {
    final index = (y.floor() * width + x.floor()) * 4;
    return Color.fromARGB(
      bytes.getUint8(index + 3),
      bytes.getUint8(index),
      bytes.getUint8(index + 1),
      bytes.getUint8(index + 2),
    );
  }

  /// 统计指定颜色的像素数量。
  int count(Color color) {
    final target = color.toARGB32();
    var total = 0;
    for (var i = 0; i < bytes.lengthInBytes; i += 4) {
      final packed = (bytes.getUint8(i + 3) << 24) |
          (bytes.getUint8(i) << 16) |
          (bytes.getUint8(i + 1) << 8) |
          bytes.getUint8(i + 2);
      if (packed == target) total++;
    }
    return total;
  }
}

Future<_Pixels> _render(
  WidgetTester tester, {
  required double progress,
  required bool loading,
  double loop = 0,
  double size = 72,
}) async {
  final painter = MSXLogoRefreshPainter(
    progress: ValueNotifier<double>(progress),
    loading: ValueNotifier<bool>(loading),
    loop: AlwaysStoppedAnimation<double>(loop),
    frames: MSXLogoLoadingFrames.loading,
    trackColor: _track,
    strokeColor: _stroke,
  );
  final pixels = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), Size(size, size));
    final image =
        await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _Pixels(size.toInt(), data!);
  });
  return pixels!;
}

/// 路径上 [fraction]（0~1，按长度）位置对应的设计稿坐标。
Offset _pointAt(double fraction) {
  final metric = MSXLogoRefreshPainter.logoPath.computeMetrics().first;
  return metric.getTangentForOffset(metric.length * fraction)!.position;
}

/// 该位置附近是否被路径的另一段压住（自交处颜色不唯一，不参与校验）。
bool _overlapsOtherPart(double fraction) {
  final here = _pointAt(fraction);
  for (var g = 0.0; g <= 1.0; g += 0.0025) {
    if ((g - fraction).abs() > 0.04 && (_pointAt(g) - here).distance < 6.5) {
      return true;
    }
  }
  return false;
}

/// 按期望的描边区间 [segments]（起止比例）沿路径取点，逐点断言颜色。
/// 离区间边界 0.03 内（圆头延伸）和自交处跳过；返回实际校验的点数。
int _expectSegments(
  _Pixels pixels,
  List<List<double>> segments, {
  double scale = 1,
}) {
  const margin = 0.03;
  var checked = 0;
  for (var f = 0.02; f < 0.99; f += 0.02) {
    if (_overlapsOtherPart(f)) continue;
    final inside = segments.any((s) => f > s[0] + margin && f < s[1] - margin);
    final outside =
        segments.every((s) => f < s[0] - margin || f > s[1] + margin);
    if (!inside && !outside) continue;
    final point = _pointAt(f) * scale;
    expect(
      pixels.at(point.dx, point.dy),
      inside ? _stroke : _track,
      reason: 'f=${f.toStringAsFixed(2)} 期望${inside ? "描边" : "轨道"}',
    );
    checked++;
  }
  return checked;
}

/// 在帧表中按浮点帧位置线性插值，作为期望值（独立于被测的插值实现）。
double _lerpTable(List<double> table, double position) {
  final i = position.floor().clamp(0, table.length - 1);
  final j = (i + 1).clamp(0, table.length - 1);
  return table[i] + (table[j] - table[i]) * (position - i);
}

List<List<double>> _loadingSegments(double loop) {
  const frames = MSXLogoLoadingFrames.loading;
  final position = loop * (frames.count - 1);
  return [
    for (var s = 0; s < frames.starts.length; s++)
      [
        _lerpTable(frames.starts[s], position),
        _lerpTable(frames.ends[s], position)
      ],
  ];
}

void main() {
  group('下拉阶段（progress 驱动）', () {
    testWidgets('进度为 0：只有完整轨道，没有任何描边像素（不出现圆头小点）', (tester) async {
      final pixels = await _render(tester, progress: 0, loading: false);
      expect(pixels.count(_stroke), 0);
      expect(pixels.count(_track), greaterThan(500));
      final start = _pointAt(0.02);
      expect(pixels.at(start.dx, start.dy), _track);
    });

    testWidgets('进度为 1：整条路径都是描边色', (tester) async {
      final pixels = await _render(tester, progress: 1, loading: false);
      final checked = _expectSegments(pixels, [
        [0, 1],
      ]);
      expect(checked, greaterThan(15));
    });

    for (final progress in [0.25, 0.5, 0.8]) {
      testWidgets('进度为 $progress：从起点画到对应长度，其余仍是轨道', (tester) async {
        final pixels =
            await _render(tester, progress: progress, loading: false);
        final checked = _expectSegments(pixels, [
          [0, progress],
        ]);
        expect(checked, greaterThan(10));
      });
    }

    testWidgets('进度越大，描边像素越多', (tester) async {
      final small = await _render(tester, progress: 0.2, loading: false);
      final large = await _render(tester, progress: 0.7, loading: false);
      expect(large.count(_stroke), greaterThan(small.count(_stroke)));
    });
  });

  group('Loading 阶段（关键帧驱动）', () {
    // 暗色 Loading.svg 三段接力：覆盖第一段、第二段、第三段各自可见的时间点
    for (final loop in [0.0, 0.2, 0.45, 0.6, 0.7, 0.9, 1.0]) {
      testWidgets('loop=$loop：描边区间与关键帧数据一致', (tester) async {
        final pixels =
            await _render(tester, progress: 0, loading: true, loop: loop);
        final checked = _expectSegments(pixels, _loadingSegments(loop));
        expect(checked, greaterThan(10));
      });
    }

    testWidgets('帧间线性插值：两帧中间的位置按插值后的区间绘制', (tester) async {
      // 选取相邻两帧间变化最大的位置，取其中点，使插值与不插值的画面有明显差异
      const frames = MSXLogoLoadingFrames.loading;
      var bestIndex = 0;
      var bestDelta = 0.0;
      for (var i = 0; i < frames.count - 1; i++) {
        for (final table in [...frames.starts, ...frames.ends]) {
          final delta = (table[i + 1] - table[i]).abs();
          if (delta > bestDelta) {
            bestDelta = delta;
            bestIndex = i;
          }
        }
      }
      expect(bestDelta, greaterThan(0.02));
      final loop = (bestIndex + 0.5) / (frames.count - 1);
      final pixels =
          await _render(tester, progress: 0, loading: true, loop: loop);
      final segments = _loadingSegments(loop);
      expect(segments.any((s) => s[1] - s[0] > 0.1), isTrue);
      expect(_expectSegments(pixels, segments), greaterThan(10));
    });

    testWidgets('循环首尾无跳变：loop=0 与 loop=1 渲染结果逐字节一致', (tester) async {
      final first = await _render(tester, progress: 0, loading: true, loop: 0);
      final last = await _render(tester, progress: 0, loading: true, loop: 1);
      expect(
        first.bytes.buffer.asUint8List(),
        orderedEquals(last.bytes.buffer.asUint8List()),
      );
    });

    testWidgets('Loading 阶段忽略下拉进度', (tester) async {
      final a = await _render(tester, progress: 0, loading: true, loop: 0.5);
      final b = await _render(tester, progress: 1, loading: true, loop: 0.5);
      expect(
        a.bytes.buffer.asUint8List(),
        orderedEquals(b.bytes.buffer.asUint8List()),
      );
    });

    testWidgets('不同时间点的画面不同（动画确实在变化）', (tester) async {
      final early =
          await _render(tester, progress: 0, loading: true, loop: 0.1);
      final late = await _render(tester, progress: 0, loading: true, loop: 0.6);
      expect(
        early.bytes.buffer.asUint8List(),
        isNot(orderedEquals(late.bytes.buffer.asUint8List())),
      );
    });
  });

  group('缩放', () {
    testWidgets('36x36 尺寸下按比例缩放，描边仍落在路径上', (tester) async {
      final pixels =
          await _render(tester, progress: 1, loading: false, size: 36);
      final checked = _expectSegments(
        pixels,
        [
          [0, 1],
        ],
        scale: 0.5,
      );
      expect(checked, greaterThan(10));
    });

    testWidgets('36x36 的 Loading 帧与 72x72 的区间一致', (tester) async {
      const loop = 0.6;
      final pixels = await _render(tester,
          progress: 0, loading: true, loop: loop, size: 36);
      expect(_expectSegments(pixels, _loadingSegments(loop), scale: 0.5),
          greaterThan(8));
    });
  });
}
