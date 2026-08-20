import 'package:flutter/material.dart';
import 'dart:math';

class MSXBrokenCirclePainter extends CustomPainter {
  final List<Color> colors; // 三部分自定义颜色
  final double strokeWidth; // 线条粗细
  final double gapDegree; // 间隙角度（单位：度）

  MSXBrokenCirclePainter({
    required this.colors,
    this.strokeWidth = 10.0,
    this.gapDegree = 5.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * 0.4; // 动态适配半径
    final gapRadians = gapDegree * (pi / 180); // 角度转弧度

    // 计算每段圆弧的实际扫过角度（总360°减去间隙）
    final sweepAngle = (2 * pi - 3 * gapRadians) / 3;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round; // 圆头端点消除毛刺[4](@ref)

    // 绘制三段圆弧
    for (int i = 0; i < 3; i++) {
      paint.color = colors[i];
      final startAngle = i * (sweepAngle + gapRadians);
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
