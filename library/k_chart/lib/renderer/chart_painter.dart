import 'dart:ui' as ui;
import 'dart:async' show StreamSink;
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:k_chart/chart_translations.dart';
import 'package:k_chart/k_chart_widget.dart';
import 'package:k_chart/utils/dash_path.dart';

import '../drawing/index.dart';
import '../entity/index.dart';
import '../utils/date_format_util.dart';
import 'index.dart';

class ChartPainter extends BaseChartPainter {
  bool isrecordingCord = false; //For TrendLine
  // 点击位置的Y轴坐标
  final double selectY;

  ChartTranslations i18n; //国际化词条翻译
  static get maxScrollX => BaseChartPainter.maxScrollX;
  final CandleType candleType;

  //价格格式化国际
  I18nNumFormat priceNumFormat;

  //自定义精度格式化国际
  I18nFixedNumberFormat fixedNumFormat;

  // 主图渲染器
  late MainRenderer mMainRenderer;
  List<BaseChartRenderer> mSecondaryRenderers = [];

  // 需要展示副图的的指标
  List<SecondaryState> secondaryCharts;

  // 需要展示主图的的指标
  List<MainState> mainCharts;

  // 单个副图高度
  final double singleSecondaryChartHeight;

  // 买一最新成交价 不传则不显示
  final double? buyer1stPrice;

  // 卖一最新成交价 不传则不显示
  final double? seller1stPrice;
  StreamSink<InfoWindowEntity?>? sink;
  final ChartColors chartColors;
  late Paint selectPointPaint,
      selectorBorderPaint,
      nowPricePaint,
      nowPriceFillPainter;
  Paint? seller1stPaint, buyer1stPaint, buyerSeller1stTextPainter;
  // BreathingPainter? breathingPainter; // 十字星呼吸点
  // BreathingPainter? lastCandleBreathingPainter; //柱状图呼吸点
  final ChartStyle chartStyle;
  final bool hideGrid;
  final bool showNowPrice;
  final VerticalTextAlignment verticalTextAlignment;
  var hasMA = false, hasEma = false, hasBoll = false, hasSar = false;
  var hasVol = false,
      hasMacd = false,
      hasKdj = false,
      hasRsi = false,
      hasWr = false,
      hasOvb = false,
      hasStochRsi = false;

  ///是否显示倒计时
  final showTimeContDown;

  ///倒计时剩余时间 已经格式化了
  final timeCountDownLeftFormatted;

  //历史买卖订单
  final List<HistoryOrderEntity>? historyOrders;

  // 当前委托订单
  final List<CurrentOrderEntity>? currentOrders;

  // 当前持仓以及浮盈
  final List<PositionEntity>? currentPositions;

  //当前K线时间周期 毫秒值
  final int? timePeriodMilliseconds;

  final bool showYear;

  /// 0坐标-时间戳、mWidth坐标-时间戳
  late int mStartTimestamp, mStopTimestamp;

  /// 磁吸图标
  ui.Image? magnet;
  // double breathValue;
  ChartPainter(
    this.chartStyle,
    this.chartColors, {
        // required this.breathValue,
        required this.selectY, //For TrendLine
    required this.timePeriodMilliseconds,
    required this.historyOrders,
    required this.currentOrders,
    required this.currentPositions,
    required datas,
    required scaleX,
    required scrollX,
    required isLongPass,
    required selectX,
    int? selectedTime,
    required xFrontPadding,
    required this.priceNumFormat,
    required this.fixedNumFormat,
    required this.singleSecondaryChartHeight,
    required this.mainCharts,
    required this.secondaryCharts,
    isOnTap,
    isTapShowInfoDialog,
    required this.verticalTextAlignment,
    secondaryChartIndicators,
    this.sink,
    required this.candleType,
    bool isLine = false,
    this.hideGrid = false,
    this.showNowPrice = true,
    this.showYear = false,
    this.buyer1stPrice,
    this.timeCountDownLeftFormatted = "",
    this.showTimeContDown = false,
    this.seller1stPrice,
    required this.i18n,
    bool isDrawing = false,
    bool enableMagnet = false,
    bool isHiddenDrawingLine = false,
    List<DrawingEntity>? customLines,
    this.magnet,
  }) : super(
          chartStyle,
          datas: datas,
          secondaryCharts: secondaryCharts,
          singleSecondaryChartHeight: singleSecondaryChartHeight,
          mainCharts: mainCharts,
          scaleX: scaleX,
          scrollX: scrollX,
          isLongPress: isLongPass,
          isOnTap: isOnTap,
          isTapShowInfoDialog: isTapShowInfoDialog,
          selectX: selectX,
          selectedTime: selectedTime,
          xFrontPadding: xFrontPadding,
          isLine: isLine,
          isDrawing: isDrawing,
          enableMagnet: enableMagnet,
          isHiddenDrawingLine: isHiddenDrawingLine,
          customLines: customLines,
        ) {
    selectPointPaint = Paint()
      ..isAntiAlias = true
      ..strokeWidth = 0.5
      ..color = this.chartColors.crossTextBgColor;
    selectorBorderPaint = Paint()
      ..isAntiAlias = true
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke
      ..color = this.chartColors.selectBorderColor;
    nowPricePaint = Paint()
      ..strokeWidth = this.chartStyle.mainChartStyle.nowPriceLineWidth
      ..isAntiAlias = true;
    nowPriceFillPainter = Paint()
      ..color = this.chartColors.nowPriceRectFillColor;

    mainCharts.forEach((element) {
      if (element == MainState.MA) {
        hasMA = true;
      }
      if (element == MainState.BOLL) {
        hasBoll = true;
      }

      if (element == MainState.EMA) {
        hasEma = true;
      }

      if (element == MainState.SAR) {
        hasSar = true;
      }
    });
    secondaryCharts.forEach((chartType) {
      if (chartType == SecondaryState.VOL) {
        hasVol = true;
      } else if (chartType == SecondaryState.KDJ) {
        hasKdj = true;
      } else if (chartType == SecondaryState.MACD) {
        hasMacd = true;
      } else if (chartType == SecondaryState.RSI) {
        hasRsi = true;
      } else if (chartType == SecondaryState.WR) {
        hasWr = true;
      } else if (chartType == SecondaryState.OBV) {
        hasOvb = true;
      } else if (chartType == SecondaryState.StochRSI) {
        hasStochRsi = true;
      }
    });
  }

