import 'package:flutter/material.dart';

enum DrawingLineStyle {
  /// 趋势线
  trendLine,

  /// 延伸趋势线
  extendedTrendLine,

  /// 射线
  ray,

  /// 水平直线
  horizontalStraightLine,

  /// 水平线段
  horizontalLineSegment,

  /// 垂直线段
  verticalLineSegment,

  /// 平行线
  parallelLines,

  /// 价格线
  priceLine,

  /// 三浪
  threeWaveLine,

  /// 五浪
  fiveWaveLine,

  /// 矩形
  rectangle,

  /// 斐波那契回撤
  fibonacciRetracement;
}

/// 线条颜色
enum LineColor {
  red,
  orange,
  yellow,
  green,
  blue,
  purple;

  Color get value {
    switch (this) {
      case LineColor.red:
        return const Color(0xFFFD5760);
      case LineColor.orange:
        return const Color(0xFFFF7A00);
      case LineColor.yellow:
        return const Color(0xFFBCFF2F);
      case LineColor.green:
        return const Color(0xFF5AD8A6);
      case LineColor.blue:
        return const Color(0xFF5B8FF9);
      case LineColor.purple:
        return const Color(0xFF5C00F3);
    }
  }

  String toJson() {
    return name;
  }

  static LineColor fromJson(String json) {
    return LineColor.values.firstWhere((element) => element.toJson() == json);
  }
}

/// 线条粗细
enum LineWeight {
  thin,
  regular,
  medium,
  bold;

  double get value {
    switch (this) {
      case LineWeight.thin:
        return 0.6;
      case LineWeight.regular:
        return 1;
      case LineWeight.medium:
        return 2;
      case LineWeight.bold:
        return 3;
    }
  }

  String toJson() {
    return name;
  }

  static LineWeight fromJson(String json) {
    return LineWeight.values.firstWhere((element) => element.toJson() == json);
  }
}

/// 虚线类型
enum DotStyle {
  // 紧密
  weight,
  // 中等
  middle,
  // 宽松
  light,
  // 斑马线（与实线等距）
  zebra,
  // 实线
  none;

  /// 虚线线段长度
  double get dotWidth => 5;

  /// 虚线空格长度
  double get dotSpace {
    switch (this) {
      case DotStyle.weight:
        return 1;
      case DotStyle.middle:
        return 2;
      case DotStyle.light:
        return 4;
      case DotStyle.zebra:
        return dotWidth;
      case DotStyle.none:
        return 0;
    }
  }

  String toJson() {
    return name;
  }

  static DotStyle fromJson(String json) {
    return DotStyle.values.firstWhere((element) => element.toJson() == json);
  }
}

/// 区域背景色
enum LineAreaColor {
  red,
  orange,
  yellow,
  transparent,
  green,
  blue,
  purple;

  Color get value {
    switch (this) {
      case LineAreaColor.red:
        return const Color(0x33FD5760);
      case LineAreaColor.orange:
        return const Color(0x33FF7A00);
      case LineAreaColor.yellow:
        return const Color(0x33BCFF2F);
      case LineAreaColor.transparent:
        return Colors.transparent;
      case LineAreaColor.green:
        return const Color(0x335AD8A6);
      case LineAreaColor.blue:
        return const Color(0x335B8FF9);
      case LineAreaColor.purple:
        return const Color(0x335C00F3);
    }
  }

  String toJson() {
    return name;
  }

  static LineAreaColor fromJson(String json) {
    return LineAreaColor.values
        .firstWhere((element) => element.toJson() == json);
  }
}

/// 线段类型
enum SegmentStyle {
  /// 线段
  normal,

  /// 延伸直线
  extended,

  /// 射线
  ray;
}
