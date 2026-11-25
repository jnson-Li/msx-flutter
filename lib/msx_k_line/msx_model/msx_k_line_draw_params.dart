import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:k_chart/flutter_k_chart.dart';

class MSXKlineDrawParams {
  MSXKlineDrawParams({
    this.drawingLines = const <String, List<DrawingEntity>>{},
    this.drawingLineConfig = const DrawingLineConfig(),
    this.isDrawing = false,
    this.enableMagnet = false,
    this.enableContinuous = false,
    this.isHiddenDrawingLine = false,
    this.toolkitLastOffset,
  });

  /// 所有的画线
  Map<String, List<DrawingEntity>> drawingLines;

  /// 画线配置
  DrawingLineConfig drawingLineConfig;

  /// 是否画线
  bool isDrawing;

  /// 是否开启磁吸
  bool enableMagnet;

  /// 是否连续画线
  bool enableContinuous;

  /// 是否隐藏画线
  bool isHiddenDrawingLine;

  /// 画图悬浮工具栏上次的位置
  Offset? toolkitLastOffset;
}

class MSXKlineDrawConfig {
  MSXKlineDrawConfig._createSingleton();

  static final MSXKlineDrawConfig _singleton = MSXKlineDrawConfig._createSingleton();

  factory MSXKlineDrawConfig() => _singleton;

  /// 画线配置
  DrawingLineConfig drawingLineConfig = const DrawingLineConfig();

  /// 是否画线
  bool isDrawing = false;

  /// 是否开启磁吸
  bool enableMagnet = false;

  /// 是否连续画线
  bool enableContinuous = false;

  /// 是否隐藏画线
  bool isHiddenDrawingLine = false;
}
