import 'dart:math';

import 'package:k_chart/extension/let_ext.dart';

import 'chart_point_entity.dart';
import 'drawing_entity.dart';
import 'drawing_enum.dart';

/// 平行线
class DrawingParallelLinesEntity extends DrawingEntity {
  /// 结束点
  ChartPointEntity? endPoint;

  /// 偏移点
  ChartPointEntity? offsetPoint;

  DrawingParallelLinesEntity({
    super.isActive,
    super.lineConfig,
    super.reservePoint,
    super.startPoint,
    this.endPoint,
    this.offsetPoint,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['style'] = style.name;
    data['isActive'] = isActive;
    data['lineConfig'] = lineConfig.toJson();
    data['reservePoint'] = reservePoint?.toJson();
    data['startPoint'] = startPoint?.toJson();
    data['endPoint'] = endPoint?.toJson();
    data['offsetPoint'] = offsetPoint?.toJson();
    return data;
  }

  DrawingParallelLinesEntity.fromJson(Map<String, dynamic> json) {
    isActive = json['isActive'];
    lineConfig = DrawingLineConfig.fromJson(json['lineConfig']);
    reservePoint = ChartPointEntity.fromJson(json['reservePoint']);
    startPoint = ChartPointEntity.fromJson(json['startPoint']);
    endPoint = ChartPointEntity.fromJson(json['endPoint']);
    offsetPoint = ChartPointEntity.fromJson(json['offsetPoint']);
  }

  /// 点位总数
  int get totalPointNumbers => 3;

  /// 当前点位数
  int get currentPointNumbers {
    int n = 0;
    if (startPoint != null) {
      n++;
    }
    if (endPoint != null) {
      n++;
    }
    if (offsetPoint != null) {
      n++;
    }
    return n;
  }

  @override
  DrawingLineStyle get style => DrawingLineStyle.parallelLines;

  @override
  bool get drawArea => true;

  @override
  bool get isComplete =>
      startPoint != null && endPoint != null && offsetPoint != null;

  @override
  List<ChartPointEntity> get points {
    final list = <ChartPointEntity>[];
    startPoint?.let((p0) => list.add(p0));
    endPoint?.let((p0) => list.add(p0));
    offsetPoint?.let((p0) => list.add(p0));
    return list;
  }

  @override
  void setNewPoint() {
    final reserve = reservePoint;
    if (reserve != null) {
      if (startPoint == null) {
        startPoint = reserve;
      } else if (endPoint == null) {
        endPoint = reserve;
      } else if (offsetPoint == null) {
        offsetPoint = reserve;
        reservePoint = null;
      }
    }
  }

  @override
  void updatePoint(int index, ChartPointEntity entity) {
    switch (index) {
      case 0:
        startPoint = entity;
        break;
      case 1:
        endPoint = entity;
        break;
      case 2:
        offsetPoint = entity;
        break;
      default:
        break;
    }

    final start = startPoint;
    final end = endPoint;
    final offset = offsetPoint;
    if (start != null && end != null && offset != null) {
      // 最后的偏移点要 timestamp 限制
      var newTime = offset.time;
      if (start.time > end.time) {
        newTime = max(min(start.time, newTime), end.time);
      } else {
        newTime = max(min(end.time, newTime), start.time);
      }
      offsetPoint = ChartPointEntity(
        time: newTime,
        value: offset.value,
      );
    }
  }

  @override
  void updateOffset(int time, double value) {
    final start = startPoint;
    if (start != null) {
      startPoint =
          ChartPointEntity(time: start.time + time, value: start.value - value);
    }
    final end = endPoint;
    if (end != null) {
      endPoint =
          ChartPointEntity(time: end.time + time, value: end.value - value);
    }
    final offset = offsetPoint;
    if (offset != null) {
      offsetPoint = ChartPointEntity(
          time: offset.time + time, value: offset.value - value);
    }
  }
}
