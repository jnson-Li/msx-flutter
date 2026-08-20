import 'package:flutter/material.dart';
class MSXDashedUnderlinePainterVertial extends CustomPainter {
  final Color color;
  final double strokeHeight;
  final double dashheight;
  final double dashWidth;
  final double dashSpace;

  MSXDashedUnderlinePainterVertial({
    this.color = Colors.black,
    this.strokeHeight = 1,
    this.dashheight = 5,
    this.dashSpace = 3,
    this.dashWidth=1
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = dashWidth
      ..style = PaintingStyle.stroke;

    double startY = 0;
    while (startY < size.height) {
      canvas.drawLine(
        Offset(0, startY),
        Offset(0,startY + strokeHeight),
        paint,
      );
      startY += dashheight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
