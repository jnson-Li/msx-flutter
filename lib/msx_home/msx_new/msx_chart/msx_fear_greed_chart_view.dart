import 'dart:math' as math;
import 'package:flutter/material.dart';

class MSXFearGreedChartView extends StatefulWidget {
  /// 椭圆宽高
  final Size size;

  /// 目标点百分比 0~1
  final double targetValue;

  /// 动画时长
  final Duration duration;

  /// 点颜色
  final Color pointColor;

  /// 点背景颜色
  final Color pointBgColor;

  final double pointDiameter;
  final double pointBgDiameter;

  const MSXFearGreedChartView({
    Key? key,
    this.size = const Size(118, 56),
    required this.targetValue,
    this.duration = const Duration(seconds: 2),
    this.pointColor = Colors.red,
    this.pointBgColor = Colors.white,
    this.pointDiameter = 5,
    this.pointBgDiameter = 7,
  })  : assert(targetValue >= 0 && targetValue <= 1),
        super(key: key);

  @override
  State<MSXFearGreedChartView> createState() =>
      MSXFearGreedChartViewState();
}

class MSXFearGreedChartViewState extends State<MSXFearGreedChartView>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _animation = Tween<double>(begin: 1, end: widget.targetValue).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    )..addListener(() {
        setState(() {});
      });

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant MSXFearGreedChartView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetValue != widget.targetValue) {
      _animation = Tween<double>(begin: 1, end: widget.targetValue).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      );
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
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
            CustomPaint(
              size: widget.size,
              painter: MSX_EllipticalArcPainter(
                  pointValue: _animation.value,
                  size: Size(widget.size.width, widget.size.height),
                  pointColor: widget.pointColor,
                  pointBgColor: widget.pointBgColor,
                  pointDiameter: widget.pointDiameter,
                  pointBgDiameter: widget.pointBgDiameter),
            )
          ],
        ),
    );
  }
}

class MSX_EllipticalArcPainter extends CustomPainter {
  final double pointValue;
  final Size size;
  final Color pointColor;
  final Color pointBgColor;
  final double pointDiameter;
  final double pointBgDiameter;

  MSX_EllipticalArcPainter(
      {required this.pointValue,
      required this.size,
      required this.pointColor,
      required this.pointBgColor,
      required this.pointDiameter,
      required this.pointBgDiameter});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset pointPos = _getAdjustedPoint(
      value: pointValue,
      diameter: size.width,
    );

    final centerBgPaint = Paint()
      ..color = pointBgColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pointPos, pointBgDiameter, centerBgPaint);
    final centerPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pointPos, pointDiameter, centerPaint);
  }

  @override
  bool shouldRepaint(covariant MSX_EllipticalArcPainter oldDelegate) {
    return oldDelegate.pointValue != pointValue ||
        oldDelegate.pointColor != pointColor ||
        oldDelegate.pointBgColor != pointBgColor;
  }
}

Offset _getAdjustedPoint({
  required double value,
  required double diameter,
}) {
  final double clampedValue = value.clamp(0.0, 1.0);
  final double a = diameter / 2;
  final double b = diameter / 2;
  final double radiusAdjustment = 3;
  final double adjustedRadius = a - radiusAdjustment;
  final double theta = clampedValue * math.pi;
  final double x = adjustedRadius * math.cos(theta) + a;
  final double y = -adjustedRadius * math.sin(theta) + b;
  return Offset(x, y);
}
