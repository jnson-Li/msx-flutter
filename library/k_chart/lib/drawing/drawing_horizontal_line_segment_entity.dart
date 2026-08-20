import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/extension/let_ext.dart';

/// 水平线段
class DrawingHorizontalLineSegmentEntity extends DrawingEntity {
  /// 结束点
  ChartPointEntity? endPoint;

  DrawingHorizontalLineSegmentEntity({
    super.isActive,
    super.lineConfig,
    super.reservePoint,
    super.startPoint,
    this.endPoint,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['style'] = style.name;
    data['isActive'] = isActive;
    data['lineConfig'] = lineConfig.toJson();
    data['reservePoint'] = reservePoint?.toJson();
    data['startPoint'] = startPoint?.toJson();
    data['endPoint'] = endPoint?.toJson();
    return data;
  }

  DrawingHorizontalLineSegmentEntity.fromJson(Map<String, dynamic> json) {
    isActive = json['isActive'];
    lineConfig = DrawingLineConfig.fromJson(json['lineConfig']);
    reservePoint = ChartPointEntity.fromJson(json['reservePoint']);
    startPoint = ChartPointEntity.fromJson(json['startPoint']);
    endPoint = ChartPointEntity.fromJson(json['endPoint']);
  }

  /// 点位总数
  int get totalPointNumbers => 2;

  /// 当前点位数
  int get currentPointNumbers {
    int n = 0;
    if (startPoint != null) {
      n++;
    }
    if (endPoint != null) {
      n++;
    }
    return n;
  }

  @override
  DrawingLineStyle get style => DrawingLineStyle.horizontalLineSegment;

  @override
  bool get drawArea => false;

  @override
  bool get isComplete => startPoint != null && endPoint != null;

  @override
  List<ChartPointEntity> get points {
    final list = <ChartPointEntity>[];
    startPoint?.let((p0) => list.add(p0));
    endPoint?.let((p0) => list.add(p0));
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
        reservePoint = null;
      }
    }
  }

  @override
  void updatePoint(int index, ChartPointEntity entity) {
    switch (index) {
      case 0:
        startPoint = entity;
        endPoint = ChartPointEntity(
            time: endPoint?.time ?? entity.time, value: entity.value);
        break;
      case 1:
        startPoint = ChartPointEntity(
            time: startPoint?.time ?? entity.time, value: entity.value);
        endPoint = entity;
        break;
      default:
        break;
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
  }
}
