import 'package:flutter/material.dart';

class MSXDashedLine extends StatelessWidget {
  final double height;
  final Color color;

  const MSXDashedLine({super.key, required this.height, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: MSX_DashedLinePainter(height: height, color: color),
      size: Size.infinite,
    );
  }
}

class MSX_DashedLinePainter extends CustomPainter {
  double height;
  Color color;

  MSX_DashedLinePainter({required this.height, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = height
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const dashWidth = 5;
    const dashSpace = 5;

    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0), Offset(startX + dashWidth, 0), paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(MSX_DashedLinePainter oldDelegate) {
    return height != oldDelegate.height || color != oldDelegate.color;
  }
}
