import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show Color, TextStyle, Rect, Canvas, Size, CustomPainter;
import 'package:k_chart/drawing/index.dart';
import 'package:k_chart/utils/date_format_util.dart';

import '../chart_style.dart' show ChartStyle;
import '../entity/index.dart';
import '../k_chart_widget.dart';

export 'package:flutter/material.dart'
    show Color, required, TextStyle, Rect, Canvas, Size, CustomPainter;

abstract class BaseChartPainter extends CustomPainter {
  // 最大可滑动距离
  static double maxScrollX = 0.0;

  double mTopPadding = 30.0, mBottomPadding = 20.0, mChildPadding = 12.0;
  int mGridRows = 4, mGridColumns = 4;
  int mStartIndex = 0, mStopIndex = 0;

  List<KLineEntity>? datas;

  bool isTapShowInfoDialog;
  double scaleX = 1.0, scrollX = 0.0, selectX;

  /// 选中 K 线的时间戳。非空时绘制阶段按时间重新定位选中位置，
  /// 保证新增 K 线或数据刷新后仍然选中同一根 K 线，而不是停留在原像素位置。
  int? selectedTime;

  /// 选中的 K 线已不在当前数据或可视区内，此时不绘制十字光标，也不回退到其他 K 线。
  bool selectionOutOfView = false;
  bool isLongPress = false;
  bool isOnTap;
  bool isLine;

  // 需要展示副图的的指标
  List<SecondaryState> secondaryCharts;

  // 需要展示主图的的指标
  List<MainState> mainCharts;

  // 主图高度
  late double mainChartHeight;

  // 单个副图高度
  final double singleSecondaryChartHeight;

  //3块区域大小与位置
  // 主图的大小和位置
  late Rect mMainRect;

  // 所有副图的大小和位置
  late Rect? mAllSecondaryReact;

  Map<SecondaryState, Rect> mSecondaryReacts = {};

  //  主图高度 单个副图的高度 图的宽度
  late double mWidth;

  // 主图当前屏幕的最大值最小值
  double mMainMaxValue = double.minPositive, mMainMinValue = double.maxFinite;

  // 副图当前屏幕的最大值最小值
  Map<SecondaryState, Pair<double, double>> mSecondaryMaxMin = {};

  double mTranslateX = double.minPositive;
  int mMainMaxIndex = 0, mMainMinIndex = 0;
  double mMainHighMaxValue = double.minPositive,
      mMainLowMinValue = double.maxFinite;
  int mItemCount = 0;
  double mDataLen = 0.0; //数据占屏幕总长度
  final ChartStyle chartStyle;
  late double mPointWidth;
  List<String> mFormats = [yyyy, '-', mm, '-', dd, ' ', HH, ':', nn]; //格式化时间
  // 默认滚动的开始距离
  double xFrontPadding;

  // 默认滚动到最后的距离
  late double xEndPadding;

  /// draw 上 padding
  double mDrawTopPadding = 20.0;

  /// draw 的 rect (基于 mMainRect)
  late Rect mDrawRect;

  /// 是否画线
  bool isDrawing;

  /// 是否磁吸
  bool enableMagnet;

  /// 是否隐藏画线
  bool isHiddenDrawingLine;

  /// 自定义线模型
  List<DrawingEntity>? customLines;
  List<BaseDrawingRenderer>? customLineRenderers;

  BaseChartPainter(
    this.chartStyle, {
    this.datas,
    required this.scaleX,
    required this.secondaryCharts,
    required this.mainCharts,
    required this.scrollX,
    required this.isLongPress,
    required this.selectX,
    this.selectedTime,
    required this.xFrontPadding,
    required this.singleSecondaryChartHeight,
    this.isOnTap = false,
    this.isTapShowInfoDialog = false,
    this.isLine = false,
    this.isDrawing = false,
    this.enableMagnet = false,
    this.isHiddenDrawingLine = false,
    this.customLines,
  }) {
    mItemCount = datas?.length ?? 0;
    mPointWidth = this.chartStyle.mainChartStyle.pointWidth * scaleX;
    mTopPadding = this.chartStyle.mainChartStyle.topPadding;
    mBottomPadding = this.chartStyle.mainChartStyle.bottomPadding;
    mDrawTopPadding = this.chartStyle.mainChartStyle.drawTopPadding;
    mChildPadding = this.chartStyle.secondaryChartStyle.childPadding;
    mGridRows = this.chartStyle.gridRows;
    mGridColumns = this.chartStyle.gridColumns;
    mDataLen = mItemCount * mPointWidth;
    initFormats();
  }

