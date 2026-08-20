import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:k_chart/utils/index.dart';
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/drawing/renderer/extended_trend_line_renderer.dart';
import 'package:k_chart/drawing/renderer/fibonacci_retracement_renderer.dart';
import 'package:k_chart/drawing/renderer/five_wave_line_renderer.dart';
import 'package:k_chart/drawing/renderer/horizontal_line_segment_renderer.dart';
import 'package:k_chart/drawing/renderer/horizontal_straight_line_renderer.dart';
import 'package:k_chart/drawing/renderer/parallel_lines_renderer.dart';
import 'package:k_chart/drawing/renderer/price_line_renderer.dart';
import 'package:k_chart/drawing/renderer/ray_renderer.dart';
import 'package:k_chart/drawing/renderer/rectangle_renderer.dart';
import 'package:k_chart/drawing/renderer/three_wave_line_renderer.dart';
import 'package:k_chart/drawing/renderer/trend_line_renderer.dart';
import 'package:k_chart/drawing/renderer/vertical_line_segment_renderer.dart';
import 'package:k_chart/renderer/chart_painter.dart';

import '../../entity/index.dart';

abstract class BaseDrawingRenderer {
  ChartPainter painter;
  DrawingEntity drawingEntity;

  /// 点位圆半径
  double circleRadius = 2.5;

  /// 点位透明圆半径
  double opacityCircleRadius = 6;

  /// 距离阈值
  double distanceThreshold = 10;

  /// 绘图的高亮点
  List<Offset> keyPoints = [];

  BaseDrawingRenderer({required this.painter, required this.drawingEntity});

  factory BaseDrawingRenderer.build(
      DrawingEntity entity, ChartPainter painter) {
    if (entity is DrawingTrendLineEntity) {
      return TrendLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingExtendedTrendLineEntity) {
      return ExtendedTrendLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingRayEntity) {
      return RayRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingHorizontalStraightLineEntity) {
      return HorizontalStraightLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingHorizontalLineSegmentEntity) {
      return HorizontalLineSegmentRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingVerticalLineSegmentEntity) {
      return VerticalLineSegmentRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingParallelLinesEntity) {
      return ParallelLinesRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingPriceLineEntity) {
      return PriceLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingThreeWaveLineEntity) {
      return ThreeWaveLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingFiveWaveLineEntity) {
      return FiveWaveLineRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingRectangleEntity) {
      return RectangleRenderer(entity: entity, painter: painter);
    } else if (entity is DrawingFibonacciRetracementEntity) {
      return FibonacciRetracementRenderer(entity: entity, painter: painter);
    } else {
      throw 'Unsupported entity';
    }
  }

  /// 绘制
  void draw(Canvas canvas, Size size) {
    if (drawingEntity.isComplete) {
      if (!painter.isHiddenDrawingLine) {
        drawLine(canvas, size);
      }
    } else if (painter.isDrawing) {
      drawUncompletedLine(canvas, size);
    }
  }

  /// 画线
  void drawLine(Canvas canvas, Size size);

  /// 是否点击在画线附近(返回是否在附近，及距离)
  Pair<bool, double?> isClickNearDrewLine(Offset point, {double? distance});

  /// 是否点击在点附近(返回是否在附近，及最近的点的下标)
  Pair<bool, int?> isClickNearKeyPoint(Offset point, {double? distance}) {
    final distances = keyPoints.map((e) => getDistance(point, e)).toList();
    final minValue =
        distances.reduce((value, element) => value < element ? value : element);
    if (minValue <= (distance ?? distanceThreshold)) {
      int? index;
      for (var i = 0; i < distances.length; i++) {
        final pointDistance = distances[i];
        if (pointDistance == minValue) {
          index = i;
          break;
        }
      }
      return Pair(true, index);
    }
    return Pair(false, null);
  }

