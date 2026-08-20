import 'package:k_chart/drawing/index.dart';

/// 画线配置
class DrawingLineConfig {
  /// 线条颜色
  final LineColor lineColor;

  /// 线条粗细
  final LineWeight lineWeight;

  /// 虚线类型
  final DotStyle lineDotStyle;

  /// 区域色
  final LineAreaColor areaColor;

  /// 是否锁定
  final bool isLock;

  const DrawingLineConfig({
    this.lineColor = LineColor.orange,
    this.lineWeight = LineWeight.regular,
    this.lineDotStyle = DotStyle.none,
    this.areaColor = LineAreaColor.orange,
    this.isLock = false,
  });

  DrawingLineConfig copyWith({
    LineColor? lineColor,
    LineWeight? lineWeight,
    DotStyle? lineDotStyle,
    LineAreaColor? areaColor,
    bool? isLock,
  }) {
    return DrawingLineConfig(
      lineColor: lineColor ?? this.lineColor,
      lineWeight: lineWeight ?? this.lineWeight,
      lineDotStyle: lineDotStyle ?? this.lineDotStyle,
      areaColor: areaColor ?? this.areaColor,
      isLock: isLock ?? this.isLock,
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['lineColor'] = lineColor.toJson();
    data['lineWeight'] = lineWeight.toJson();
    data['lineDotStyle'] = lineDotStyle.toJson();
    data['areaColor'] = areaColor.toJson();
    data['isLock'] = isLock;
    return data;
  }

  static DrawingLineConfig fromJson(Map<String, dynamic> json) {
    return DrawingLineConfig(
      lineColor: LineColor.fromJson(json['lineColor']),
      lineWeight: LineWeight.fromJson(json['lineWeight']),
      lineDotStyle: DotStyle.fromJson(json['lineDotStyle']),
      areaColor: LineAreaColor.fromJson(json['areaColor']),
      isLock: json['isLock'],
    );
  }
}

abstract class DrawingEntity {
  /// 是否活跃
  bool isActive;

  /// 配置
  DrawingLineConfig lineConfig;

  /// 预备点
  ChartPointEntity? reservePoint;

  /// 开始点
  ChartPointEntity? startPoint;

  DrawingEntity({
    this.isActive = true,
    this.lineConfig = const DrawingLineConfig(),
    this.reservePoint,
    this.startPoint,
  });

  Map<String, dynamic> toJson();

  /// 点位总数
  int get totalPointNumbers;

  /// 当前点位数
  int get currentPointNumbers;

  /// 画线类型
  DrawingLineStyle get style;

  /// 是否绘制区块
  bool get drawArea;

  /// 拖动点的下标
  int? dragIndex;

  factory DrawingEntity.build(
    DrawingLineStyle style, {
    required ChartPointEntity reservePoint,
    required DrawingLineConfig lineConfig,
  }) {
    switch (style) {
      case DrawingLineStyle.trendLine:
        return DrawingTrendLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.extendedTrendLine:
        return DrawingExtendedTrendLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.ray:
        return DrawingRayEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.horizontalStraightLine:
        return DrawingHorizontalStraightLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.horizontalLineSegment:
        return DrawingHorizontalLineSegmentEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.verticalLineSegment:
        return DrawingVerticalLineSegmentEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.parallelLines:
        return DrawingParallelLinesEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.priceLine:
        return DrawingPriceLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.threeWaveLine:
        return DrawingThreeWaveLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.fiveWaveLine:
        return DrawingFiveWaveLineEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.rectangle:
        return DrawingRectangleEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
      case DrawingLineStyle.fibonacciRetracement:
        return DrawingFibonacciRetracementEntity(
            reservePoint: reservePoint, lineConfig: lineConfig);
    }
  }

  static DrawingEntity fromJson(Map<String, dynamic> json) {
    final style = DrawingLineStyle.values
        .firstWhere((element) => element.name == json['style']);
    switch (style) {
      case DrawingLineStyle.trendLine:
        return DrawingTrendLineEntity.fromJson(json);
      case DrawingLineStyle.extendedTrendLine:
        return DrawingExtendedTrendLineEntity.fromJson(json);
      case DrawingLineStyle.ray:
        return DrawingRayEntity.fromJson(json);
      case DrawingLineStyle.horizontalStraightLine:
        return DrawingHorizontalStraightLineEntity.fromJson(json);
      case DrawingLineStyle.horizontalLineSegment:
        return DrawingHorizontalLineSegmentEntity.fromJson(json);
      case DrawingLineStyle.verticalLineSegment:
        return DrawingVerticalLineSegmentEntity.fromJson(json);
      case DrawingLineStyle.parallelLines:
        return DrawingParallelLinesEntity.fromJson(json);
      case DrawingLineStyle.priceLine:
        return DrawingPriceLineEntity.fromJson(json);
      case DrawingLineStyle.threeWaveLine:
        return DrawingThreeWaveLineEntity.fromJson(json);
      case DrawingLineStyle.fiveWaveLine:
        return DrawingFiveWaveLineEntity.fromJson(json);
      case DrawingLineStyle.rectangle:
        return DrawingRectangleEntity.fromJson(json);
      case DrawingLineStyle.fibonacciRetracement:
        return DrawingFibonacciRetracementEntity.fromJson(json);
    }
  }

  /// 是否完成
  bool get isComplete;

  /// 所有点位
  List<ChartPointEntity> get points;

  /// 设置新点位
  void setNewPoint();

  /// 更新指定点的位置
  void updatePoint(int index, ChartPointEntity entity);

  /// 更新偏移量
  void updateOffset(int time, double value);
}
