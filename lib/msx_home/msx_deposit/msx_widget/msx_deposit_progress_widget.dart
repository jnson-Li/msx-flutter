import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXDepositProgressWidget extends CustomPainter {
  MSXDepositProgressWidget(this.progress, this.backgroundColor,
      this.progressColor, this.radius);
  final double progress;
  final Color backgroundColor;
  final Color progressColor;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);

    final bgPaint = Paint()..color = backgroundColor;
    final fgPaint = Paint()..color = progressColor;
    final width=size.width;
    final rRectBg = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, size.height),
      Radius.circular(radius),
    );
    canvas.drawRRect(rRectBg, bgPaint);

    final fgWidth = width * clamped;
    if (fgWidth <= 0) return;

    // 前景也用 RRect，宽度为 fgWidth（保证两端圆角）
    final rRectFg = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        0, 0, fgWidth, size.height,
      ),
      Radius.circular(radius),
    );
    canvas.drawRRect(rRectFg, fgPaint);
    
  }

  @override
  bool shouldRepaint(covariant MSXDepositProgressWidget old) {
    return old.progress != progress ||
        old.backgroundColor != backgroundColor ||
        old.progressColor != progressColor ||
        old.radius != radius;
  }


}
