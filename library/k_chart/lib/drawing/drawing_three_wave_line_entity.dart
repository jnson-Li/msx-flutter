import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/extension/let_ext.dart';

/// 三浪
class DrawingThreeWaveLineEntity extends DrawingEntity {
  /// 第二点
  ChartPointEntity? secondPoint;

  /// 第三点
  ChartPointEntity? thirdPoint;

  /// 第四点
  ChartPointEntity? fourthPoint;

  DrawingThreeWaveLineEntity({
    super.isActive,
    super.lineConfig,
    super.reservePoint,
    super.startPoint,
    this.secondPoint,
    this.thirdPoint,
    this.fourthPoint,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['style'] = style.name;
    data['isActive'] = isActive;
    data['lineConfig'] = lineConfig.toJson();
    data['reservePoint'] = reservePoint?.toJson();
    data['startPoint'] = startPoint?.toJson();
    data['secondPoint'] = secondPoint?.toJson();
    data['thirdPoint'] = thirdPoint?.toJson();
    data['fourthPoint'] = fourthPoint?.toJson();
    return data;
  }

  DrawingThreeWaveLineEntity.fromJson(Map<String, dynamic> json) {
    isActive = json['isActive'];
    lineConfig = DrawingLineConfig.fromJson(json['lineConfig']);
    reservePoint = ChartPointEntity.fromJson(json['reservePoint']);
    startPoint = ChartPointEntity.fromJson(json['startPoint']);
    secondPoint = ChartPointEntity.fromJson(json['secondPoint']);
    thirdPoint = ChartPointEntity.fromJson(json['thirdPoint']);
    fourthPoint = ChartPointEntity.fromJson(json['fourthPoint']);
  }

  /// 点位总数
  int get totalPointNumbers => 4;

  /// 当前点位数
  int get currentPointNumbers {
    int n = 0;
    if (startPoint != null) {
      n++;
    }
    if (secondPoint != null) {
      n++;
    }
    if (thirdPoint != null) {
      n++;
    }
    if (fourthPoint != null) {
      n++;
    }
    return n;
  }

  @override
  DrawingLineStyle get style => DrawingLineStyle.threeWaveLine;

  @override
  bool get drawArea => false;

  @override
  bool get isComplete =>
      startPoint != null &&
      secondPoint != null &&
      thirdPoint != null &&
      fourthPoint != null;

  @override
  List<ChartPointEntity> get points {
    final list = <ChartPointEntity>[];
    startPoint?.let((p0) => list.add(p0));
    secondPoint?.let((p0) => list.add(p0));
    thirdPoint?.let((p0) => list.add(p0));
    fourthPoint?.let((p0) => list.add(p0));
    return list;
  }

  @override
  void setNewPoint() {
    final reserve = reservePoint;
    if (reserve != null) {
      if (startPoint == null) {
        startPoint = reserve;
      } else if (secondPoint == null) {
        secondPoint = reserve;
      } else if (thirdPoint == null) {
        thirdPoint = reserve;
      } else if (fourthPoint == null) {
        fourthPoint = reserve;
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
        secondPoint = entity;
        break;
      case 2:
        thirdPoint = entity;
        break;
      case 3:
        fourthPoint = entity;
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
    final second = secondPoint;
    if (second != null) {
      secondPoint = ChartPointEntity(
          time: second.time + time, value: second.value - value);
    }
    final third = thirdPoint;
    if (third != null) {
      thirdPoint =
          ChartPointEntity(time: third.time + time, value: third.value - value);
    }
    final fourth = fourthPoint;
    if (fourth != null) {
      fourthPoint = ChartPointEntity(
          time: fourth.time + time, value: fourth.value - value);
    }
  }
}
