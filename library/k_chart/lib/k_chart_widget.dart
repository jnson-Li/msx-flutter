import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:k_chart/utils/gesture_x_detector.dart';

import 'k_chart_gesture.dart';

enum MainState { MA, EMA, BOLL, SAR }

enum SecondaryState { VOL, MACD, KDJ, RSI, WR, OBV, StochRSI }

class TimeFormat {
  static const List<String> YEAR_MONTH_DAY = [yyyy, '-', mm, '-', dd];
  static const List<String> YEAR_MONTH_DAY_WITH_HOUR = [
    yyyy,
    '-',
    mm,
    '-',
    dd,
    ' ',
    HH,
    ':',
    nn
  ];
  static const List<String> MONTH_DAY_WITH_HOUR = [
    mm,
    '-',
    dd,
    ' ',
    HH,
    ':',
    nn
  ];
}

typedef I18nNumFormat = String Function(num number);

typedef I18nFixedNumberFormat = String Function(num number, int fixedPrecision);

class KChartWidget extends StatefulWidget {
  KChartWidget(
    this.datas, {
    this.xFrontPadding = 300,
    this.onSecondaryTap,
    this.isLine = false,
    this.isTapShowInfoDialog = true,
    this.showInfoDialog = true,
    this.materialInfoDialog = true,
    this.onLoadMore,
    this.flingTime = 600,
    this.flingRatio = 0.5,
    this.flingCurve = Curves.decelerate,
    this.mainChartHeight,
    this.totalHeight,
    this.currentOrders,
    this.historyOrders,
    this.currentPositions,
    required this.chartStyle,
    required this.chartColors,
    this.candleType = CandleType.Default,
    this.supportZoomToLine = true,
    required this.mainCharts,
    required this.secondaryCharts,
    required this.fixedNumFormat,
    this.percentNumFormat,
    required this.priceNumFormat,
    required this.translation,
    this.logo,
    this.loadingWidget,
    this.buyer1stPrice,
    this.seller1stPrice,
    this.timePeriodMilliseconds,
    this.onCrossLinePriceChange,
    required this.singleSecondaryChartHeight,
    this.drawingLineController,
    this.currentLineController,
    this.drawingLineConfig,
    this.useRawGesture = true,
    this.showYear = false,
  }) {
    assert(!(mainChartHeight != null && totalHeight != null),
        "mainChartHeight 和 totalHeight 只能设置一个");
  }

  //历史买卖订单
  final List<HistoryOrderEntity>? historyOrders;

  // 当前委托订单
  final List<CurrentOrderEntity>? currentOrders;

  // 当前持仓以及浮盈
  final List<PositionEntity>? currentPositions;

  // 买一最新成交价 不传则不显示
  final double? buyer1stPrice;

  // 卖一最新成交价 不传则不显示
  final double? seller1stPrice;
  final Widget? logo;
  final Widget? loadingWidget;

  // 需要展示副图的的指标
  final List<SecondaryState> secondaryCharts;

  // 需要展示主图的的指标
  final List<MainState> mainCharts;

  //价格数字格式化问题
  final I18nNumFormat priceNumFormat;

  //自定义小数 数字格式化问题
  final I18nFixedNumberFormat fixedNumFormat;

  /// 浮窗涨跌幅单独格式化；未指定时沿用原固定精度格式。
  final I18nNumFormat? percentNumFormat;
  final CandleType candleType;
  final int flingTime;
  final double flingRatio;
  final Curve flingCurve;
  final bool isLine;
  final ChartColors chartColors;
  final ChartStyle chartStyle;
  final double xFrontPadding;
  final List<KLineEntity>? datas;
  final Function()? onSecondaryTap;
  final bool isTapShowInfoDialog; //是否开启单击显示详情数据
  final bool showInfoDialog;
  final bool materialInfoDialog; // Material风格的信息弹窗
  final ChartTranslations translation;

  // 单个副图高度
  final double singleSecondaryChartHeight;

  // 主图+副图的高度  totalHeight 和 mainChartHeight只能二选一
  final double? totalHeight;

  // 固定主图高度
  final double? mainChartHeight;

  // 是否支持缩小到一定程度变为趋势线
  final bool supportZoomToLine;

  // K线周期 毫秒值 例如 1分钟 = 60*1000 ms
  final int? timePeriodMilliseconds;
  // 根据所选不同周期，时间格式不同
  // 1. 1天及以上的周期：格式为年月日 2025-06-06
  // 2. 其他的周期：格式为月日时分 06-06 08:00
  final bool showYear;
  //当屏幕滚动到尽头会调用，真为拉到屏幕右侧尽头，假为拉到屏幕左侧尽头
  final Function(bool)? onLoadMore;

  // 十字星价格变化回调
  final ValueChanged<double?>? onCrossLinePriceChange;

  /// 画线控制器
  final DrawingLineController? drawingLineController;

  /// 当前画线控制器
  final DrawingCurrentLineController? currentLineController;