  /// 未完成时画线
  void drawUncompletedLine(Canvas canvas, Size size) {
    final points =
        drawingEntity.points.map((e) => painter.convertToMainPoint(e)).toList();
    final reservePoint = drawingEntity.reservePoint;
    // 线段
    drawUncompletedSegmentLine(
      canvas,
      size,
      points: points,
      reservePoint: reservePoint != null
          ? painter.convertToMainPoint(reservePoint)
          : null,
    );

    if (reservePoint != null) {
      final point = painter.convertToMainPoint(reservePoint);
      Paint linePaint = Paint()
        ..color = drawingEntity.lineConfig.lineColor.value
        ..strokeWidth = 0.6
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      // 交叉线
      painter.drawCrossLineWithConfig(
        canvas,
        size,
        point: point,
        showMagnet: painter.enableMagnet,
        lineXPaint: linePaint,
        lineYPaint: linePaint,
        circleRadius: 2.5,
        circlePaint: Paint()..color = drawingEntity.lineConfig.lineColor.value,
        opacityCircleRadius: 3,
        opacityCirclePaint: Paint()
          ..color = drawingEntity.lineConfig.lineColor.value.withOpacity(0.2),
      );
      painter.drawCrossLineTextWithConfig(
        canvas,
        size,
        point: point,
        orangePrice: reservePoint.value,
        orangeTime: reservePoint.time,
        renderer: painter.mMainRenderer,
        textColor: painter.chartColors.crossTextColor,
        backgroundPaint: painter.selectPointPaint,
      );
    }
  }

  /// 画未完成时线段
  /// points: 点位
  /// reservePoints: 预备点
  void drawUncompletedSegmentLine(
    Canvas canvas,
    Size size, {
    required List<Offset> points,
    Offset? reservePoint,
  }) {
    if (points.isEmpty) return;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      // 中心点
      canvas.drawCircle(point, circleRadius,
          Paint()..color = drawingEntity.lineConfig.lineColor.value);
      // 中心点虚点
      canvas.drawCircle(
          point,
          opacityCircleRadius,
          Paint()
            ..color =
                drawingEntity.lineConfig.lineColor.value.withOpacity(0.2));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    if (reservePoint != null) {
      path.lineTo(reservePoint.dx, reservePoint.dy);
    }
    Path dotPath = dashPath(path,
        dashWidth: drawingEntity.lineConfig.lineDotStyle.dotWidth,
        dashSpace: drawingEntity.lineConfig.lineDotStyle.dotSpace);

    canvas.drawPath(
      dotPath,
      Paint()
        ..color = drawingEntity.lineConfig.lineColor.value
        ..strokeWidth = drawingEntity.lineConfig.lineWeight.value
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true,
    );
  }

  // 绘制高亮点
  void drawKeyPoints(Canvas canvas, Size size) {
    final mainRect = painter.mDrawRect;
    for (var i = 0; i < keyPoints.length; i++) {
      final point = keyPoints[i];
      if (drawingEntity.isActive) {
        if (isContains(point, mainRect)) {
          if (i == drawingEntity.dragIndex) {
            Paint linePaint = Paint()
              ..color = drawingEntity.lineConfig.lineColor.value
              ..strokeWidth = 0.6
              ..style = PaintingStyle.stroke
              ..isAntiAlias = true;
            // 交叉线
            painter.drawCrossLineWithConfig(
              canvas,
              size,
              point: point,
              showMagnet: painter.enableMagnet,
              lineXPaint: linePaint,
              lineYPaint: linePaint,
              circleRadius: 2.5,
              circlePaint: Paint()
                ..color = drawingEntity.lineConfig.lineColor.value,
              opacityCircleRadius: 3,
              opacityCirclePaint: Paint()
                ..color =
                    drawingEntity.lineConfig.lineColor.value.withOpacity(0.3),
            );
          } else {
            // 中心点
            canvas.drawCircle(point, circleRadius,
                Paint()..color = drawingEntity.lineConfig.lineColor.value);
            // 中心点虚点
            canvas.drawCircle(
                point,
                opacityCircleRadius,
                Paint()
                  ..color = drawingEntity.lineConfig.lineColor.value
                      .withOpacity(0.2));
          }
        }

        final entity = drawingEntity.points[i];
        final backgroundPaint = Paint()
          ..isAntiAlias = true
          ..strokeWidth = 0.5
          ..color = drawingEntity.lineConfig.lineColor.value;
        painter.drawCrossLineTextWithConfig(
          canvas,
          size,
          point: point,
          orangePrice: entity.value,
          orangeTime: entity.time,
          renderer: painter.mMainRenderer,
          textColor: painter.chartColors.crossTextColor,
          backgroundPaint: i == drawingEntity.dragIndex
              ? painter.selectPointPaint
              : backgroundPaint,
        );
      }
    }
  }
}
