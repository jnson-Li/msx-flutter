import 'package:flutter/material.dart';
//虚线
class MSXVerticalDashedLine extends StatelessWidget {
  final double height; // 虚线的高度
  final double dashWidth; // 每个点的长度
  final double dashSpace; // 点之间的间距
  final Color color; // 虚线颜色
  final double strokeWidth; // 虚线的粗细

  const MSXVerticalDashedLine({
    Key? key,
    required this.height,
    this.dashWidth = 5,
    this.dashSpace = 5,
    this.color = Colors.black,
    this.strokeWidth = 1,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(strokeWidth, height), // 宽度为 strokeWidth，高度为 height
      painter: MSX_DashedLinePainter(
        dashWidth: dashWidth,
        dashSpace: dashSpace,
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class MSX_DashedLinePainter extends CustomPainter {
  final double dashWidth;
  final double dashSpace;
  final Color color;
  final double strokeWidth;

  MSX_DashedLinePainter({
    required this.dashWidth,
    required this.dashSpace,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    double startY = 0;
    while (startY < size.height) {
      // 绘制一个点
      canvas.drawLine(
        Offset(0, startY),
        Offset(0, startY + dashWidth),
        paint,
      );
      // 更新下一个点的起始位置
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