  @override
  void initChartRenderer() {
    final timestampUnit = stepTime / mPointWidth;
    final mStartIndexX = translateXtoX(getTranslateX(mStartIndex));
    var startTime = DateTime.now().millisecondsSinceEpoch;
    if (datas != null && datas!.isNotEmpty) {
      startTime = datas![mStartIndex].time ?? DateTime.now().millisecondsSinceEpoch;
    }
    mStartTimestamp = (startTime - timestampUnit * (mStartIndexX - 0)).toInt();
    mStopTimestamp =
        (startTime - timestampUnit * (mStartIndexX - mWidth)).toInt();

    mMainRenderer = MainRenderer(
      mMainRect,
      mMainMaxValue,
      mMainMinValue,
      mTopPadding,
      candleType,
      isLine,
      this.chartStyle,
      this.chartColors,
      this.scaleX,
      verticalTextAlignment,
      priceNumFormat,
      mainCharts,
      historyOrders,
      timePeriodMilliseconds,
      mDrawTopPadding,
      mDrawRect,
    );
    mSecondaryRenderers = [];
    if (hasVol) {
      final volRect = mSecondaryReacts[SecondaryState.VOL];
      final maxMin = mSecondaryMaxMin[SecondaryState.VOL];
      if (volRect != null && maxMin != null) {
        final volRender = VolRenderer(
            volRect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            this.chartStyle,
            this.chartColors,
            scaleX,
            fixedNumFormat);
        mSecondaryRenderers.insert(0, volRender);
      }
    }
    if (hasMacd) {
      final rect = mSecondaryReacts[SecondaryState.MACD];
      final maxMin = mSecondaryMaxMin[SecondaryState.MACD];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.MACD,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            [chartStyle.secondaryChartStyle.macdSetting]);
        mSecondaryRenderers.add(render);
      }
    }
    if (hasKdj) {
      final rect = mSecondaryReacts[SecondaryState.KDJ];
      final maxMin = mSecondaryMaxMin[SecondaryState.KDJ];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.KDJ,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            [chartStyle.secondaryChartStyle.kdjSetting]);
        mSecondaryRenderers.add(render);
      }
    }
    if (hasRsi) {
      final rect = mSecondaryReacts[SecondaryState.RSI];
      final maxMin = mSecondaryMaxMin[SecondaryState.RSI];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.RSI,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            chartStyle.secondaryChartStyle.rsiSettings);
        mSecondaryRenderers.add(render);
      }
    }
    if (hasWr) {
      final rect = mSecondaryReacts[SecondaryState.WR];
      final maxMin = mSecondaryMaxMin[SecondaryState.WR];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.WR,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            chartStyle.secondaryChartStyle.wrSettings);
        mSecondaryRenderers.add(render);
      }
    }

    if (hasOvb) {
      final rect = mSecondaryReacts[SecondaryState.OBV];
      final maxMin = mSecondaryMaxMin[SecondaryState.OBV];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.OBV,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            [chartStyle.secondaryChartStyle.obvSettings]);
        mSecondaryRenderers.add(render);
      }
    }

    if (hasStochRsi) {
      final rect = mSecondaryReacts[SecondaryState.StochRSI];
      final maxMin = mSecondaryMaxMin[SecondaryState.StochRSI];
      if (rect != null && maxMin != null) {
        final render = SecondaryRenderer(
            rect,
            maxMin.first,
            maxMin.second,
            mChildPadding,
            SecondaryState.StochRSI,
            chartStyle,
            chartColors,
            scaleX,
            priceNumFormat,
            fixedNumFormat,
            [chartStyle.secondaryChartStyle.stochRSIIndicatorSetting]);
        mSecondaryRenderers.add(render);
      }
    }
  }

  @override
  void drawBg(Canvas canvas, Size size) {}

  @override
  void drawGrid(canvas) {
    if (!hideGrid) {
      mMainRenderer.drawGrid(canvas, mGridRows, mGridColumns);
      mSecondaryRenderers.forEach((element) {
        element.drawGrid(canvas, mGridColumns, mGridColumns);
      });
    }
  }

  @override
  void drawChart(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(mTranslateX, 0.0);
    List<double> prices = [], xs = [];
    for (int i = mStartIndex; datas != null && i <= mStopIndex; i++) {
      KLineEntity? curPoint = datas?[i];
      if (curPoint == null) continue;
      KLineEntity lastPoint = i == 0 ? curPoint : datas![i - 1];
      double curX = getTranslateX(i);
      double lastX = i == 0 ? curX : getTranslateX(i - 1);
      prices.add(curPoint.close);
      xs.add(curX);
      mMainRenderer.drawChart(lastPoint, curPoint, lastX, curX, size, canvas);
      mSecondaryRenderers.forEach((element) {
        element.drawChart(lastPoint, curPoint, lastX, curX, size, canvas);
      });
    }
    // 最新柱子的呼吸图
    /*
    if (datas != null) {
      final data = datas!.last;
      double x = getTranslateX(datas!.length - 1);
      double value = data.high;
      double y = getMainY(value) - 2;
      final point = Offset(x, y);
      final paint = Paint()..color = chartColors.crossCenterPointColor;

      canvas.drawCircle(point, 4, paint);
      // 虚点
      final opacityPaint = Paint()..color = chartColors.crossCenterPointColor.withOpacity(0.3);
      canvas.drawCircle(point, 8, opacityPaint);

      // 最新柱线呼吸点
      // if (lastCandleBreathingPainter == null) {
      //   lastCandleBreathingPainter = BreathingPainter(
      //       breathValue: breathValue,
      //       center: point,
      //       color: this.chartColors.bgColor
      //   );
      // }
      // lastCandleBreathingPainter?.paint(canvas, size);
    }*/

    //优化后的折线图整个画path 原来是有2个点画 改为画完整的图path
    mMainRenderer.drawPolylineV2(canvas, prices, xs);
    canvas.restore();
  }

  @override
  void drawVerticalText(canvas) {
    var textStyle = chartStyle.mainChartStyle.defaultTextStyle
        .copyWith(color: this.chartColors.defaultTextColor);
    if (!hideGrid) {
      mMainRenderer.drawVerticalText(canvas, textStyle, mGridRows);
    }
    var secondTextStyle = chartStyle.secondaryChartStyle.defaultTextStyle
        .copyWith(color: this.chartColors.defaultTextColor);
    mSecondaryRenderers.forEach((element) {
      element.drawVerticalText(canvas, secondTextStyle, mGridRows);
    });
  }

  @override
  void drawDate(Canvas canvas, Size size) {
    if (datas == null) return;

    double columnSpace = size.width / mGridColumns;
    double xOffset = columnSpace / 2;
    double startX = getTranslateX(mStartIndex) - mPointWidth / 2;
    double stopX = getTranslateX(mStopIndex) + mPointWidth / 2;
    double x = 0.0;
    double y = 0.0;
    for (var i = 0; i <= mGridColumns; ++i) {
      // if (i == 0 || i == mGridColumns) {
      //   // 第一根和最后一根不显示时间
      //   continue;
      // }
      double dateX = columnSpace * i + xOffset;
      double translateX = xToTranslateX(dateX);

      if (translateX >= startX && translateX <= stopX) {
        int index = indexOfTranslateX(translateX);

        if (datas?[index] == null) continue;
        TextPainter tp = getTextPainter(getDate(datas![index].time), null);
        y = size.height - (mBottomPadding - tp.height) / 2 - tp.height;
        x = dateX - tp.width / 2;
        // Prevent date text out of canvas
        if (x < 0) x = 0;
        if (x > size.width - tp.width) x = size.width - tp.width;
        tp.paint(canvas, Offset(x, y));
      }
    }
  }

  @override
  void hideInfoWindow() {
    sink?.add(null);
  }

  /// 十字星价格
  @override
  void drawCrossLineText(Canvas canvas, Size size) {
    var index = calculateSelectedX(selectX);

    final dx = translateXtoX(getTranslateX(index));
    final time = datas?[index].time;
    final point = Offset(dx, selectY);
    BaseChartRenderer? targetRender;
    if (isContains(point, mMainRenderer.drawRect)) {
      targetRender = mMainRenderer;
    } else {
      for (var render in mSecondaryRenderers) {
        if (isContains(point, render.chartRect)) {
          targetRender = render;
          break;
        }
      }
    }
    drawCrossLineTextWithConfig(
      canvas,
      size,
      point: point,
      orangeTime: time,
      renderer: targetRender,
      drawDate: selectionIsInCandle,
      textColor: chartColors.crossTextColor,
      backgroundPaint: selectPointPaint,
    );

    // 绘制Y轴价格的坐标
    final price = targetRender?.yAxisToPrice(selectY);
    // 判断是有K线 如果有的话就弹窗显示window
    if (selectionIsInCandle) {
      KLineEntity entity = getItem(index);
      //显示这条数据详情弹窗
      sink?.add(InfoWindowEntity(
        entity,
        price,
        // 从完整数据取前收，屏幕外的上一根也参与；首根由浮窗回退开盘价。
        previousClose: index > 0 ? getItem(index - 1).close : null,
        isLeft: translateXtoX(getTranslateX(index)) > mWidth / 2,
      ));
    } else {
      // 判断点击区域没有K线 不显示这个浮窗
      sink?.add(InfoWindowEntity(null, price));
    }
  }

  @override
  void drawText(Canvas canvas, KLineEntity data, double x) {
    // 长按显示按中的数据
    if (!selectionOutOfView &&
        (isLongPress || (isTapShowInfoDialog && isOnTap))) {
      var index = calculateSelectedX(selectX);
      data = getItem(index);
    }
    //松开显示最后一条数据
    mMainRenderer.drawText(canvas, data, x);
    mSecondaryRenderers.forEach((element) {
      element.drawText(canvas, data, x);
    });
  }

  @override
  void drawMaxAndMin(Canvas canvas) {
    if (isLine == true) return;
    //绘制最大值和最小值
    double x = translateXtoX(getTranslateX(mMainMinIndex));
    double y = getMainY(mMainLowMinValue);
    final linePainter = Paint()..color = chartColors.minPriceColor;
    final lineWith = 20;
    if (x < mWidth / 2) {
      //画右边
      canvas.drawLine(Offset(x, y), Offset(x + lineWith, y), linePainter);
      TextPainter tp = getTextPainter2(
          " " + priceNumFormat(mMainLowMinValue), chartColors.minPriceColor);
      tp.paint(canvas, Offset(x + lineWith, y - tp.height / 2));
    } else {
      canvas.drawLine(Offset(x, y), Offset(x - lineWith, y), linePainter);
      TextPainter tp = getTextPainter2(
          priceNumFormat(mMainLowMinValue) + " ", chartColors.minPriceColor);
      tp.paint(canvas, Offset(x - tp.width - lineWith, y - tp.height / 2));
    }
    x = translateXtoX(getTranslateX(mMainMaxIndex));
    y = getMainY(mMainHighMaxValue);
    if (x < mWidth / 2) {
      canvas.drawLine(Offset(x, y), Offset(x + lineWith, y), linePainter);
      //画右边
      TextPainter tp = getTextPainter2(
          " " + priceNumFormat(mMainHighMaxValue), chartColors.maxPriceColor);
      tp.paint(canvas, Offset(x + lineWith, y - tp.height / 2));
    } else {
      canvas.drawLine(Offset(x, y), Offset(x - lineWith, y), linePainter);
      TextPainter tp = getTextPainter2(
          priceNumFormat(mMainHighMaxValue) + " ", chartColors.maxPriceColor);
      tp.paint(canvas, Offset(x - tp.width - lineWith, y - tp.height / 2));
    }
  }

  ///画当前价格
  @override
  void drawNowPrice(Canvas canvas) {
    if (!this.showNowPrice &&
        !this.showTimeContDown &&
        seller1stPrice == null &&
        buyer1stPrice == null) {
      return;
    }

    if (datas == null) {
      return;
    }

    if (datas!.isEmpty) {
      return;
    }

    /// 最新价是否已展示
    final lastOneIsShowing = (datas!.length - 1) <= mStopIndex;
    if (isDrawing && lastOneIsShowing == false) {
      return;
    }

    double value = datas!.last.close;
    double y = getMainY(value);

    //视图展示区域边界值绘制
    if (y > getMainY(mMainMinValue)) {
      y = getMainY(mMainMinValue);
    }

    if (y < getMainY(mMainMaxValue)) {
      y = getMainY(mMainMaxValue);
    }

    nowPricePaint
      ..color = value >= datas!.last.open
          ? this.chartColors.nowPriceUpColor
          : this.chartColors.nowPriceDnColor;

    // //先画当前价格文本
    TextPainter? tp;

    if (showNowPrice) {
      tp = getTextPainter2(
          priceNumFormat(value), this.chartColors.nowPriceTextColor);
    }

    final realShowTimeCountDown =
        showTimeContDown && timeCountDownLeftFormatted != "";
    //倒计时文本
    TextPainter? tpCountDown;
    if (realShowTimeCountDown) {
      tpCountDown = getTextPainter2(
          timeCountDownLeftFormatted, this.chartColors.nowPriceTextColor);
    }

    final textWidth =
        max(tp?.width ?? 0, realShowTimeCountDown ? tpCountDown!.width : 0);
    final textHeight =
        (tp?.height ?? 0) + (realShowTimeCountDown ? tpCountDown!.height : 0);

    //先画横线
    double startX = lastOneIsShowing
        ? translateXtoX(
            getTranslateX(mStopIndex) - 1 * scaleX + mPointWidth / 2)
        : 0;
    final maxWidth = mWidth - textWidth;
    final space = this.chartStyle.mainChartStyle.nowPriceLineSpan +
        this.chartStyle.mainChartStyle.nowPriceLineLength;
    while (startX < maxWidth) {
      canvas.drawLine(
          Offset(startX, y),
          Offset(startX + this.chartStyle.mainChartStyle.nowPriceLineLength, y),
          nowPricePaint);
      startX += space;
    }
    double offsetX;
    final padding = 2;
    switch (verticalTextAlignment) {
      case VerticalTextAlignment.left:
        offsetX = 5;
        break;
      case VerticalTextAlignment.right:
        offsetX = mWidth - textWidth - 5;
        break;
    }
    nowPricePaint.style = PaintingStyle.stroke;
    double top = y - textHeight / 2;

    if (tp != null || tpCountDown != null) {
      /// 价格和倒计时边框位置
      final rectLeft = offsetX - padding,
          rectTop = top - padding,
          rectRight = offsetX + textWidth + padding,
          rectBottom = top + textHeight + padding;
      canvas.drawRRect(
          RRect.fromLTRBR(
              rectLeft, rectTop, rectRight, rectBottom, const Radius.circular(2)),
          nowPricePaint);
      canvas.drawRRect(
          RRect.fromLTRBR(
              rectLeft, rectTop, rectRight, rectBottom, const Radius.circular(2)),
          nowPriceFillPainter);
      tp?.paint(canvas, Offset(offsetX, top));
      tpCountDown?.paint(
          canvas,
          Offset(rectRight - padding - tpCountDown.width,
              top + (tp?.height ?? 0) + padding));
    }

    /// 画最卖1 买1的盘口图
    if (buyer1stPrice != null && seller1stPrice != null && lastOneIsShowing) {
      if (seller1stPaint == null) {
        seller1stPaint = Paint()..color = this.chartColors.dnColor;
      }
      if (buyer1stPaint == null) {
        buyer1stPaint = Paint()..color = this.chartColors.upColor;
      }
      if (buyerSeller1stTextPainter == null) {
        buyer1stPaint = Paint()..color = this.chartColors.upColor;
      }
      //先画买一卖一文字
      //先画背景和文本
      TextPainter tpSeller1st = getTextPainter(
          "${i18n.sell} ${priceNumFormat(seller1stPrice!)}",
          this.chartColors.sellerBuyer1stTextColor);
      //先画背景和文本
      TextPainter tpBuyer1st = getTextPainter(
          "${i18n.buy} ${priceNumFormat(buyer1stPrice!)}",
          this.chartColors.sellerBuyer1stTextColor);
      // 绘制 卖一 圆角矩形
      final rectWidth = max(tpBuyer1st.width, tpSeller1st.width);
      final sellerRect = Rect.fromLTWH(
          offsetX - padding * 3 - 5 - rectWidth,
          y - tpSeller1st.height - padding * 2,
          rectWidth + padding * 2,
          tpSeller1st.height + padding * 2);
      final sellerRRect = RRect.fromLTRBAndCorners(
        sellerRect.left,
        sellerRect.top,
        sellerRect.right,
        sellerRect.bottom,
        topLeft: const Radius.circular(2),
        topRight: const Radius.circular(2),
        bottomLeft: Radius.zero,
        bottomRight: Radius.zero,
      );
      canvas.drawRRect(sellerRRect, seller1stPaint!);
      // 绘制 买一 圆角矩形
      final buyerRect = Rect.fromLTWH(offsetX - padding * 3 - 5 - rectWidth, y,
          rectWidth + padding * 2, tpSeller1st.height + padding * 2);
      final buyerRRect = RRect.fromLTRBAndCorners(
        buyerRect.left,
        buyerRect.top,
        buyerRect.right,
        buyerRect.bottom,
        bottomLeft: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
        topLeft: Radius.zero,
        topRight: Radius.zero,
      );
      canvas.drawRRect(buyerRRect, buyer1stPaint!);
      tpSeller1st.paint(
          canvas,
          Offset(offsetX - padding * 2 - 5 - rectWidth,
              y - tpSeller1st.height - padding));
      tpBuyer1st.paint(
          canvas, Offset(offsetX - padding * 2 - 5 - rectWidth, y + padding));
    }
  }

  @override
  double? getNowPriceWidth() {
    if (datas == null) {
      return null;
    }
    if (datas!.isEmpty) {
      return null;
    }
    double value = datas!.last.close;

    TextPainter tp = getTextPainter2(
        priceNumFormat(value), this.chartColors.nowPriceTextColor);

    return tp.width;
  }

  late Animation<double> _breathAnimation;
  ///画交叉线（十字星）
  void drawCrossLine(Canvas canvas, Size size) {
    final index = calculateSelectedX(selectX);
    double translateX;
    if (selectionIsInCandle) {
      translateX = getTranslateX(index);
    } else {
      translateX = xToTranslateX(selectX);
    }
    double x = translateXtoX(translateX);
    double y = selectY;
    Paint paintY = Paint()
      ..color = this.chartColors.vCrossColor
      ..strokeWidth = this.chartStyle.vCrossWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    Paint paintX = Paint()
      ..color = this.chartColors.hCrossColor
      ..strokeWidth = this.chartStyle.hCrossWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    drawCrossLineWithConfig(
      canvas,
      size,
      point: Offset(x, y),
      lineXPaint: paintX,
      lineYPaint: paintY,
      drawYLine: isInDrawRect(Offset(selectX, y)) ||
          isInSecondaryRect(Offset(selectX, y)),
      circleRadius: 4,
      circlePaint: Paint()..color = chartColors.crossCenterPointColor,
      opacityCircleRadius: 8,
      opacityCirclePaint: Paint()
        ..color = chartColors.crossCenterPointColor.withOpacity(0.2),
    );
  }

  TextPainter getTextPainter(text, color) {
    if (color == null) {
      color = this.chartColors.defaultTextColor;
    }
    TextSpan span = TextSpan(
        text: "$text",
        style:
            chartStyle.mainChartStyle.defaultTextStyle.copyWith(color: color));
    TextPainter tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout();
    return tp;
  }

  TextPainter getTextPainter2(text, color) {
    if (color == null) {
      color = this.chartColors.defaultTextColor;
    }
    TextSpan span = TextSpan(
        text: "$text",
        style: chartStyle.mainChartStyle.defaultTextStyle
            .copyWith(color: color, fontWeight: FontWeight.w500));
    TextPainter tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout();
    return tp;
  }

  String getDate(int? date) {
    if (showYear) {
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

  double getMainY(double y) => mMainRenderer.getY(y);

  //主图Y轴坐标转换为价格
  double mainYAxisToPrice(double y) => mMainRenderer.yAxisToPrice(y);

  /// 点是否在SecondaryRect中
  bool isInSecondaryRect(Offset point) {
    final rect = mAllSecondaryReact;
    if (rect != null) {
      return isContains(point, rect);
    } else {
      return false;
    }
  }

  /// 点是否在MainRect中
  bool isInMainRect(Offset point) {
    return isContains(point, mMainRect);
  }

  /// 点是否在DrawRect中
  bool isInDrawRect(Offset point) {
    return isContains(point, mDrawRect);
  }

  @override
  Pair<double, double> getMainMaxMinValue(KLineEntity item, int i) {
    double maxPrice, minPrice;
    maxPrice = item.high;
    minPrice = item.low;
    if (hasMA) {
      maxPrice = max(item.high, findMaxMA(item.maValueList ?? [0]));
      minPrice = min(item.low, findMinMA(item.maValueList ?? [0]));
    }
    if (hasBoll && item.up != 0 && item.dn != null) {
      maxPrice = max(item.up ?? 0, item.high);
      minPrice = min(item.dn ?? 0, item.low);
    }
    if (hasSar && item.sar != null) {
      maxPrice = max(maxPrice, item.sar!);
      minPrice = min(minPrice, item.sar!);
    }

    if (hasEma) {
      maxPrice = max(maxPrice, findMaxMA(item.emaValueList ?? [0]));
      minPrice = min(minPrice, findMinMA(item.emaValueList ?? [0]));
    }

    mMainMaxValue = max(mMainMaxValue, maxPrice);
    mMainMinValue = min(mMainMinValue, minPrice);

    if (mMainHighMaxValue < item.high) {
      mMainHighMaxValue = item.high;
      mMainMaxIndex = i;
    }
    if (mMainLowMinValue > item.low) {
      mMainLowMinValue = item.low;
      mMainMinIndex = i;
    }

    if (isLine == true) {
      mMainMaxValue = max(mMainMaxValue, item.close);
      mMainMinValue = min(mMainMinValue, item.close);
    }
    return Pair(maxPrice, minPrice);
  }

  @override
  Pair<double, double> getSingleSecondaryChartMaxMinValue(
      SecondaryState chartType, KLineEntity item, int i) {
    switch (chartType) {
      case SecondaryState.VOL:
        final first =
            max(item.vol, max(item.MA5Volume ?? 0, item.MA10Volume ?? 0));
        final second =
            min(item.vol, min(item.MA5Volume ?? 0, item.MA10Volume ?? 0));
        return Pair(first, second);
      case SecondaryState.MACD:
        if (item.macd != null) {
          final first = max(item.macd!, max(item.dif!, item.dea!));
          final second = min(item.macd!, min(item.dif!, item.dea!));
          return Pair(first, second);
        }
        return Pair(0, 0);
      case SecondaryState.KDJ:
        if (item.d != null) {
          final first = max(item.k ?? 0, max(item.d ?? 0, item.j ?? 0));
          final second = min(item.k ?? 0, min(item.d ?? 0, item.j ?? 0));
          return Pair(first, second);
        }
        return Pair(0, 0);
      case SecondaryState.RSI:
        if (item.rsi != null) {
          final first = findMaxMA(item.rsi ?? [0]);
          final second = findMinMA(item.rsi ?? [0]);
          return Pair(first, second);
        }
        return Pair(0, 0);
      case SecondaryState.WR:
        final first = findMaxMA(item.r.map((e) => e ?? 0).toList());
        final second = findMinMA(item.r.map((e) => e ?? 0).toList());
        return Pair(first, second);
      case SecondaryState.OBV:
        if (item.obv != null) {
          return Pair(item.obv!, item.obv!);
        }
        return Pair(0, 0);
      case SecondaryState.StochRSI:
        if (item.stochK != null && item.stochD != null) {
          final first = max(item.stochK ?? 0, item.stochD ?? 0);
          final second = min(item.stochK ?? 0, item.stochD ?? 0);
          return Pair(first, second);
        }
        return Pair(0, 0);
      default:
        return Pair(0, 0);
    }
  }

  @override
  void drawOrders(canvas) {
    _drawCurrentOrders(canvas);
    _drawCurrentPositions(canvas);
  }

  void _drawCurrentPositions(canvas) {
    if (chartStyle.mainChartStyle.showPosition && currentPositions != null) {
      for (int i = 0; i < currentPositions!.length; i++) {
        _drawSinglePositions(currentPositions![i], canvas);
      }
    }
  }

  void _drawCurrentOrders(Canvas canvas) {
    if (chartStyle.mainChartStyle.showCurrentOrder && currentOrders != null) {
      for (int i = 0; i < currentOrders!.length; i++) {
        _drawSingleOrder(currentOrders![i], canvas);
      }
    }
  }

  void _drawSinglePositions(PositionEntity position, Canvas canvas) {
    final padding = 2;
    var pnlColor = chartColors.upColor;
    if (position.isPositive == -1) {
      pnlColor = chartColors.dnColor;
    } else if (position.isPositive == 1) {
      pnlColor = chartColors.upColor;
    } else if (position.isPositive == 0) {
      pnlColor = chartColors.normalColor;
    }

    var directionColor = position.orderDirection == OrderDirection.buy
        ? chartColors.upColor
        : chartColors.dnColor;

    var offsetY = getMainY(position.price);
    if (offsetY > mMainRect.bottom || offsetY < mMainRect.top) {
      return;
    }

    // 价格
    final priceTP =
        getTextPainter(priceNumFormat(position.price), directionColor);
    final textWidth = priceTP.width;
    final textH = priceTP.height;
    final offsetX = mWidth - textWidth - 5;
    final priceRRect = RRect.fromLTRBR(
        offsetX - padding,
        offsetY - textH / 2 - padding,
        offsetX + padding + textWidth,
        offsetY + textH / 2 + padding,
        const Radius.circular(2));
    canvas.drawRRect(
        priceRRect,
        Paint()
          ..style = PaintingStyle.fill
          ..color = chartColors.bgColor);
    canvas.drawRRect(
        priceRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = this.chartStyle.mainChartStyle.nowPriceLineWidth
          ..color = directionColor);
    priceTP.paint(canvas, Offset(offsetX, offsetY - textH / 2));

    // 未实现盈亏
    final pnlTP =
        getTextPainter("${position.pnlTitle} ${position.pnl}", Colors.white);
    final textPnlWidth = pnlTP.width;
    final textPnlH = pnlTP.height;

    // 数量
    final amountTP = getTextPainter(position.amount, directionColor);
    final textAmountWidth = amountTP.width;
    final textAmountH = pnlTP.height;

    final height = max(textPnlH, textAmountH);

    final pnlOffsetX = 5.0 + padding;
    canvas.drawRRect(
        RRect.fromLTRBAndCorners(
            pnlOffsetX - padding,
            offsetY - (height + 1) / 2 - padding,
            pnlOffsetX + padding + textPnlWidth,
            offsetY + (height + 1) / 2 + padding,
            topLeft: const Radius.circular(2),
            topRight: Radius.zero,
            bottomRight: Radius.zero,
            bottomLeft: const Radius.circular(2)),
        Paint()
          ..style = PaintingStyle.fill
          ..color = pnlColor);
    pnlTP.paint(canvas, Offset(pnlOffsetX, offsetY - (height + 1) / 2));

    final amountOffsetX = 5.0 + padding * 3 + textPnlWidth;
    final amountRRect = RRect.fromLTRBAndCorners(
        amountOffsetX - padding,
        offsetY - height / 2 - padding,
        amountOffsetX + padding + textAmountWidth,
        offsetY + height / 2 + padding,
        topRight: const Radius.circular(2),
        topLeft: Radius.zero,
        bottomLeft: Radius.zero,
        bottomRight: const Radius.circular(2));
    canvas.drawRRect(
        amountRRect,
        Paint()
          ..style = PaintingStyle.fill
          ..color = chartColors.bgColor);
    canvas.drawRRect(
        amountRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = this.chartStyle.mainChartStyle.nowPriceLineWidth
          ..color = directionColor);
    amountTP.paint(canvas, Offset(amountOffsetX, offsetY - height / 2));

    // 画虚横线
    double startX = amountOffsetX + padding * 2 + textAmountWidth;
    final maxWidth = mWidth - textWidth - 5 - padding * 2;
    final dashLength = this.chartStyle.mainChartStyle.nowPriceLineLength;
    final dashSpace = this.chartStyle.mainChartStyle.nowPriceLineSpan;
    final dashPaint = Paint()..color = directionColor;
    while (startX < maxWidth) {
      canvas.drawLine(Offset(startX, offsetY),
          Offset(startX + dashLength, offsetY), dashPaint);
      startX += (dashLength + dashSpace);
    }
  }

  void _drawSingleOrder(CurrentOrderEntity order, Canvas canvas) {
    final padding = 2, dotLenth = 50;
    final color = order.orderType == OrderDirection.buy
        ? chartColors.upColor
        : chartColors.dnColor;

    var offsetY = getMainY(order.price);
    if (offsetY > mMainRect.bottom || offsetY < mMainRect.top) {
      return;
    }

    final priceTP = getTextPainter(priceNumFormat(order.price), color);
    final textWidth = priceTP.width;
    final textH = priceTP.height;
    final offsetX = mWidth - textWidth - 5;

    final bgPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = chartColors.bgColor;

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = this.chartStyle.mainChartStyle.nowPriceLineWidth
      ..color = color;

    canvas.drawRRect(
        RRect.fromLTRBR(
            offsetX - padding,
            offsetY - textH / 2 - padding,
            offsetX + padding + textWidth,
            offsetY + textH / 2 + padding,
            const Radius.circular(2)),
        bgPaint);

    canvas.drawRRect(
        RRect.fromLTRBR(
            offsetX - padding,
            offsetY - textH / 2 - padding,
            offsetX + padding + textWidth,
            offsetY + textH / 2 + padding,
            const Radius.circular(2)),
        borderPaint);

    priceTP.paint(canvas, Offset(offsetX, offsetY - textH / 2));
    // 绘制 数量
    final amountTp =
        getTextPainter("${order.orderName} ${order.amount}", color);
    final amountTextWidth = amountTp.width;
    final amountTextHeight = amountTp.height;
    final amountOffsetX = offsetX - padding * 2 - dotLenth - amountTextWidth;

    canvas.drawRRect(
        RRect.fromLTRBR(
            amountOffsetX - padding,
            offsetY - amountTextHeight / 2 - padding,
            amountOffsetX + padding + amountTextWidth,
            offsetY + amountTextHeight / 2 + padding,
            const Radius.circular(2)),
        bgPaint);

    canvas.drawRRect(
        RRect.fromLTRBR(
            amountOffsetX - padding,
            offsetY - amountTextHeight / 2 - padding,
            amountOffsetX + padding + amountTextWidth,
            offsetY + amountTextHeight / 2 + padding,
            const Radius.circular(2)),
        borderPaint);

    amountTp.paint(
        canvas, Offset(amountOffsetX, offsetY - amountTextHeight / 2));
    // 画虚横线
    double startX = offsetX - padding - dotLenth;
    final maxWidth = mWidth - textWidth - 5 - padding * 2;
    final dashLength = this.chartStyle.mainChartStyle.nowPriceLineLength;
    final dashSpace = this.chartStyle.mainChartStyle.nowPriceLineSpan;
    final dashPaint = Paint()..color = color;
    while (startX < maxWidth) {
      canvas.drawLine(Offset(startX, offsetY),
          Offset(startX + dashLength, offsetY), dashPaint);
      startX += (dashLength + dashSpace);
    }
  }

  /// 画交叉线
  /// [point] 交叉点
  /// [drawYLine] 是否绘制横线，默认绘制
  /// [lineXPaint] 纵线条的 paint
  /// [lineYPaint] 横线条的 paint
  /// [circleRadius] 中心圈的半径
  /// [circlePaint] 中心圈的 paint
  /// [opacityCircleRadius] 中心透明圈的半径，为 null 时不绘制
  /// [opacityCirclePaint] 中心透明圈的 paint
  void drawCrossLineWithConfig(
    Canvas canvas,
    Size size, {
    required Offset point,
    bool drawYLine = true,
    bool showMagnet = false,
    required Paint lineXPaint,
    required Paint lineYPaint,
    required double circleRadius,
    required Paint circlePaint,
    double? opacityCircleRadius,
    Paint? opacityCirclePaint,
  }) {
    // 纵线
    final vDottedWidth = chartStyle.vCrossDottedWidth;
    final vSpace = chartStyle.vCrossSpaceWidth;
    var vStartY = 0.0;
    var vMaxY = size.height - mBottomPadding;
    final vPath = Path()
      ..moveTo(point.dx, vStartY)
      ..lineTo(point.dx, vMaxY);
    final vDashPath =
        dashPath(vPath, dashWidth: vDottedWidth, dashSpace: vSpace);
    canvas.drawPath(vDashPath, lineXPaint);

    // 横线
    if (drawYLine) {
      final hDottedWidth = chartStyle.hCrossDottedWidth;
      final hSpace = chartStyle.hCrossSpaceWidth;
      var hStartX = 0.0;
      var hMaxX = mWidth;
      final hPath = Path()
        ..moveTo(hStartX, point.dy)
        ..lineTo(hMaxX, point.dy);
      final hDashPath =
          dashPath(hPath, dashWidth: hDottedWidth, dashSpace: hSpace);
      canvas.drawPath(hDashPath, lineYPaint);
    }

    // 中心点
    canvas.drawCircle(point, circleRadius, circlePaint);

    // 中心呼吸点
    // if (breathingPainter == null) {
    //   breathingPainter = BreathingPainter(
    //       breathValue: breathValue,
    //       center: point,
    //       color: this.chartColors.bgColor
    //   );
    // }
    // breathingPainter?.paint(canvas, size);

    // 中心点虚点
    if (opacityCircleRadius != null && opacityCirclePaint != null) {
      canvas.drawCircle(point, opacityCircleRadius, opacityCirclePaint);
    }
    if (showMagnet) {
      final image = magnet;
      if (image != null) {
        canvas.drawImageRect(image, const Rect.fromLTWH(0, 0, 72, 72),
            Rect.fromLTWH(point.dx, point.dy, 24, 24), Paint());
      }
    }
  }

  /// 画交叉线数值
  /// [point] 交叉点
  /// [drawDate] 是否绘制日期
  /// [horizontalPadding] 横向间距
  /// [verticalPadding] 纵向间距
  /// [textColor] 字体颜色
  /// [backgroundPaint] 背景色
  void drawCrossLineTextWithConfig(
    Canvas canvas,
    Size size, {
    required Offset point,
    double? orangePrice,
    int? orangeTime,
    required BaseChartRenderer? renderer,
    bool drawDate = true,
    double horizontalPadding = 5,
    double verticalPadding = 3,
    required Color textColor,
    required Paint backgroundPaint,
  }) {
    double textHeight;
    double textWidth;
    double x;
    double y;
    // 绘制 Y 轴价格
    if (renderer != null) {
      final price = orangePrice ?? renderer.yAxisToPrice(point.dy);
      TextPainter tp = getTextPainter(priceNumFormat(price), textColor);
      textHeight = tp.height;
      textWidth = tp.width;
      x = mWidth - 2 - textWidth - 2 * horizontalPadding;
      if (point.dy < 2) {
        y = 2;
      } else if (point.dy >
          renderer.chartRect.bottom - 2 - textHeight - 2 * verticalPadding) {
        y = renderer.chartRect.bottom - 2;
      } else {
        y = point.dy - textHeight / 2 - verticalPadding;
      }
      final rect = RRect.fromLTRBR(x, y, mWidth - 2,
          y + textHeight + 2 * verticalPadding, const Radius.circular(2));
      canvas.drawRRect(rect, backgroundPaint);
      tp.paint(canvas, Offset(x + horizontalPadding, y + verticalPadding));
    }

    // 绘制 X 轴时间
    if (drawDate) {
      final timestamp = orangeTime ?? xToTimestamp(point.dx);
      TextPainter tp = getTextPainter(getDate(timestamp), textColor);
      textHeight = tp.height;
      textWidth = tp.width;
      y = size.height - 2 - textHeight - 2 * verticalPadding;
      if (point.dx < textWidth / 2 + horizontalPadding + 2) {
        x = 2;
      } else if (mWidth - point.dx < textWidth / 2 + horizontalPadding + 2) {
        x = mWidth - 2 - textWidth - 2 * horizontalPadding;
      } else {
        x = point.dx - textWidth / 2 - horizontalPadding;
      }
      final rect = RRect.fromLTRBR(x, y, x + textWidth + 2 * horizontalPadding,
          y + textHeight + 2 * verticalPadding, const Radius.circular(2));
      canvas.drawRRect(rect, backgroundPaint);
      tp.paint(canvas, Offset(x + horizontalPadding, y + verticalPadding));
    }
  }

  @override
  void drawCustomLines(Canvas canvas, Size size) {
    final customList = customLines;
    if (customList != null) {
      final renderers =
          customList.map((e) => BaseDrawingRenderer.build(e, this)).toList();
      for (var renderer in renderers) {
        renderer.draw(canvas, size);
      }
      customLineRenderers = renderers;
    }
  }

  /// 选中的点在哪条画线上
  DrawingEntity? drawLineAtPoint(Offset point) {
    final customRenderers = customLineRenderers;
    if (customRenderers != null) {
      final renderers = customRenderers.reversed.toList();
      final pointDistances =
          renderers.map((e) => e.isClickNearDrewLine(point)).toList();
      final minValue = pointDistances.reduce((value, element) =>
          (value.second ?? double.maxFinite) <
                  (element.second ?? double.maxFinite)
              ? value
              : element);
      if (minValue.first) {
        for (var i = 0; i < pointDistances.length; i++) {
          final pointDistance = pointDistances[i];
          if (pointDistance.second == minValue.second) {
            return renderers[i].drawingEntity;
          }
        }
      }
    }
    return null;
  }

  /// 时间间隔
  int get stepTime {
    var value = timePeriodMilliseconds ?? 0;
    final mData = datas;
    if (mData != null && mData.length > 1) {
      int firstTime = mData.first.time ?? 0;
      int secondTime = mData[1].time ?? 0;
      value = secondTime - firstTime;
    }
    return value;
  }

  /// x转时间戳
  int xToTimestamp(double value) {
    final timestampUnit = stepTime / mPointWidth;
    return (mStartTimestamp + value * timestampUnit).toInt();
  }

  /// 时间戳转x
  double timestampToX(int value) {
    final timestampUnit = stepTime / mPointWidth;
    return (value - mStartTimestamp) / timestampUnit;
  }

  /// 中心点数据
  Pair<int, double> get centerData {
    final time = xToTimestamp(mWidth / 2);
    final value = mMainMinValue + (mMainMaxValue - mMainMinValue) / 2;
    return Pair(time, value);
  }

  /// x 变动对应的 timestamp 变动值
  int dxToTimestamp(double value) {
    final timestampUnit = stepTime / mPointWidth;
    return (timestampUnit * value).toInt();
  }

  /// y 变动对应的 value 变动值
  double dyToMainValue(double value) {
    final valueUnit = (mMainMaxValue - mMainMinValue) / mMainRect.height;
    return valueUnit * value;
  }

  /// draw 的最大 value
  double get drawMaxValue => mMainRenderer.yAxisToPrice(mDrawTopPadding);

  /// draw 的最小 value
  double get drawMinValue => mMainRenderer.yAxisToPrice(mDrawRect.bottom);

  /// 点值转为坐标
  Offset convertToMainPoint(ChartPointEntity entity) =>
      Offset(timestampToX(entity.time), mMainRenderer.getY(entity.value));

}
