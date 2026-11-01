import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class MSXSparklineChartView extends StatelessWidget {
  final List<double> data;
  final Color color;
  final Size size;

  /// 线宽。首页迷你图保持 2，美股总览设计稿是 1。
  final double strokeWidth;

  /// 线下渐变的最大不透明度。首页保持 0.4，美股总览设计稿是 0.12。
  final double fillOpacity;

  /// 末点圆点。美股总览走势图右端有一个 1px 点。
  final bool showEndDot;

  const MSXSparklineChartView({
    super.key,
    required this.data,
    required this.color,
    required this.size,
    this.strokeWidth = 2,
    this.fillOpacity = 0.4,
    this.showEndDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SizedBox(
        height: size.height,
        width: size.width,
        child: CustomPaint(
          painter: MSXSparklineChartPainter(
            data,
            color,
            strokeWidth: strokeWidth,
            fillOpacity: fillOpacity,
            showEndDot: showEndDot,
          ),
          size: const Size(double.infinity, double.infinity),
        ),
      ),
    );
  }
}

class MSXSparklineChartPainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final double strokeWidth;
  final double fillOpacity;
  final bool showEndDot;

  MSXSparklineChartPainter(
    this.data,
    this.color, {
    this.strokeWidth = 2,
    this.fillOpacity = 0.4,
    this.showEndDot = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || data.length < 2) return;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 默认透明度阶梯对应首页的 0.4。总览传入 0.12 时按同样比例变淡。
    final fade = fillOpacity / 0.4;
    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.4 * fade),
          color.withValues(alpha: 0.3 * fade),
          color.withValues(alpha: 0.2 * fade),
          color.withValues(alpha: 0.1 * fade),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final points = <Offset>[];
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final isFlat = range == 0;

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final y = isFlat
          ? size.height / 2
          : size.height -
              ((data[i] - minValue) / range * size.height * 0.8) -
              size.height * 0.1;
      points.add(Offset(x, y));
    }

    // 曲线路径
    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final current = points[i];
      final controlX = prev.dx + (current.dx - prev.dx) / 2;
      path.quadraticBezierTo(controlX, prev.dy, current.dx, current.dy);
    }

    final fillPath = Path()..moveTo(points[0].dx, points[0].dy); // 从起点开始

    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final current = points[i];
      final controlX = prev.dx + (current.dx - prev.dx) / 2;
      fillPath.quadraticBezierTo(controlX, prev.dy, current.dx, current.dy);
    }

    fillPath.lineTo(points.last.dx, size.height);
    fillPath.lineTo(points.first.dx, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, gradientPaint);
    canvas.drawPath(path, linePaint);
    if (showEndDot) {
      canvas.drawCircle(points.last, 1, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant MSXSparklineChartPainter oldDelegate) {
    return !listEquals(oldDelegate.data, data) ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.fillOpacity != fillOpacity ||
        oldDelegate.showEndDot != showEndDot;
  }
}
