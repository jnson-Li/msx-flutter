import 'package:flutter/material.dart';

class MSXDashLine extends StatelessWidget {
  const MSXDashLine(
      {super.key,
      this.direction = Axis.horizontal,
      required this.dashLength,
      required this.dashSpacing,
      this.dashWidth = 1,
      this.color});

  /// 方向
  final Axis direction;

  /// 虚线线段长度
  final double dashLength;

  /// 虚线空格长度
  final double dashSpacing;

  /// 虚线宽度
  final double dashWidth;

  /// 虚线颜色
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final boxWidth = direction == Axis.horizontal
          ? constraints.constrainWidth()
          : constraints.constrainHeight();
      final dashCount = (boxWidth / (dashLength + dashSpacing)).floor();
      return Flex(
        direction: direction,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(dashCount, (index) {
          return SizedBox(
            width: direction == Axis.horizontal ? dashLength : dashWidth,
            height: direction == Axis.horizontal ? dashWidth : dashLength,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color),
            ),
          );
        }),
      );
    },
    );
  }
}
