import 'dart:math';

import 'package:flutter/material.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/utils/dash_path.dart';

/// 平行线
class ParallelLinesRenderer extends BaseDrawingRenderer {
  DrawingParallelLinesEntity entity;

  ParallelLinesRenderer({required this.entity, required super.painter})
      : super(drawingEntity: entity);

  // 绘制的线段
  List<Pair<Offset, Offset>> drawSegments = [];

  // 实际绘制的多边形
  List<Offset> polygonPoints = [];

  /// 画线
  void drawLine(Canvas canvas, Size size) {
    final s = entity.startPoint;
    final e = entity.endPoint;
    final o = entity.offsetPoint;
    if (s != null && e != null && o != null) {
      final start = painter.convertToMainPoint(s);
      final end = painter.convertToMainPoint(e);
      final offset = painter.convertToMainPoint(o);
      keyPoints = [start, end, offset];

      final mainRect = painter.mDrawRect;
      final linePaint = Paint()
        ..color = drawingEntity.lineConfig.lineColor.value
        ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      final dotStyle = drawingEntity.lineConfig.lineDotStyle;

      final yDiff = end.dy - start.dy;
      final xDiff = end.dx - start.dx;
      drawSegments = [];
      polygonPoints = [];
      if (xDiff == 0) {
        // 只绘制竖线与点
        final segment = calculateSegmentsIntersect(start, end, mainRect);
        if (segment != null) {
          drawSegments.add(segment);
          final path = Path();
          path.moveTo(segment.first.dx, segment.first.dy);
          path.lineTo(segment.second.dx, segment.second.dy);
          Path dotPath = dashPathWithStyle(path, dotStyle);
          canvas.drawPath(dotPath, linePaint);
        }
      } else {
        // 线段所在直线方程为 y = kx + b
        double k = yDiff / xDiff;
        double mB = start.dy - k * start.dx;
        double b = offset.dy - k * offset.dx;

        double sStartY = start.dx * k + b;
        double sEndY = end.dx * k + b;
        final sStart = Offset(start.dx, sStartY);
        final sEnd = Offset(end.dx, sEndY);

        double cB = (mB + b) / 2;

        double cStartY = start.dx * k + cB;
        double cEndY = end.dx * k + cB;
        final cStart = Offset(start.dx, cStartY);
        final cEnd = Offset(end.dx, cEndY);

        // 主线
        final mSegment = calculateSegmentsIntersect(start, end, mainRect);
        if (mSegment != null) {
          final path = Path();
          path.moveTo(mSegment.first.dx, mSegment.first.dy);
          path.lineTo(mSegment.second.dx, mSegment.second.dy);
          Path dotPath = dashPathWithStyle(path, dotStyle);
          canvas.drawPath(dotPath, linePaint);
        }

        // 中线
        final cSegment = calculateSegmentsIntersect(cStart, cEnd, mainRect);
        if (cSegment != null) {
          final path = Path();
          path.moveTo(cSegment.first.dx, cSegment.first.dy);
          path.lineTo(cSegment.second.dx, cSegment.second.dy);
          Path dotPath;
          if (dotStyle == DotStyle.none) {
            dotPath = dashPathWithStyle(path, DotStyle.zebra);
          } else {
            dotPath = dashPathWithStyle(path, dotStyle);
          }
          canvas.drawPath(dotPath, linePaint);
        }

        // 副线
        final sSegment = calculateSegmentsIntersect(sStart, sEnd, mainRect);
        if (sSegment != null) {
          final path = Path();
          path.moveTo(sSegment.first.dx, sSegment.first.dy);
          path.lineTo(sSegment.second.dx, sSegment.second.dy);
          Path dotPath = dashPathWithStyle(path, dotStyle);
          canvas.drawPath(dotPath, linePaint);
        }

        // 重叠多边形
        final para = Parallelogram(start, end, sEnd, sStart);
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
      }

      drawKeyPoints(canvas, size);
    }
  }

  /// 是否点击在画线附近(返回是否在附近，及距离)
  @override
  Pair<bool, double?> isClickNearDrewLine(Offset point, {double? distance}) {
    if (drawSegments.isNotEmpty) {
      // 竖线时
      final distances = <double>[];
      for (var segment in drawSegments) {
        distances.add(getDistanceToLine(point, segment.first, segment.second));
      }
      var minValue = distances
          .reduce((value, element) => value < element ? value : element);

      final o = entity.offsetPoint;
      if (o != null) {
        final offset = painter.convertToMainPoint(o);
        minValue = min(minValue, getDistance(point, offset));
      }

      return Pair(minValue <= (distance ?? distanceThreshold), minValue);
    } else if (polygonPoints.isNotEmpty) {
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
