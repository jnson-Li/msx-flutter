import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/extension/let_ext.dart';

/// 水平直线
class DrawingHorizontalStraightLineEntity extends DrawingEntity {
  DrawingHorizontalStraightLineEntity({
    super.isActive,
    super.lineConfig,
    super.reservePoint,
    super.startPoint,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['style'] = style.name;
    data['isActive'] = isActive;
    data['lineConfig'] = lineConfig.toJson();
    data['reservePoint'] = reservePoint?.toJson();
    data['startPoint'] = startPoint?.toJson();
    return data;
  }

  DrawingHorizontalStraightLineEntity.fromJson(Map<String, dynamic> json) {
    isActive = json['isActive'];
    lineConfig = DrawingLineConfig.fromJson(json['lineConfig']);
    reservePoint = ChartPointEntity.fromJson(json['reservePoint']);
    startPoint = ChartPointEntity.fromJson(json['startPoint']);
  }

  /// 点位总数
  int get totalPointNumbers => 1;

  /// 当前点位数
  int get currentPointNumbers {
    int n = 0;
    if (startPoint != null) {
      n++;
    }
    return n;
  }

  @override
  DrawingLineStyle get style => DrawingLineStyle.horizontalStraightLine;

  @override
  bool get drawArea => false;

  @override
  bool get isComplete => startPoint != null;

  @override
  List<ChartPointEntity> get points {
    final list = <ChartPointEntity>[];
    startPoint?.let((p0) => list.add(p0));
    return list;
  }

  @override
  void setNewPoint() {
    final reserve = reservePoint;
    if (reserve != null) {
      if (startPoint == null) {
        startPoint = reserve;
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
  }
}
