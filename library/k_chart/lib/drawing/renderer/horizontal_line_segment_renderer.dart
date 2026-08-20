import 'dart:ui';

import 'package:k_chart/drawing/drawing_horizontal_line_segment_entity.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/utils/dash_path.dart';

import 'base_drawing_renderer.dart';
import 'drawing_utils.dart';

/// 水平线段
class HorizontalLineSegmentRenderer extends BaseDrawingRenderer {
  DrawingHorizontalLineSegmentEntity entity;

  HorizontalLineSegmentRenderer({required this.entity, required super.painter})
      : super(drawingEntity: entity);

  // 绘制的线段
  List<Pair<Offset, Offset>> drawSegments = [];

  /// 画线
  void drawLine(Canvas canvas, Size size) {
    final points =
        drawingEntity.points.map((e) => painter.convertToMainPoint(e)).toList();
    keyPoints = points;

    final mainRect = painter.mDrawRect;
    final linePaint = Paint()
      ..color = drawingEntity.lineConfig.lineColor.value
      ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final dotWidth = drawingEntity.lineConfig.lineDotStyle.dotWidth;
    final dotSpace = drawingEntity.lineConfig.lineDotStyle.dotSpace;

    drawSegments = [];
    Offset? _lastPoint;
    for (var p in keyPoints) {
      if (_lastPoint != null) {
        final segment = calculateSegmentsIntersect(_lastPoint, p, mainRect);
        if (segment != null) {
          drawSegments.add(segment);
          final path = Path();
          path.moveTo(segment.first.dx, segment.first.dy);
          path.lineTo(segment.second.dx, segment.second.dy);
          Path dotPath =
              dashPath(path, dashWidth: dotWidth, dashSpace: dotSpace);
          canvas.drawPath(dotPath, linePaint);
        }
      }
      _lastPoint = p;
    }

    drawKeyPoints(canvas, size);
  }

  /// 是否点击在画线附近(返回是否在附近，及距离)
  @override
  Pair<bool, double?> isClickNearDrewLine(Offset point, {double? distance}) {
    final distances = <double>[];
    for (var segment in drawSegments) {
      distances.add(getDistanceToLine(point, segment.first, segment.second));
    }
    if (distances.isNotEmpty) {
      final minValue = distances
          .reduce((value, element) => value < element ? value : element);
      return Pair(minValue <= (distance ?? distanceThreshold), minValue);
    } else {
      return Pair(false, null);
    }
  }
}
