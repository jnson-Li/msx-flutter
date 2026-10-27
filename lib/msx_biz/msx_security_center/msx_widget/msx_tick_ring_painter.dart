import 'dart:math';
import 'package:flutter/material.dart';

/// 放射状刻度线圆环绘制器
///
/// 参考 SVG（54×54 viewBox），所有半径均为 SVG 坐标，运行时等比缩放：
///
/// 激活刻度：
///   外半径 = 27（外径 54），内半径 = 22，高度 = 5
///
/// 未激活刻度：
///   外半径 = 26（外径 52），内半径 = 22，高度 = 4
///   与激活刻度同心（共用内半径）
///
/// 刻度形状：轻微梯形，外端宽 2.0，内端宽 1.7（外宽内窄）
/// 刻度总数固定 40，平头无圆角。
///
/// 外部传入 [progress]（0.0–1.0）控制高亮进度；
/// [activeColor] 为高亮色，[inactiveColor] 为未激活色。
class TickRingPainter extends CustomPainter {
  final double progress; // 进度 0.0 - 1.0
  final Color activeColor; // 激活颜色
  final Color inactiveColor; // 未激活颜色

  const TickRingPainter({
    required this.progress,
    required this.activeColor,
    this.inactiveColor = const Color(0xFFBAC0CA),
  });

  // SVG 坐标系参数（54×54 viewBox），运行时乘以 scale 映射到实际 widget 尺寸
  static const double _svgSize = 54.0;             // viewBox 宽高，缩放基准
  static const double _svgInnerRadius = 22.0;      // 内半径（激活/未激活共用，同心圆）

  // 激活刻度：外半径 27，高度 = 27 - 22 = 5
  static const double _svgActiveOuterRadius = 27.0;

  // 未激活刻度：外半径 26，高度 = 26 - 22 = 4
  static const double _svgInactiveOuterRadius = 26.0;

  // 刻度宽度：外端 2.0、内端 1.7（轻微梯形，外宽内窄），激活/未激活共用
  static const double _svgOuterHalfWidth = 1.0;    // 外端半宽（总宽 2.0）
  static const double _svgInnerHalfWidth = 0.85;   // 内端半宽（总宽 1.7）

  // 固定刻度总数
  static const int _numTicks = 40;

  @override
  void paint(Canvas canvas, Size size) {
    // 将 SVG 坐标系等比映射到实际 widget 尺寸
    final double scale = size.width / _svgSize;

    final double innerRadius = _svgInnerRadius * scale;
    final double activeOuterRadius = _svgActiveOuterRadius * scale;
    final double inactiveOuterRadius = _svgInactiveOuterRadius * scale;

    // 外端 / 内端半宽（切线方向），激活与未激活共用相同梯形比例
    final double halfOuter = _svgOuterHalfWidth * scale;
    final double halfInner = _svgInnerHalfWidth * scale;

    final center = Offset(size.width / 2, size.height / 2);

    // 高亮刻度数量（向上取整，使进度视觉连续）
    final int activeTicks = (progress * _numTicks).ceil();

    // 填充画笔（无描边，无圆角）
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;

    final inactivePaint = Paint()
      ..color = inactiveColor
      ..style = PaintingStyle.fill;

    // 从 12 点钟（-π/2）顺时针依次绘制 40 根刻度
    for (int i = 0; i < _numTicks; i++) {
      final double angle = (i / _numTicks) * 2 * pi - pi / 2;
      final double cosA = cos(angle);
      final double sinA = sin(angle);

      // 切线方向（垂直于半径），用于左右偏移
      final double perpX = -sinA;
      final double perpY = cosA;

      final bool isActive = i < activeTicks;

      // 激活刻度用大外径（高度 5），未激活用小外径（高度 3），内径共用
      final double outerRadius =
          isActive ? activeOuterRadius : inactiveOuterRadius;

      // 外端中心点与内端中心点
      final double ocx = center.dx + outerRadius * cosA;
      final double ocy = center.dy + outerRadius * sinA;
      final double icx = center.dx + innerRadius * cosA;
      final double icy = center.dy + innerRadius * sinA;

      // 梯形四顶点：外端左、外端右、内端右、内端左（顺时针）
      // 外端较宽（2.0），内端略窄（1.7）→ 轻微向心收窄
      final path = Path()
        ..moveTo(ocx + halfOuter * perpX, ocy + halfOuter * perpY)
        ..lineTo(ocx - halfOuter * perpX, ocy - halfOuter * perpY)
        ..lineTo(icx - halfInner * perpX, icy - halfInner * perpY)
        ..lineTo(icx + halfInner * perpX, icy + halfInner * perpY)
        ..close();

      canvas.drawPath(path, isActive ? activePaint : inactivePaint);
    }
  }

  @override
  bool shouldRepaint(covariant TickRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