  void initFormats() {
    mFormats = this.chartStyle.dateTimeFormat;
    return;
  
    if (mItemCount < 2) {
      mFormats = [yyyy, '-', mm, '-', dd, ' ', HH, ':', nn];
      return;
    }

    int firstTime = datas!.first.time ?? 0;
    int secondTime = datas![1].time ?? 0;
    int time = secondTime - firstTime;
    time ~/= 1000;
    //月线
    if (time >= 24 * 60 * 60 * 28)
      mFormats = [yy, '-', mm];
    //日线等
    else if (time >= 24 * 60 * 60)
      mFormats = [yy, '-', mm, '-', dd];
    //小时线等
    else
      mFormats = [mm, '-', dd, ' ', HH, ':', nn];
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 计算整体 chart 的大小
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, size.height));

    mWidth = size.width;
    // 计算主图 成交量图 指标图高度
    xEndPadding = mWidth / 2;

    initRect(size);

    calculateValue();
    resolveSelectedTime();
    initChartRenderer();

    canvas.save();
    canvas.scale(1, 1);
    drawBg(canvas, size);
    drawGrid(canvas);
    if (datas != null && datas!.isNotEmpty) {
      //画图
      drawChart(canvas, size);
      //画纵向文字
      drawVerticalText(canvas);
      //画日期
      drawDate(canvas, size);
      //画文字
      drawText(canvas, datas!.last, 5);
      //画最大和最小
      drawMaxAndMin(canvas);
      //画当前价格
      drawNowPrice(canvas);

      if (!isDrawing && isTapShowInfoDialog) {
        if (selectionOutOfView) {
          // 选中的 K 线已不在可视区，隐藏浮窗而不是跳到其他 K 线。
          hideInfoWindow();
        } else {
          // 画十字星文字
          drawCrossLine(canvas, size);
          drawCrossLineText(canvas, size);
        }
      }

      drawOrders(canvas);

      /// 绘制自定义线
      drawCustomLines(canvas, size);
    }
    canvas.restore();
  }

  void initChartRenderer();

  /// 选中的 K 线不在可视区时隐藏数据浮窗。
  void hideInfoWindow();

  //画背景
  void drawBg(Canvas canvas, Size size);

  //画网格
  void drawGrid(canvas);

  //画图表
  void drawChart(Canvas canvas, Size size);

  //画右边值
  void drawVerticalText(canvas);

  //画时间
  void drawDate(Canvas canvas, Size size);

  //画值
  void drawText(Canvas canvas, KLineEntity data, double x);

  //绘制订单信息
  void drawOrders(Canvas canvas);

  //画最大最小值
  void drawMaxAndMin(Canvas canvas);

  //画当前价格
  void drawNowPrice(Canvas canvas);

  /// 获取当前价格文本宽度
  double? getNowPriceWidth();

  //画交叉线
  void drawCrossLine(Canvas canvas, Size size);

  //交叉线值
  void drawCrossLineText(Canvas canvas, Size size);

  // 画自定义线
  void drawCustomLines(Canvas canvas, Size size);

  void initRect(Size size) {
    final secondChartLength = secondaryCharts.length;
    double secondaryHeight = secondChartLength * singleSecondaryChartHeight;
    final mDisplayHeight = size.height - mTopPadding - mBottomPadding;
    mainChartHeight = mDisplayHeight - secondaryHeight;
    mMainRect =
        Rect.fromLTRB(0, mTopPadding, mWidth, mTopPadding + mainChartHeight);
    mDrawRect = Rect.fromLTRB(
        0, mDrawTopPadding, mWidth, mTopPadding + mainChartHeight);
    _initSecondaryReact(secondaryHeight);
  }

  void _initSecondaryReact(double secondaryHeight) {
    mAllSecondaryReact = Rect.fromLTRB(0, mMainRect.bottom, mWidth,
        mMainRect.bottom + secondaryHeight - mBottomPadding);
    var currentSecondTop = mAllSecondaryReact!.top;
    if (secondaryHeight > 0) {
      for (var type in secondaryCharts) {
        final rect = Rect.fromLTWH(mAllSecondaryReact!.left, currentSecondTop,
            mWidth, singleSecondaryChartHeight);
        mSecondaryReacts[type] = rect;
        currentSecondTop = rect.bottom;
      }
    } else {
      mSecondaryReacts = {};
    }
  }

  /// 计算绘制的开始和结束位置
  calculateValue() {
    if (datas == null) return;
    if (datas!.isEmpty) return;
    // 计算最大滑动距离 k线宽度+ 右边预留位置 + 左边预留位置-屏幕宽度
    maxScrollX = (mDataLen + xFrontPadding + xEndPadding - mWidth) / scaleX;
    setTranslateXFromScrollX(scrollX);
    mStartIndex = indexOfTranslateX(xToTranslateX(0));
    mStopIndex = indexOfTranslateX(xToTranslateX(mWidth));
    // 找出当前屏幕需要显示的数据纵坐标最大值和最小值
    for (int i = mStartIndex; i <= mStopIndex; i++) {
      var item = datas![i];
      final itemMaxMin = getMainMaxMinValue(item, i);
      for (var chartType in secondaryCharts) {
        var maxMin = mSecondaryMaxMin[chartType] ??
            Pair(double.minPositive, double.maxFinite);
        final itemSecondaryMaxMin =
            getSingleSecondaryChartMaxMinValue(chartType, item, i);
        maxMin.first = max(maxMin.first, itemSecondaryMaxMin.first);
        maxMin.second = min(maxMin.second, itemSecondaryMaxMin.second);
        mSecondaryMaxMin[chartType] = maxMin;
      }
    }
  }

  Pair<double, double> getSingleSecondaryChartMaxMinValue(
      SecondaryState chartType, KLineEntity item, int i);

  Pair<double, double> getMainMaxMinValue(KLineEntity item, int i);

  double xToTranslateX(double x) => -mTranslateX + x;

  int indexOfTranslateX(double translateX) =>
      _indexOfTranslateX(translateX, 0, mItemCount - 1);

  ///二分查找当前值的index
  int _indexOfTranslateX(double translateX, int start, int end) {
    if (end == start || end == -1) {
      return start;
    }
    if (end - start == 1) {
      double startValue = getTranslateX(start);
      double endValue = getTranslateX(end);
      return (translateX - startValue).abs() < (translateX - endValue).abs()
          ? start
          : end;
    }
    int mid = start + (end - start) ~/ 2;
    double midValue = getTranslateX(mid);
    if (translateX < midValue) {
      return _indexOfTranslateX(translateX, start, mid);
    } else if (translateX > midValue) {
      return _indexOfTranslateX(translateX, mid, end);
    } else {
      return mid;
    }
  }

  /// 按选中时间重新计算选中 x 坐标。必须在 [calculateValue] 之后调用，
  /// 因为需要当前的平移量和可视区间。
  void resolveSelectedTime() {
    selectionOutOfView = false;
    final time = selectedTime;
    if (time == null) return;
    final list = datas;
    final index = (list == null || list.isEmpty) ? null : _indexOfTime(list, time);
    if (index == null || index < mStartIndex || index > mStopIndex) {
      selectionOutOfView = true;
      return;
    }
    selectX = translateXtoX(getTranslateX(index));
  }

  /// 在按时间升序的数据中二分查找指定时间的 K 线，找不到返回 null。
  int? _indexOfTime(List<KLineEntity> list, int time) {
    var low = 0;
    var high = list.length - 1;
    while (low <= high) {
      final mid = low + (high - low) ~/ 2;
      final midTime = list[mid].time;
      if (midTime == null) return null;
      if (midTime == time) return mid;
      if (midTime < time) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return null;
  }

  /// 当前选中位置是否落在 K 线上。已按时间解析出选中 K 线时必然命中；
  /// 首尾 K 线的中心正好在 [xPointIsInCandleChart] 的开区间边界上，不能用它再判断一次。
  bool get selectionIsInCandle =>
      (selectedTime != null && !selectionOutOfView) ||
      xPointIsInCandleChart(selectX);

  // 判断 x 的位置是否有蜡烛图
  bool xPointIsInCandleChart(double x) {
    if (datas == null || datas!.isEmpty) return false;

    final startX = getTranslateX(0);
    final endX;
    if (datas!.length == 1) {
      endX = getTranslateX(1);
    } else {
      endX = getTranslateX(datas!.length - 1);
    }
    final transX = xToTranslateX(x);
    return transX > startX && transX < endX;
  }

  ///根据索引索取x坐标
  ///+ mPointWidth / 2防止第一根和最后一根k线显示不���
  ///@param position 索引值
  double getTranslateX(int position) =>
      position * mPointWidth + mPointWidth / 2;

  KLineEntity getItem(int position) {
    return datas![position];
  }

  ///scrollX 转换为 TranslateX
  void setTranslateXFromScrollX(double scrollX) =>
      mTranslateX = scrollX * scaleX + getMinTranslateX();

  ///获取平移的最小值
  double getMinTranslateX() {
    var x = -mDataLen + mWidth - mPointWidth / 2 - xFrontPadding;
    return x >= 0 ? 0.0 : x;
  }

  ///计算长按后x的值，转换为index
  int calculateSelectedX(double selectX) {
    int mSelectedIndex = indexOfTranslateX(xToTranslateX(selectX));
    if (mSelectedIndex < mStartIndex) {
      mSelectedIndex = mStartIndex;
    }
    if (mSelectedIndex > mStopIndex) {
      mSelectedIndex = mStopIndex;
    }
    return mSelectedIndex;
  }

  ///计算长按后x的值，转换为index，如果没有的话返回 null
  int? calculateSelectedXHasPosition(double selectX) {
    int mSelectedIndex = indexOfTranslateX(xToTranslateX(selectX));
    if (mSelectedIndex < mStartIndex) {
      return null;
    }
    if (mSelectedIndex > mStopIndex) {
      return null;
    }
    return mSelectedIndex;
  }

  ///translateX转化为view中的x
  double translateXtoX(double translateX) => (translateX + mTranslateX);

  TextStyle getTextStyle(Color color) {
    return chartStyle.mainChartStyle.defaultTextStyle.copyWith(color: color);
  }

  @override
  bool shouldRepaint(BaseChartPainter oldDelegate) {
    return true;
  }
}
