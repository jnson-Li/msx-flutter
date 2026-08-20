import 'package:flutter/material.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/utils/dash_path.dart';

/// 价格线
class PriceLineRenderer extends BaseDrawingRenderer {
  DrawingPriceLineEntity entity;

  PriceLineRenderer({required this.entity, required super.painter})
      : super(drawingEntity: entity);

  // 绘制的线段
  List<Pair<Offset, Offset>> drawSegments = [];

  /// 画线
  void drawLine(Canvas canvas, Size size) {
    final start = drawingEntity.startPoint;
    if (start == null) return;
    final point = painter.convertToMainPoint(start);
    keyPoints = [point];

    final mainRect = painter.mDrawRect;
    final linePaint = Paint()
      ..color = drawingEntity.lineConfig.lineColor.value
      ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final dotWidth = drawingEntity.lineConfig.lineDotStyle.dotWidth;
    final dotSpace = drawingEntity.lineConfig.lineDotStyle.dotSpace;

    drawSegments = [];
    final endPoint = Offset(point.dx + 1, point.dy);
    final segment = calculateSegmentsIntersect(point, endPoint, mainRect,
        style: SegmentStyle.ray);
    if (segment != null) {
      drawSegments.add(segment);
      final path = Path();
      path.moveTo(segment.first.dx, segment.first.dy);
      path.lineTo(segment.second.dx, segment.second.dy);
      Path dotPath = dashPath(path, dashWidth: dotWidth, dashSpace: dotSpace);
      canvas.drawPath(dotPath, linePaint);

      // 绘制 Y 轴价格
      TextPainter tp = painter.getTextPainter(
          painter.priceNumFormat(start.value),
          drawingEntity.lineConfig.lineColor.value);
      tp.paint(canvas, Offset(point.dx, point.dy - tp.height));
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
