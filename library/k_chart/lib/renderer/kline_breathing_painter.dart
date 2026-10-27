import 'dart:async';

import 'package:flutter/material.dart';

// 呼吸动画管理器：封装动画逻辑，管理breathValue
class BreathAnimationManager {
  double _breathValue = 800; // 当前呼吸值
  /// 毫秒
  double get breathValue => _breathValue;
  Timer? timer;
  bool _reverse = false;

  setTimerCountDown() {
    if (timer != null) {
      timer!.cancel();
    }
    timer = Timer.periodic(const Duration(milliseconds: 16), (t) {
      // 60fps，肉眼流畅
      if (_reverse) {
        _breathValue -= 16;
        if (_breathValue < 900) {
          _reverse = false;
        }
      } else {
        _breathValue += 16;
        if (_breathValue > 2000) {
          _reverse = true;
        }
      }
    });
  }

  void dispose() {
    timer?.cancel();
  }
}

class BreathingPainter extends CustomPainter {
  double breathValue; // 呼吸动画值（从1到2）
  final Offset center; // 呼吸圆的中心点（由外部传入，适配图表位置）
  final Color color;
  BreathingPainter({
    required this.breathValue,
    required this.center,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const baseRadius = 4.0; // 呼吸圆基础半径

    // 绘制呼吸外层圆
    final breathingPaint = Paint()
      // ..color = color.withValues(alpha: 0.6)
      ..color = Colors.orange.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, baseRadius * (breathValue / 1000.0), breathingPaint);

    // 绘制呼吸中心实心圆
    final centerPaint = Paint()
      ..color = Colors.orange
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, baseRadius, centerPaint);
  }

  @override
  bool shouldRepaint(covariant BreathingPainter oldDelegate) {
    return true;
  }
}
