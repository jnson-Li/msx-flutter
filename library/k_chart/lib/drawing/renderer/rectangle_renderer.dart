import 'dart:ui';

import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/utils/dash_path.dart';

/// 矩形
class RectangleRenderer extends BaseDrawingRenderer {
  DrawingRectangleEntity entity;

  RectangleRenderer({required this.entity, required super.painter})
      : super(drawingEntity: entity);

  // 实际绘制的多边形
  List<Offset> polygonPoints = [];

  /// 画线
  void drawLine(Canvas canvas, Size size) {
    final s = entity.startPoint;
    final e = entity.endPoint;
    if (s != null && e != null) {
      final start = painter.convertToMainPoint(s);
      final startEnd = painter
          .convertToMainPoint(ChartPointEntity(time: e.time, value: s.value));
      final end = painter.convertToMainPoint(e);
      final endStart = painter
          .convertToMainPoint(ChartPointEntity(time: s.time, value: e.value));
      keyPoints = [start, end];

      final mainRect = painter.mDrawRect;
      final linePaint = Paint()
        ..color = drawingEntity.lineConfig.lineColor.value
        ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      final dotStyle = drawingEntity.lineConfig.lineDotStyle;

      // 绘制边框
      final tSegment = calculateSegmentsIntersect(start, startEnd, mainRect);
      final rSegment = calculateSegmentsIntersect(startEnd, end, mainRect);
      final bSegment = calculateSegmentsIntersect(end, endStart, mainRect);
      final lSegment = calculateSegmentsIntersect(endStart, start, mainRect);
      for (var segment in [tSegment, rSegment, bSegment, lSegment]) {
        if (segment != null) {
          final path = Path();
          path.moveTo(segment.first.dx, segment.first.dy);
          path.lineTo(segment.second.dx, segment.second.dy);
          Path dotPath = dashPathWithStyle(path, dotStyle);
          canvas.drawPath(dotPath, linePaint);
        }
      }

      polygonPoints = [];
      // 重叠多边形
      final para = Parallelogram(start, startEnd, end, endStart);
      final overlappingPolygon = getOverlappingPolygon(mainRect, para);
      polygonPoints = overlappingPolygon;
      if (polygonPoints.isNotEmpty) {
        final path = Path();
        for (var i = 0; i < overlappingPolygon.length; i++) {
          final point = overlappingPolygon[i];
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..isAntiAlias = true
            ..color = drawingEntity.lineConfig.areaColor.value
            ..style = PaintingStyle.fill
            ..strokeWidth = 1.0,
        );
      }

      drawKeyPoints(canvas, size);
    }
  }

  /// 是否点击在画线附近(返回是否在附近，及距离)
  @override
  Pair<bool, double?> isClickNearDrewLine(Offset point, {double? distance}) {
    if (polygonPoints.isNotEmpty) {
      // 有重叠图形时
      if (isPointInPolygon(point, polygonPoints)) {
        return Pair(true, 0);
      } else {
        final minValue = getDistanceToPolygon(point, polygonPoints);
        return Pair(minValue <= (distance ?? distanceThreshold), minValue);
      }
    } else {
      return Pair(false, null);
    }
  }
}
