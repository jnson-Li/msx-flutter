import 'dart:math';

import 'package:flutter/material.dart';

class MSXPayRadialWaveView extends StatefulWidget {
  final double size;
  final Color color;
  final Duration duration;

  const MSXPayRadialWaveView({
    Key? key,
    this.size = 240,
    this.color = Colors.blue,
    this.duration = const Duration(seconds: 2),
  }) : super(key: key);

  @override
  MSX_RadialWaveState createState() => MSX_RadialWaveState();
}

class MSX_RadialWaveState extends State<MSXPayRadialWaveView> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat(); // 循环播放
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: MSX_RadialPainter(animation: _controller, color: widget.color),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
      ),
    );
  }
}

class MSX_RadialPainter extends CustomPainter {
  final Animation<double> animation;
  final Color color;

  MSX_RadialPainter({required this.animation, required this.color}) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = sqrt(pow(size.width / 2, 2) + pow(size.height / 2, 2));
    final radius = maxRadius * animation.value;

    final gradient = RadialGradient(
      colors: [
        color.withOpacity(1 - animation.value),
        color.withOpacity(0),
      ],
    );

    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()..shader = gradient.createShader(rect);

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant MSX_RadialPainter oldDelegate) {
    return oldDelegate.animation.value != animation.value || oldDelegate.color != color;
  }
}
