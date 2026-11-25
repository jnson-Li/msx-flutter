import 'dart:convert';
import 'dart:ui';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_params.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:k_chart/flutter_k_chart.dart';


class MSXKlineDrawPrefs {
  static const _drawLinesKey = 'klineDrawLinesKey';
  static const _toolkitLastOffsetKey = 'klineDrawToolkitLastOffsetKey';

  static Future<MSXKlineDrawParams> getAwaitSP() async {
    final drawingLines = await getDrawLines();
    final toolkitLastOffset = await getToolkitLastOffset();
    final data = MSXKlineDrawParams(
      drawingLines: drawingLines,
      drawingLineConfig: MSXKlineDrawConfig().drawingLineConfig,
      isDrawing: MSXKlineDrawConfig().isDrawing,
      enableMagnet: MSXKlineDrawConfig().enableMagnet,
      enableContinuous: MSXKlineDrawConfig().enableContinuous,
      isHiddenDrawingLine: MSXKlineDrawConfig().isHiddenDrawingLine,
      toolkitLastOffset: toolkitLastOffset,
    );
    return data;
  }

  /// 设置所有画线
  static void setDrawLines(Map<String, List<DrawingEntity>> lines) async {

    final jsonString = json.encode(lines);
    MSXMMKVUtil.setString(_drawLinesKey, jsonString);
  }

  /// 获取所有画线
  static Future<Map<String, List<DrawingEntity>>> getDrawLines() async {

    final jsonString = MSXMMKVUtil.getString(_drawLinesKey);
    if (jsonString != null) {
      final data = json.decode(jsonString);
      if (data is Map<String, dynamic>) {
        final newData = <String, List<DrawingEntity>>{};
        for (var key in data.keys) {
          final list = data[key];
          if (list is List) {
            final newList = <DrawingEntity>[];
            for (var json in list) {
              if (json is Map<String, dynamic>) {
                newList.add(DrawingEntity.fromJson(json));
              }
            }
            newData[key] = newList;
          }
        }
        return newData;
      }
    }
    return <String, List<DrawingEntity>>{};
  }

  /// 设置画图悬浮工具栏上次的位置
  static void setToolkitLastOffset(Offset offset) async {

    MSXMMKVUtil.setStringList(_toolkitLastOffsetKey,
        [offset.dx.toString(), offset.dy.toString()]);
  }

  /// 获取画图悬浮工具栏上次的位置
  static Future<Offset?> getToolkitLastOffset() async {

    final stringList = MSXMMKVUtil.getStringList(_toolkitLastOffsetKey);
    if (stringList != null && stringList.length == 2) {
      return Offset(stringList.first.toDouble(), stringList.last.toDouble());
    }
    return null;
  }
}
