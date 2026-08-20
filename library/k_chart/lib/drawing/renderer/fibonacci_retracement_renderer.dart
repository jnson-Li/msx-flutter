import 'dart:math';

import 'package:flutter/material.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/utils/dash_path.dart';

/// 斐波那契回撤
class FibonacciRetracementRenderer extends BaseDrawingRenderer {
  DrawingFibonacciRetracementEntity entity;

  FibonacciRetracementRenderer({required this.entity, required super.painter})
      : super(drawingEntity: entity);

  // 实际绘制的多边形
  List<Offset> polygonPoints = [];

  /// 1.0
  /// 0.786
  /// 0.618
  /// 0.5
  /// 0.382
  /// 0.236
  /// 0

  /// 画线
  void drawLine(Canvas canvas, Size size) {
    final s = entity.startPoint;
    final e = entity.endPoint;
    if (s != null && e != null) {
      final start = painter.convertToMainPoint(s);
      final startMapping = painter
          .convertToMainPoint(ChartPointEntity(time: e.time, value: s.value));
      final end = painter.convertToMainPoint(e);
      final endMapping = painter
          .convertToMainPoint(ChartPointEntity(time: s.time, value: e.value));
      keyPoints = [start, end];

      final mainRect = painter.mDrawRect;
      final linePaint = Paint()
        ..color = drawingEntity.lineConfig.lineColor.value
        ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      final dotStyle = drawingEntity.lineConfig.lineDotStyle;

      // 绘制线段
      final fibonacciValues = _getFibonacciValue(s, e);
      final segmentPoints = _getFibonacciSegment(s, e, fibonacciValues);
      final texts = ['1.0', '0.786', '0.618', '0.5', '0.382', '0.236', '0'];
      for (var i = 0; i < segmentPoints.length; i++) {
        final segmentPoint = segmentPoints[i];
        final segment = calculateSegmentsIntersect(
            segmentPoint.first, segmentPoint.second, mainRect);
        if (segment != null) {
          final path = Path();
          path.moveTo(segment.first.dx, segment.first.dy);
          path.lineTo(segment.second.dx, segment.second.dy);
          Path dotPath = dashPathWithStyle(path, dotStyle);
          canvas.drawPath(dotPath, linePaint);

          // 绘制 Y 轴价格
          final price = fibonacciValues[i];
          TextPainter tp = painter.getTextPainter(
              '${texts[i]}(${painter.priceNumFormat(price)})',
              drawingEntity.lineConfig.lineColor.value);
          tp.paint(
              canvas,
              Offset(
                  min(segmentPoint.first.dx, segmentPoint.second.dx) -
                      tp.width -
                      2,
                  segmentPoint.first.dy - tp.height / 2));
        }
      }

      polygonPoints = [];
      // 重叠多边形
      final para = Parallelogram(start, startMapping, end, endMapping);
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

  // 数值
  List<double> _getFibonacciValue(
      ChartPointEntity start, ChartPointEntity end) {
    final valueDiff = start.value - end.value;
    return [
      start.value,
      end.value + valueDiff * 0.786,
      end.value + valueDiff * 0.618,
      end.value + valueDiff * 0.5,
      end.value + valueDiff * 0.382,
      end.value + valueDiff * 0.236,
      end.value,
    ];
  }

  // 线段
  List<Pair<Offset, Offset>> _getFibonacciSegment(
      ChartPointEntity start, ChartPointEntity end, List<double> values) {
    List<Pair<Offset, Offset>> segmentPoints = [];
    for (var value in values) {
      final first = ChartPointEntity(time: start.time, value: value);
      final second = ChartPointEntity(time: end.time, value: value);
      final firstPoint = painter.convertToMainPoint(first);
      final secondPoint = painter.convertToMainPoint(second);
      segmentPoints.add(Pair(firstPoint, secondPoint));
    }
    return segmentPoints;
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
