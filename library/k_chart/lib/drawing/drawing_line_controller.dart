import 'package:flutter/material.dart';

import 'index.dart';

class DrawingLineController extends ChangeNotifier {
  /// 是否画线
  bool isDrawing = false;

  /// 是否开启磁吸
  bool enableMagnet = false;

  /// 是否连续画线
  bool enableContinuous = false;

  /// 是否隐藏
  bool isHidden = false;

  /// 是否为改变绘制线类型事件
  bool isChangeDrawingStyleAction = false;

  /// 画线类型
  DrawingLineStyle? drawingLineStyle;

  /// 是否为更新所有画线事件
  bool isUpdateDrawingLinesAction = false;

  /// 所有的画线
  List<DrawingEntity> drawingLines = [];

  /// 是否为改变当前画线事件
  bool isChangeCurrentDrawingLineAction = false;

  /// 当前画线
  DrawingEntity? currentDrawingLine;

  /// 开始或退出画线
  void updateDrawingStatus(bool value) {
    isDrawing = value;
    notifyListeners();
  }

  /// 是否开启磁吸
  void updateEnableMagnet(bool value) {
    enableMagnet = value;
    notifyListeners();
  }

  /// 是否连续画线
  void updateEnableContinuous(bool value) {
    enableContinuous = value;
    notifyListeners();
  }

  /// 是否隐藏
  void updateHiddenStatus(bool value) {
    isHidden = value;
    notifyListeners();
  }

  /// 绘制类型变动
  void updateDrawingLineStyle(DrawingLineStyle? style, {bool isNotify = true}) {
    isChangeDrawingStyleAction = true;
    isUpdateDrawingLinesAction = false;
    isChangeCurrentDrawingLineAction = false;
    drawingLineStyle = style;
    if (isNotify) {
      notifyListeners();
    }
    isChangeDrawingStyleAction = false;
  }

  /// 更新所有画线
  void updateDrawingLines(List<DrawingEntity> lines, {bool isNotify = true}) {
    isChangeDrawingStyleAction = false;
    isUpdateDrawingLinesAction = true;
    isChangeCurrentDrawingLineAction = false;
    drawingLines = lines;
    if (isNotify) {
      notifyListeners();
    }
    isUpdateDrawingLinesAction = false;
  }

  /// 更新当前画线
  void updateCurrentDrawingLine(DrawingEntity? line, {bool isNotify = true}) {
    isChangeDrawingStyleAction = false;
    isUpdateDrawingLinesAction = false;
    isChangeCurrentDrawingLineAction = true;
    currentDrawingLine = line;
    if (isNotify) {
      notifyListeners();
    }
    isChangeCurrentDrawingLineAction = false;
  }
}

/// 当前画线控制器
class DrawingCurrentLineController extends ChangeNotifier {
  DrawingEntity? entity;

  /// 是否重画（外部指示）
  bool isRedraw = false;

  /// 是否删除（外部指示）
  bool isDelete = false;

  /// 是否更新（内部指示，点位更新）
  bool isUpdate = false;

  void updateCurrentLine(DrawingEntity? entity) {
    this.entity = entity;
    notifyListeners();
  }

  /// 重画
  void redraw() {
    isRedraw = true;
    isDelete = false;
    isUpdate = false;
    notifyListeners();
    isRedraw = false;
  }

  void delete() {
    isRedraw = false;
    isDelete = true;
    isUpdate = false;
    notifyListeners();
    isDelete = false;
  }

  void update() {
    isRedraw = false;
    isDelete = false;
    isUpdate = true;
    notifyListeners();
    isUpdate = false;
  }
}