  /// 画线配置
  final DrawingLineConfig? drawingLineConfig;

  /// 默认为 `true`，使用 `RawGestureDetector` 做手势判定，在滚动界面不会手势冲突，但是无法用于画图，多手势精度及响应速度低
  /// 为 `false` 时，使用 `Listener` 做手势判定，精度高，专用于画线，在滚动界面会手势冲突
  final bool useRawGesture;

  @override
  _KChartWidgetState createState() => _KChartWidgetState();
}

class _KChartWidgetState extends State<KChartWidget>
    with TickerProviderStateMixin {
  // 默认滑动距离
  double _defaultScrollX = 240;
  double mScaleX = 1.0, mScrollX = 240.0, mSelectX = 0.0;
  StreamController<InfoWindowEntity?>? mInfoWindowStream;
  double mHeight = 0, mWidth = 0;
  AnimationController? _controller;
  Animation<double>? aniX;

  double mSelectY = 0.0;

  /// 当前选中 K 线的时间戳。选中状态绑定 K 线时间而不是屏幕 x 坐标，
  /// 新增 K 线或数据刷新后仍然指向同一根 K 线。
  int? mSelectedTime;
  bool waitingForOtherPairofCords = false;
  bool enableCordRecord = false;
  bool zoomToLine = false;
  double? _lastSelectedCrossPrice;

  int? _lastTimePeriodMilliseconds;

  double getMinScrollX() {
    return mScaleX;
  }

  double _lastScale = 1.0;
  Offset _lastOffset = Offset.zero;
  bool isScale = false,
      isDrag = false,
      isLongPress = false,
      isOnTap = false,
      infoWindowIsShowing = false;
  List<KLineEntity>? datas;

  // 当前周期剩余时间已经格式化了的
  var _currentPeriodLeftTimeMillisFormatted = "";
  Timer? timer;
  // Timer? breathingTimer;
  late ChartPainter _painter;

  /// 关于画线状态手势
  /// 未画线时：
  ///   chart 允许缩放及拖动，不允许点击及长按
  /// 画线时：
  ///   过程中：
  ///     chart 不允许缩放、拖动、点击、长按
  ///     line 允许拖动及点击，不允许缩放及长按
  ///   完成后：
  ///     chart 允许缩放及点击，不允许拖动及长按
  ///     line 允许拖动及点击，不允许缩放及长按

  /// 是否画线
  bool _isDrawing = false;

  /// 是否磁吸
  bool _enableMagnet = false;

  /// 是否连续
  bool _enableContinuous = false;

  /// 是否隐藏画线
  bool _isHiddenDrawingLine = false;

  /// 所有的画线
  List<DrawingEntity> _drawingLines = [];

  /// 当前的画线
  DrawingEntity? _currentDrawingLine;

  /// 上次的画线配置
  DrawingLineConfig _lastConfig = const DrawingLineConfig();

  // 磁吸图片
  ui.Image? _magnet;

  /// 磁吸辅助点
  ChartPointEntity? _magnetHelperPoint;

  /// 是否拖动线段（为 false 时,以 _dragIndex 判断是否拖动点）
  bool _isDragLine = false;

  /// 放大镜焦点
  Offset? _magnifierFocalPoint;

  /// 拖动时距离判定值
  final double _dragDistance = 20;

  /// 呼吸初始化管理器
  // late BreathAnimationManager _breathManager;


  /// 设置 active画线 (active画线会被移到画线数组的最后一位)
  set currentDrawingLine(DrawingEntity? line) {
    final current = _currentDrawingLine;
    if (current == line) return;
    if (current != null) {
      if (current.isComplete) {
        current.isActive = false;
      } else {
        _drawingLines.remove(current);
      }
    }
    if (line != null) {
      line.isActive = true;
      _currentDrawingLine = line;
      _lastConfig = line.lineConfig;
      if (_drawingLines.contains(line)) {
        _drawingLines.remove(line);
      }
      _drawingLines.add(line);
    } else {
      _currentDrawingLine = null;
    }
    widget.drawingLineController?.updateCurrentDrawingLine(_currentDrawingLine);
    widget.drawingLineController
        ?.updateDrawingLines(_drawingLines, isNotify: true);
  }

  @override
  void initState() {
    super.initState();
    // 进行周期倒计时
    _setTimerCountDown();
    mInfoWindowStream = StreamController<InfoWindowEntity?>();
    _setupDrawLineController();

    // 初始化管理器
    // _breathManager = BreathAnimationManager();
    // _breathManager.setTimerCountDown();
  }

  _setTimerCountDown() {
    if (timer != null) {
      timer!.cancel();
    }
    _lastTimePeriodMilliseconds = widget.timePeriodMilliseconds;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      // 计算当前周期剩余时间
      if ((datas?.length ?? 0) > 1 && widget.timePeriodMilliseconds != null) {
        final downTime = widget.timePeriodMilliseconds! -
            (DateTime.now().millisecondsSinceEpoch -
                    (datas![datas!.length - 1].time ?? 0)) %
                (widget.timePeriodMilliseconds!);
        if (downTime >= 0 &&
            widget.chartStyle.mainChartStyle.showTimePeriodCountDown) {
          setState(() {
            _currentPeriodLeftTimeMillisFormatted =
                countDownFormatDuration(downTime);
          });
        }
      }
    });
  }

  /// 画线控制器
  void _setupDrawLineController() {
    _lastConfig = widget.drawingLineConfig ?? const DrawingLineConfig();
    final controller = widget.drawingLineController;
    if (controller != null) {
      _isDrawing = controller.isDrawing;
      _enableMagnet = controller.enableMagnet;
      _enableContinuous = controller.enableContinuous;
      _isHiddenDrawingLine = controller.isHidden;
      _drawingLines = controller.drawingLines;
    }
    widget.drawingLineController?.addListener(() {
      final controller = widget.drawingLineController;
      if (controller != null) {
        _isDrawing = controller.isDrawing;
        if (_isDrawing) {
          infoWindowIsShowing = false;
          mInfoWindowStream?.sink.add(null);
        } else {
          currentDrawingLine = null;
        }
        if (_enableMagnet != controller.enableMagnet) {
          _enableMagnet = controller.enableMagnet;
          if (_enableMagnet) {
            _magnetHelperPoint = _currentDrawingLine?.reservePoint;
          } else {
            _magnetHelperPoint = null;
          }
        }
        _enableContinuous = controller.enableContinuous;
        _isHiddenDrawingLine = controller.isHidden;
        if (controller.isUpdateDrawingLinesAction) {
          _drawingLines = controller.drawingLines;
          if (_drawingLines.isEmpty) {
            currentDrawingLine = null;
          }
        }
        if (controller.isChangeDrawingStyleAction) {
          final style = controller.drawingLineStyle;
          if (style != null) {
            currentDrawingLine = _createNewDrawLine(style);
          }
        }
        notifyChanged();
      }
    });
    widget.currentLineController?.addListener(() {
      final controller = widget.currentLineController;
      if (controller != null) {
        if (controller.isRedraw) {
          if (_currentDrawingLine != null) {
            notifyChanged();
          }
        }
        if (controller.isDelete) {
          final current = _currentDrawingLine;
          if (current != null) {
            _drawingLines.remove(current);
            currentDrawingLine = null;
          }
        }
      }
    });
    loadImage('assets/magnet.png').then((value) {
      _magnet = value;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    mInfoWindowStream?.close();
    _controller?.dispose();
    timer?.cancel();
    // _breathManager.dispose(); // 释放管理器资源
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    datas = widget.datas;
    if (datas != null && datas!.isEmpty) {
      mSelectX = 0.0;
      mSelectY = 0.0;
      mSelectedTime = null;
      mScaleX = 1.0;
      mScrollX = _defaultScrollX;
    }

    // 切换时间周期的时候隐藏浮窗
    // 切换时间周期的时候重置状态
    if (_lastTimePeriodMilliseconds != widget.timePeriodMilliseconds) {
      mSelectX = 0.0;
      mSelectY = 0.0;
      mSelectedTime = null;
      mScaleX = 1.0;
      infoWindowIsShowing = false;
      mScrollX = _defaultScrollX;
      _lastTimePeriodMilliseconds = widget.timePeriodMilliseconds;
    }

    _painter = ChartPainter(
      widget.chartStyle, widget.chartColors,
      // breathValue: _breathManager.breathValue,
      timePeriodMilliseconds: widget.timePeriodMilliseconds,
      historyOrders: widget.historyOrders,
      currentOrders: widget.currentOrders,
      currentPositions: widget.currentPositions,
      xFrontPadding: widget.xFrontPadding,
      priceNumFormat: widget.priceNumFormat,
      fixedNumFormat: widget.fixedNumFormat,
      selectY: mSelectY,
      //For TrendLine
      datas: widget.datas,
      scaleX: mScaleX,
      scrollX: mScrollX,
      selectX: mSelectX,
      selectedTime: mSelectedTime,
      isLongPass: isLongPress,
      isOnTap: isOnTap,
      showNowPrice: widget.chartStyle.mainChartStyle.showNowPrice,
      showTimeContDown:
          widget.chartStyle.mainChartStyle.showTimePeriodCountDown,
      timeCountDownLeftFormatted: _currentPeriodLeftTimeMillisFormatted,
      candleType: widget.candleType,
      isTapShowInfoDialog: widget.isTapShowInfoDialog && infoWindowIsShowing,
      isLine: widget.isLine ? true : zoomToLine,
      hideGrid: widget.chartStyle.mainChartStyle.hideGrid,
      sink: mInfoWindowStream?.sink,
      verticalTextAlignment: VerticalTextAlignment.right,
      singleSecondaryChartHeight: widget.singleSecondaryChartHeight,
      mainCharts: widget.mainCharts,
      secondaryCharts: widget.secondaryCharts,
      buyer1stPrice: widget.buyer1stPrice,
      seller1stPrice: widget.seller1stPrice,
      i18n: widget.translation,
      isDrawing: _isDrawing,
      enableMagnet: _enableMagnet,
      isHiddenDrawingLine: _isHiddenDrawingLine,
      customLines: _drawingLines,
      magnet: _magnet,
      showYear: widget.showYear,
    );

    double chartHeight = double.infinity;
    double secondaryChartHeight =
        widget.singleSecondaryChartHeight * widget.secondaryCharts.length;
    if (widget.totalHeight != null) {
      chartHeight = widget.totalHeight!;
    } else if (widget.mainChartHeight != null) {
      chartHeight = widget.mainChartHeight! + secondaryChartHeight;
    }

    final magnifierFocalPoint = _magnifierFocalPoint;

    return Container(
      color: widget.chartColors.bgColor,
      width: double.infinity,
      height: chartHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          mHeight = constraints.maxHeight;
          mWidth = constraints.maxWidth;
          final chartWidget = SizedBox(
            height: mHeight,
            width: mWidth,
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: 0,
                  left: 0,
                  bottom: secondaryChartHeight,
                  right: 0,
                  child: Center(
                      child: widget.logo ?? const SizedBox(width: 0, height: 0)),
                ),
                CustomPaint(
                  size: Size(mWidth, mHeight),
                  painter: _painter,
                ),
                if (widget.loadingWidget != null)
                  Positioned(
                    top: 0,
                    left: 0,
                    bottom: secondaryChartHeight,
                    right: 0,
                    child: widget.loadingWidget!,
                  ),
                if (widget.showInfoDialog) _buildInfoDialog(),
                if (magnifierFocalPoint != null)
                  Positioned(
                    top: 5,
                    left: magnifierFocalPoint.dx < mWidth / 2 ? null : 5,
                    right: magnifierFocalPoint.dx < mWidth / 2 ? 5 : null,
                    child: RawMagnifier(
                      decoration: MagnifierDecoration(
                        shape: CircleBorder(
                          side: BorderSide(
                              color: widget.chartColors.crossTextBgColor),
                        ),
                      ),
                      size: const Size(100, 100),
                      magnificationScale: 1,
                      // 以放大镜的中心点做偏移
                      focalPointOffset: magnifierFocalPoint.dx < mWidth / 2
                          ? magnifierFocalPoint - Offset(mWidth - 55, 55)
                          : magnifierFocalPoint - const Offset(55, 55),
                    ),
                  ),
              ],
            ),
          );

          if (widget.useRawGesture) {
            return _rawGestureWidget(chartWidget);
          } else {
            return _listenerGestureWidget(chartWidget);
          }
        },
      ),
    );
  }

  Widget _rawGestureWidget(Widget child) {
    return KChartGesture(
      onTapUp: (details) {
        if (widget.onSecondaryTap != null &&
            _painter.isInSecondaryRect(details.localPosition)) {
          widget.onSecondaryTap!();
        }

        if (_painter.isInMainRect(details.localPosition)) {
          isOnTap = true;
          if (mSelectX != details.localPosition.dx &&
              widget.isTapShowInfoDialog) {
            infoWindowIsShowing = !infoWindowIsShowing;
            if (!infoWindowIsShowing) {
              mInfoWindowStream?.sink.add(null);
            }
            mSelectX = details.localPosition.dx;
            mSelectY = details.localPosition.dy;
            _bindSelectedTime();
            notifyChanged();
          }
        }
      },
      onHorizontalDragDown: (details) {
        isOnTap = false;
        _stopAnimation();
      },
      onHorizontalDragUpdate: (details) {
        infoWindowIsShowing = false;
        mSelectedTime = null;
        if (isScale || isLongPress) return;
        mScrollX = ((details.primaryDelta ?? 0) / mScaleX + mScrollX)
            .clamp(0.0, ChartPainter.maxScrollX)
            .toDouble();
        notifyChanged();
      },
      onHorizontalDragEnd: (DragEndDetails details) {
        var velocity = details.velocity.pixelsPerSecond.dx;
        _onFling(velocity);
      },
      onScaleStart: (_) {
        infoWindowIsShowing = false;
        mSelectedTime = null;
        isScale = true;
      },
      onScaleUpdate: (details) {
        if (isLongPress) return;
        mScaleX = (_lastScale * details.scale).clamp(0.1, 5);
        if (widget.supportZoomToLine) {
          zoomToLine = mScaleX < 0.2;
        } else {
          zoomToLine = false;
        }
        notifyChanged();
      },
      onScaleEnd: (_) {
        isScale = false;
        _lastScale = mScaleX;
      },
      onLongPressStart: (details) {
        isOnTap = false;
        isLongPress = true;
        if (widget.showInfoDialog) {
          infoWindowIsShowing = true;
        }
        // 长按开始必须无条件重新绑定：拖动、缩放会清空 mSelectedTime，
        // 此时再在同一位置长按，坐标未变化也要绑定手指下的 K 线。
        mSelectX = details.localPosition.dx;
        mSelectY = details.localPosition.dy;
        _bindSelectedTime();
        notifyChanged();
      },
      onLongPressMoveUpdate: (details) {
        if ((mSelectX != details.localPosition.dx ||
            mSelectY != details.globalPosition.dy)) {
          mSelectX = details.localPosition.dx;
          mSelectY = details.localPosition.dy;
          _bindSelectedTime();
          notifyChanged();
        }
      },
      onLongPressEnd: (details) {
        isLongPress = false;
        enableCordRecord = true;
        notifyChanged();
      },
      child: child,
    );
  }

  Widget _listenerGestureWidget(Widget child) {
    return XGestureDetector(
      onTap: (event) {
        if (_isDrawing) {
          final current = _currentDrawingLine;
          if (current != null && !current.isComplete) {
            // 选择点位
            current.setNewPoint();
            widget.currentLineController?.update();
            if (current.isComplete && _enableContinuous) {
              // 新建画线
              currentDrawingLine = _createNewDrawLine(current.style);
            }
          } else {
            // 是否选中已绘制的线
            currentDrawingLine = _painter.drawLineAtPoint(event.localPos);
          }
          notifyChanged();
        } else {
          if (widget.onSecondaryTap != null &&
              _painter.isInSecondaryRect(event.localPos)) {
            widget.onSecondaryTap!();
          }
          if (_painter.isInMainRect(event.localPos)) {
            isOnTap = true;
            if (mSelectX != event.localPos.dx && widget.isTapShowInfoDialog) {
              infoWindowIsShowing = !infoWindowIsShowing;
              if (!infoWindowIsShowing) {
                mInfoWindowStream?.sink.add(null);
              }
              mSelectX = event.localPos.dx;
              mSelectY = event.localPos.dy;
              _bindSelectedTime();
              notifyChanged();
            }
          }
        }
      },
      onMoveStart: (event) {
        infoWindowIsShowing = false;
        mSelectedTime = null;
        isOnTap = false;
        _stopAnimation();
        _lastOffset = event.localPos;
        // 判断是否在拖动绘制的线条(端点、线段)
        final current = _currentDrawingLine;
        if (current != null &&
            current.isActive &&
            current.isComplete &&
            !current.lineConfig.isLock) {
          final currentRenderer = _painter.customLineRenderers
              ?.firstWhere((element) => element.drawingEntity == current);
          if (currentRenderer != null) {
            final pointResult = currentRenderer.isClickNearKeyPoint(_lastOffset,
                distance: _dragDistance);
            if (pointResult.first) {
              current.dragIndex = pointResult.second;
              _isDragLine = false;
            } else {
              final result = currentRenderer.isClickNearDrewLine(_lastOffset,
                  distance: _dragDistance);
              current.dragIndex = null;
              _isDragLine = result.first;
            }
          }
        }
      },
      onMoveUpdate: (event) {
        if (isLongPress) return;
        isDrag = true;
        final dx = event.localPos.dx - _lastOffset.dx;
        final dy = event.localPos.dy - _lastOffset.dy;
        _lastOffset = event.localPos;
        final current = _currentDrawingLine;
        if (_isDrawing && current != null && current.isActive) {
          final timestamp = _painter.dxToTimestamp(dx);
          final value = _painter.dyToMainValue(dy);

          final reservePoint = current.reservePoint;
          if (reservePoint != null) {
            // 预备点移动
            _drawReservePointMove(timestamp, value);
          } else {
            // 拖动绘制好的线条/点
            _dragDrawLineMove(timestamp, value, event.localPos);
          }
          notifyChanged();
        } else {
          // 拖动
          mScrollX = (dx / mScaleX + mScrollX)
              .clamp(0.0, ChartPainter.maxScrollX)
              .toDouble();
          notifyChanged();
        }
      },
      onMoveEnd: (event) {
        if (isDrag) {
          isDrag = false;
          final current = _currentDrawingLine;
          if (_isDrawing && current != null && current.isActive) {
          } else {
            final velocity = event.velocity.dx;
            _onFling(velocity);
          }
          _currentDrawingLine?.dragIndex = null;
          _isDragLine = false;
          _magnifierFocalPoint = null;
          notifyChanged();
        }
      },
      onScaleStart: (offset) {
        infoWindowIsShowing = false;
        mSelectedTime = null;
        isOnTap = false;
        _stopAnimation();
      },
      onScaleUpdate: (event) {
        if (isLongPress) return;
        isScale = true;
        // 缩放
        mScaleX = (_lastScale * event.scale).clamp(0.1, 5);
        if (widget.supportZoomToLine) {
          zoomToLine = mScaleX < 0.2;
        } else {
          zoomToLine = false;
        }
        notifyChanged();
      },
      onScaleEnd: () {
        if (isScale) {
          isScale = false;
          _lastScale = mScaleX;
        }
      },
      onLongPress: (event) {
        if (_isDrawing) return;
        isOnTap = false;
        isLongPress = true;
        if (widget.showInfoDialog) {
          infoWindowIsShowing = true;
        }
        // 与原始手势路径一致：长按开始无条件重新绑定，移动回调仍按坐标变化过滤。
        mSelectX = event.localPos.dx;
        mSelectY = event.localPos.dy;
        _bindSelectedTime();
        notifyChanged();
      },
      onLongPressMove: (event) {
        if (_isDrawing) return;
        if (mSelectX != event.localPos.dx || mSelectY != event.localPos.dy) {
          mSelectX = event.localPos.dx;
          mSelectY = event.localPos.dy;
          _bindSelectedTime();
          notifyChanged();
        }
      },
      onLongPressEnd: () {
        if (_isDrawing) return;
        isLongPress = false;
        enableCordRecord = true;
        notifyChanged();
      },
      child: child,
    );
  }

  /// 把当前选中的像素位置绑定到所在 K 线的时间。
  /// 点在没有 K 线的空白区域时不绑定，保持按像素位置显示十字光标。
  void _bindSelectedTime() {
    final list = widget.datas;
    if (list == null || list.isEmpty || !_painter.xPointIsInCandleChart(mSelectX)) {
      mSelectedTime = null;
      return;
    }
    final index = _painter.calculateSelectedX(mSelectX);
    mSelectedTime = index < list.length ? list[index].time : null;
  }

  void _stopAnimation({bool needNotify = true}) {
    if (_controller != null && _controller!.isAnimating) {
      _controller!.stop();
      isDrag = false;
      if (needNotify) {
        notifyChanged();
      }
    }
  }

  void _onFling(double x) {
    _controller = AnimationController(
        duration: Duration(milliseconds: widget.flingTime), vsync: this);
    aniX = null;
    aniX = Tween<double>(
            begin: mScrollX, end: x * widget.flingRatio / mScaleX + mScrollX)
        .animate(CurvedAnimation(
            parent: _controller!.view, curve: widget.flingCurve));
    aniX!.addListener(() {
      mScrollX = aniX!.value;
      if (mScrollX <= 0) {
        mScrollX = 0;
        if (widget.onLoadMore != null) {
          widget.onLoadMore!(true);
        }
        _stopAnimation();
      } else if (mScrollX >= ChartPainter.maxScrollX) {
        mScrollX = ChartPainter.maxScrollX;
        if (widget.onLoadMore != null) {
          widget.onLoadMore!(false);
        }
        _stopAnimation();
      }
      notifyChanged();
    });
    aniX!.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        isDrag = false;
        notifyChanged();
      }
    });
    _controller!.forward();
  }

  void notifyChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  late List<Pair<String, Color>> infos;

  Widget _buildInfoDialog() {
    return StreamBuilder<InfoWindowEntity?>(
        stream: mInfoWindowStream?.stream,
        builder: (context, snapshot) {
          if ((!infoWindowIsShowing) ||
              widget.isLine == true ||
              !snapshot.hasData ||
              snapshot.data?.kLineEntity == null) {
            //如果没有选中K线也回调十字星价格
            if (snapshot.data != null &&
                _lastSelectedCrossPrice != (snapshot.data?.crossPrice ?? 0)) {
              _lastSelectedCrossPrice = snapshot.data?.crossPrice ?? 0;
              if (widget.onCrossLinePriceChange != null) {
                widget.onCrossLinePriceChange!(_lastSelectedCrossPrice);
              }
            }
            return Container();
          }

          if (_lastSelectedCrossPrice != snapshot.data!.crossPrice) {
            _lastSelectedCrossPrice = snapshot.data!.crossPrice;
            if (widget.onCrossLinePriceChange != null) {
              widget.onCrossLinePriceChange!(_lastSelectedCrossPrice);
            }
          }

          // 涨跌按同一次绘制传来的前收计算，首根回退开盘价；涨跌幅独立格式化。
          // 无法计算的数值用中性色占位，不向格式化函数传入 NaN 或无限值。
          final info = snapshot.data!;
          KLineEntity entity = info.kLineEntity!;
          final upDown = info.priceChange;
          final upDownPercent = info.priceChangePercent;
          final double? entityAmount = entity.amount;
          final double? entityTurnover = entity.turnover;
          final normalColor = widget.chartColors.infoWindowValueTextColor;
          final upColor = widget.chartColors.infoWindowUpColor;
          final downColor = widget.chartColors.infoWindowDnColor;
          infos = [
            Pair(getDate(entity.time), normalColor),
            Pair(widget.priceNumFormat(entity.open), normalColor),
            Pair(widget.priceNumFormat(entity.high), normalColor),
            Pair(widget.priceNumFormat(entity.low), normalColor),
            Pair(widget.priceNumFormat(entity.close), normalColor),
            Pair(
                upDown == null
                    ? '--'
                    : "${upDown >= 0 ? '+' : ''}${widget.priceNumFormat(upDown)}",
                upDown == null ? normalColor : upDown < 0 ? downColor : upColor),
            Pair(
                upDownPercent == null
                    ? '--'
                    : "${upDownPercent >= 0 ? '+' : ''}${widget.percentNumFormat?.call(upDownPercent) ?? widget.fixedNumFormat(upDownPercent, 2)}%",
                upDownPercent == null ? normalColor : upDownPercent < 0 ? downColor : upColor),
            if (entityAmount != null)
              Pair(widget.fixedNumFormat(entityAmount, 2), normalColor),
            if (entityTurnover != null)
              Pair(widget.fixedNumFormat(entityTurnover, 2), normalColor)
          ];
          final dialogPadding = 8.0;
          final double dialogWidth = 110;
          final nowPriceWidth = _painter.getNowPriceWidth();
          final rightPadding = nowPriceWidth != null ? nowPriceWidth + 20 : 0;
          return Positioned(
            top: 25,
            left: snapshot.data!.isLeft
                ? dialogPadding
                : mWidth - dialogWidth - dialogPadding - rightPadding,
            child: Container(
              width: dialogWidth,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: widget.chartColors.infoWindowBgColor,
              ),
              child: ListView.builder(
                padding: EdgeInsets.all(dialogPadding),
                itemCount: infos.length,
                itemExtent: 14.0,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 成交量缺失时成交额上移，行名按“有值的行”重新对应，不能直接按下标取名。
                  final nameIndex = entityAmount == null && index >= 7
                      ? index + 1
                      : index;
                  return _buildItem(
                    infos[index],
                    widget.translation.byIndex(nameIndex),
                  );
                },
              ),
            ),
          );
        });
  }

  Widget _buildItem(Pair<String, Color> info, String infoName) {
    final infoWidget = Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
            child: Text("$infoName",
                style: widget.chartStyle.mainChartStyle.defaultTextStyle
                    .copyWith(
                        color: widget.chartColors.infoWindowTitleColor,
                        fontWeight: FontWeight.w400,
                        fontSize: 10.0))),
        Text(info.first,
            textDirection: TextDirection.ltr,
            style: widget.chartStyle.mainChartStyle.defaultTextStyle
                .copyWith(color: info.second, fontWeight: FontWeight.w400, fontSize: 10.0)),
      ],
    );
    return widget.materialInfoDialog
        ? Material(color: Colors.transparent, child: infoWidget)
        : infoWidget;
  }

  String getDate(int? date) {
    if (widget.showYear) {
      return dateFormat(
          DateTime.fromMillisecondsSinceEpoch(
              date ?? DateTime.now().millisecondsSinceEpoch),
          TimeFormat.YEAR_MONTH_DAY);
    } else {
      return dateFormat(
          DateTime.fromMillisecondsSinceEpoch(
              date ?? DateTime.now().millisecondsSinceEpoch),
          TimeFormat.MONTH_DAY_WITH_HOUR);
    }

  }

  /// 创建新画线
  DrawingEntity _createNewDrawLine(DrawingLineStyle style) {
    final centerData = _painter.centerData;
    var reservePoint =
        ChartPointEntity(time: centerData.first, value: centerData.second);
    if (_enableMagnet) {
      reservePoint = _getMagnetPoint(reservePoint);
      _magnetHelperPoint = reservePoint;
    }
    return DrawingEntity.build(
      style,
      reservePoint: reservePoint,
      lineConfig: _lastConfig,
    );
  }

  /// 预备点移动
  void _drawReservePointMove(int timestamp, double value) {
    final current = _currentDrawingLine;
    if (current == null) return;
    final reservePoint = current.reservePoint;
    final startPoint = current.startPoint;
    if (reservePoint != null) {
      var newReservePoint = ChartPointEntity(
        time: reservePoint.time + timestamp,
        value: reservePoint.value - value,
      );
      final magnetPoint = _magnetHelperPoint;
      if (_enableMagnet && magnetPoint != null) {
        final newPoint = ChartPointEntity(
            time: magnetPoint.time + timestamp,
            value: magnetPoint.value - value);
        _magnetHelperPoint = newPoint;
        newReservePoint = _getMagnetPoint(newPoint);
      }

      if (current is DrawingHorizontalLineSegmentEntity && startPoint != null) {
        // 水平线段
        current.reservePoint = ChartPointEntity(
          time: newReservePoint.time,
          value: startPoint.value,
        );
      } else if (current is DrawingVerticalLineSegmentEntity &&
          startPoint != null) {
        // 垂直线段
        current.reservePoint = ChartPointEntity(
          time: startPoint.time,
          value: min(max(newReservePoint.value, _painter.drawMinValue),
              _painter.drawMaxValue),
        );
      } else if (current is DrawingParallelLinesEntity) {
        // 平行线
        final endPoint = current.endPoint;
        if (startPoint != null && endPoint != null) {
          // 最后的偏移点要 timestamp 限制
          var newTime = newReservePoint.time;
          if (startPoint.time > endPoint.time) {
            newTime = max(min(startPoint.time, newTime), endPoint.time);
          } else {
            newTime = max(min(endPoint.time, newTime), startPoint.time);
          }
          current.reservePoint = ChartPointEntity(
            time: newTime,
            value: min(max(newReservePoint.value, _painter.drawMinValue),
                _painter.drawMaxValue),
          );
        } else {
          current.reservePoint = ChartPointEntity(
            time: newReservePoint.time,
            value: min(max(newReservePoint.value, _painter.drawMinValue),
                _painter.drawMaxValue),
          );
        }
      } else {
        // 默认
        current.reservePoint = ChartPointEntity(
          time: newReservePoint.time,
          value: min(max(newReservePoint.value, _painter.drawMinValue),
              _painter.drawMaxValue),
        );
      }
    }
  }

  // 线条拖动
  void _dragDrawLineMove(int timestamp, double value, Offset focalPoint) {
    final index = _currentDrawingLine?.dragIndex;
    if (index != null) {
      // 拖动点
      var newPoint = ChartPointEntity(
        time: _painter.xToTimestamp(focalPoint.dx),
        value: _painter.mainYAxisToPrice(focalPoint.dy),
      );
      if (_enableMagnet) {
        newPoint = _getMagnetPoint(newPoint);
      }
      final limitPoint = ChartPointEntity(
        time: newPoint.time,
        value: min(
            max(newPoint.value, _painter.drawMinValue), _painter.drawMaxValue),
      );
      _magnifierFocalPoint = _painter.convertToMainPoint(limitPoint);
      _currentDrawingLine?.updatePoint(index, limitPoint);
    } else if (_isDragLine) {
      // 拖动线
      var t = timestamp;
      final startPoint = _currentDrawingLine?.startPoint;
      if (_enableMagnet && startPoint != null) {
        final newStart = ChartPointEntity(
            time: startPoint.time + timestamp, value: startPoint.value - value);
        final magnetStart = _getMagnetPoint(newStart);
        t = magnetStart.time - startPoint.time;
      }
      _currentDrawingLine?.updateOffset(t, value);
    } else {
      // 如果未选中点和线，拖动时在点附近则判定为拖动点
      final current = _currentDrawingLine;
      if (current != null &&
          current.isActive &&
          current.isComplete &&
          !current.lineConfig.isLock) {
        final currentRenderer = _painter.customLineRenderers
            ?.firstWhere((element) => element.drawingEntity == current);
        if (currentRenderer != null) {
          final pointResult = currentRenderer.isClickNearKeyPoint(_lastOffset,
              distance: _dragDistance);
          if (pointResult.first) {
            current.dragIndex = pointResult.second;
            _isDragLine = false;
            final index = current.dragIndex;
            if (index != null) {
              var newPoint = ChartPointEntity(
                time: _painter.xToTimestamp(focalPoint.dx),
                value: _painter.mainYAxisToPrice(focalPoint.dy),
              );
              if (_enableMagnet) {
                newPoint = _getMagnetPoint(newPoint);
              }
              final limitPoint = ChartPointEntity(
                time: newPoint.time,
                value: min(max(newPoint.value, _painter.drawMinValue),
                    _painter.drawMaxValue),
              );
              _magnifierFocalPoint = _painter.convertToMainPoint(limitPoint);
              _currentDrawingLine?.updatePoint(index, limitPoint);
            }
          }
        }
      }
    }
  }

  /// 获取磁吸点
  ChartPointEntity _getMagnetPoint(ChartPointEntity reservePoint) {
    final point = _painter.convertToMainPoint(reservePoint);
    if (_painter.xPointIsInCandleChart(point.dx)) {
      final index = _painter.calculateSelectedX(point.dx);
      final data = _painter.getItem(index);
      final openEntity = ChartPointEntity(
          time: data.time ?? reservePoint.time, value: data.open);
      final highEntity = ChartPointEntity(
          time: data.time ?? reservePoint.time, value: data.high);
      final lowEntity = ChartPointEntity(
          time: data.time ?? reservePoint.time, value: data.low);
      final closeEntity = ChartPointEntity(
          time: data.time ?? reservePoint.time, value: data.close);

      final entity = [openEntity, highEntity, lowEntity, closeEntity];
      final points = entity.map((e) => _painter.convertToMainPoint(e)).toList();
      final distances = points.map((e) => getDistance(point, e)).toList();
      final minValue = distances
          .reduce((value, element) => value < element ? value : element);
      if (minValue < 10) {
        for (var i = 0; i < distances.length; i++) {
          final pointDistance = distances[i];
          if (pointDistance == minValue) {
            return entity[i];
          }
        }
      }
      return ChartPointEntity(
          time: data.time ?? reservePoint.time, value: reservePoint.value);
    } else {
      return reservePoint;
    }
  }
}
