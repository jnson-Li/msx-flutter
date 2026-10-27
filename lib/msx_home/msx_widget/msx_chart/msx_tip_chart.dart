import 'package:flutter/material.dart';
import 'dart:math' as math;

class MSXGreedGauge extends StatefulWidget {
  final double value;
  final String label;
  final double minValue;
  final double maxValue;

  const MSXGreedGauge({
    Key? key,
    this.value = 50,
    this.label = 'Greed',
    this.minValue = 0,
    this.maxValue = 100,
  }) : super(key: key);

  @override
  MSX_GreedGaugeState createState() => MSX_GreedGaugeState();
}

class MSX_GreedGaugeState extends State<MSXGreedGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: widget.value,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 118,
        height: 100,
        child: Stack(
          children: [
            Image.asset(
              'assets/indicator_chart/indicator_greed_fear_background.png',
              width: 118,
              height: 56,
            ),
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  painter: MSXGaugePainter(
                    animationValue: _animation.value,
                    value: widget.value,
                    minValue: widget.minValue,
                    maxValue: widget.maxValue,
                    label: widget.label,
                  ),
                  size: const Size(118, 60),
                );
              },
            ),
            CustomPaint(
              size: const Size(118, 56),
              painter: MSXUpperHalfEllipsePainter(),
            )
          ],
        ));
  }
}

class MSXGaugePainter extends CustomPainter {
  final double value;
  final double animationValue;
  final double minValue;
  final double maxValue;
  final String label;

  MSXGaugePainter({
    required this.value,
    required this.animationValue,
    required this.minValue,
    required this.maxValue,
    required this.label,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = math.min(size.width, size.height * 2) * 0.5;
    final strokeWidth = 7.0;

    // 绘制点
    _drawPointerDot(canvas, center, radius, strokeWidth);
  }

  void _drawPointerDot(
    Canvas canvas,
    Offset center,
    double radius,
    double strokeWidth,
  ) {
    // 归一化当前值
    final normalizedValue = (value - minValue) / (maxValue - minValue);

    // 仪表盘起始与范围角度 (180度半圆)
    final startAngle = math.pi; // 从左边开始
    final sweepAngle = math.pi; // 180度
    final pointerAngle = startAngle + (sweepAngle * normalizedValue);

    // 指示点的位置
    final dotRadius = radius;

    var dotPosition = Offset(
      center.dx + dotRadius * math.cos(pointerAngle),
      center.dy + dotRadius * math.sin(pointerAngle),
    );
    dotPosition = getPointOnTopHalfEllipse(0.36, const Size(118, 56));

    final centerPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    canvas.drawCircle(dotPosition, 8, centerPaint);

    final centerWhitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(dotPosition, 6, centerWhitePaint);
  }

  Offset getPointOnTopHalfEllipse(double value, Size size) {
    assert(value >= 0 && value <= 1);

    final a = size.width / 2; // 半轴 a
    final b = size.height / 2; // 半轴 b

    final cx = a;
    final cy = b;

    final theta = value * math.pi;

    final x = cx + a * math.cos(theta);
    final y = cy - b * math.sin(theta); // 上半椭圆 ⇒ y 递减

    return Offset(x, y);
  }

  void _drawBackgroundArcs(Canvas canvas, Offset center, double radius,
      double strokeWidth, List<Color> colors) {
    final startAngle = math.pi; // 开始角度 (左边，180度)
    final sweepAngle = math.pi; // 总角度 (180度半圆)
    final gapAngle = math.pi * 0.07; // 段之间的间隙
    final segmentAngle =
        (sweepAngle - gapAngle * (colors.length - 1)) / colors.length;

    for (int i = 0; i < colors.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final currentStartAngle =
          startAngle + (segmentAngle * i) + (gapAngle * i);
      final currentSweepAngle = segmentAngle - gapAngle;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        currentStartAngle,
        currentSweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

// 使用示例的Widget
class MSXUpperHalfEllipsePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double offset = 2;
    final double a = 59 - offset; // 水平半轴
    final double b = 56 - offset; // 垂直半轴（向上）
    const int segments = 100;

    final Path path = Path();

    for (int i = 0; i <= segments; i++) {
      final double t = i / segments;
      final double theta = t * math.pi; // [0, π]

      final double x = a * math.cos(theta) + a; // 起点 x = 0，终点 x = 118
      final double y = -b * math.sin(theta); // 翻转 sin ⇒ 弧线向上

      final point = Offset(x, y + b); // 把 y 平移回画布下边界（从顶部拉回来）

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    final Paint arcPaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, arcPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

/// 输入 value (0~1)，返回椭圆上半弧对应点坐标
Offset getPointOnUpperHalfEllipse(double value, Size size) {
  final double a = size.width / 2;
  final double b = size.height;
  final double clampedValue = value.clamp(0, 1);
  final double theta = clampedValue * math.pi;

  final double x = a * math.cos(theta) + a;
  final double y = -b * math.sin(theta) + b;

  return Offset(x, y);
}
