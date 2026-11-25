import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_prefs.dart';
import 'package:k_chart/drawing/drawing_entity.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXKlineDrawParamsState extends StateNotifier<MSXKlineDrawParams> {
  MSXKlineDrawParamsState(super.state);

  factory MSXKlineDrawParamsState.defaultState() {
    final defaultParams = MSXKlineDrawParams();
    return MSXKlineDrawParamsState(defaultParams);
  }

  /// 更新所有画线
  void updateDrawLines(Map<String, List<DrawingEntity>> drawingLines) {
    state = MSXKlineDrawParams(
      drawingLines: drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawPrefs.setDrawLines(drawingLines);
  }

  /// 更新画线配置
  void updateDrawingLineConfig(DrawingLineConfig drawingLineConfig) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawConfig().drawingLineConfig = drawingLineConfig;
  }

  /// 更新画线状态
  void updateDrawState(bool isDrawing) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawConfig().isDrawing = isDrawing;
  }

  /// 更新磁吸
  void updateEnableMagnet(bool enableMagnet) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawConfig().enableMagnet = enableMagnet;
  }

  /// 更新磁吸
  void updateEnableContinuous(bool enableContinuous) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawConfig().enableContinuous = enableContinuous;
  }

  /// 更新磁吸
  void updateIsHiddenDrawingLine(bool isHiddenDrawingLine) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: isHiddenDrawingLine,
      toolkitLastOffset: state.toolkitLastOffset,
    );
    MSXKlineDrawConfig().isHiddenDrawingLine = isHiddenDrawingLine;
  }

  /// 更新画图悬浮工具栏上次的位置
  void updateToolkitLastOffset(Offset toolkitLastOffset) {
    state = MSXKlineDrawParams(
      drawingLines: state.drawingLines,
      drawingLineConfig: state.drawingLineConfig,
      isDrawing: state.isDrawing,
      enableMagnet: state.enableMagnet,
      enableContinuous: state.enableContinuous,
      isHiddenDrawingLine: state.isHiddenDrawingLine,
      toolkitLastOffset: toolkitLastOffset,
    );
    MSXKlineDrawPrefs.setToolkitLastOffset(
      toolkitLastOffset,
    );
  }
}
