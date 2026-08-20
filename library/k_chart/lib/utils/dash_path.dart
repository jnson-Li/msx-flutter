import 'dart:ui';

import 'package:k_chart/drawing/drawing_enum.dart';

Path dashPathWithStyle(Path path, DotStyle style) {
  return dashPath(path, dashWidth: style.dotWidth, dashSpace: style.dotSpace);
}

Path dashPath(
  Path path, {
  required double dashWidth,
  required double dashSpace,
}) {
  if (dashSpace == 0) return path;
  final dashPath = Path();
  double distance = 0;
  for (PathMetric pathMetric in path.computeMetrics()) {
    while (distance < pathMetric.length) {
      dashPath.addPath(
        pathMetric.extractPath(distance, distance + dashWidth),
        Offset.zero,
      );
      distance += dashWidth;
      distance += dashSpace;
    }
  }
  return dashPath;
}
