import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/extension/let_ext.dart';

/// 五浪
class DrawingFiveWaveLineEntity extends DrawingEntity {
  /// 第二点
  ChartPointEntity? secondPoint;

  /// 第三点
  ChartPointEntity? thirdPoint;

  /// 第四点
  ChartPointEntity? fourthPoint;

  /// 第五点
  ChartPointEntity? fifthPoint;

  /// 第六点
  ChartPointEntity? sixthPoint;

  DrawingFiveWaveLineEntity({
    super.isActive,
    super.lineConfig,
    super.reservePoint,
    super.startPoint,
    this.secondPoint,
    this.thirdPoint,
    this.fourthPoint,
    this.fifthPoint,
    this.sixthPoint,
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
    data['fifthPoint'] = fifthPoint?.toJson();
    data['sixthPoint'] = sixthPoint?.toJson();
    return data;
  }

  DrawingFiveWaveLineEntity.fromJson(Map<String, dynamic> json) {
    isActive = json['isActive'];
    lineConfig = DrawingLineConfig.fromJson(json['lineConfig']);
    reservePoint = ChartPointEntity.fromJson(json['reservePoint']);
    startPoint = ChartPointEntity.fromJson(json['startPoint']);
    secondPoint = ChartPointEntity.fromJson(json['secondPoint']);
    thirdPoint = ChartPointEntity.fromJson(json['thirdPoint']);
    fourthPoint = ChartPointEntity.fromJson(json['fourthPoint']);
    fifthPoint = ChartPointEntity.fromJson(json['fifthPoint']);
    sixthPoint = ChartPointEntity.fromJson(json['sixthPoint']);
  }

  /// 点位总数
  int get totalPointNumbers => 6;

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
    if (fifthPoint != null) {
      n++;
    }
    if (sixthPoint != null) {
      n++;
    }
    return n;
  }

  @override
  DrawingLineStyle get style => DrawingLineStyle.fiveWaveLine;

  @override
  bool get drawArea => false;

  @override
  bool get isComplete =>
      startPoint != null &&
      secondPoint != null &&
      thirdPoint != null &&
      fourthPoint != null &&
      fifthPoint != null &&
      sixthPoint != null;

  @override
  List<ChartPointEntity> get points {
    final list = <ChartPointEntity>[];
    startPoint?.let((p0) => list.add(p0));
    secondPoint?.let((p0) => list.add(p0));
    thirdPoint?.let((p0) => list.add(p0));
    fourthPoint?.let((p0) => list.add(p0));
    fifthPoint?.let((p0) => list.add(p0));
    sixthPoint?.let((p0) => list.add(p0));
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
      } else if (fifthPoint == null) {
        fifthPoint = reserve;
      } else if (sixthPoint == null) {
        sixthPoint = reserve;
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
      case 4:
        fifthPoint = entity;
        break;
      case 5:
        sixthPoint = entity;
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
    final fifth = fifthPoint;
    if (fifth != null) {
      fifthPoint =
          ChartPointEntity(time: fifth.time + time, value: fifth.value - value);
    }
    final sixth = sixthPoint;
    if (sixth != null) {
      sixthPoint =
          ChartPointEntity(time: sixth.time + time, value: sixth.value - value);
    }
  }
}
