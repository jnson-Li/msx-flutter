import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../flutter_k_chart.dart';

enum VerticalTextAlignment { left, right }

class MainRenderer extends BaseChartRenderer<CandleEntity> {
  late double mCandleWidth;
  late double mCandleLineWidth;
  bool isLine;

  // 历史订单
  final List<HistoryOrderEntity>? historyOrders;

  //绘制的内容区域
  late Rect _contentRect;
  double _contentPadding = 5.0;
  final List<MainState> mainCharts;
  final ChartStyle chartStyle;
  final ChartColors chartColors;
  final double mLineStrokeWidth = 1.0;
  final I18nNumFormat priceNumFormat;
  final CandleType candleType;
  double scaleX;
  late Paint mLinePaint;
  final VerticalTextAlignment verticalTextAlignment;
  static const double _axisEdgePadding = 5;
  static const double _indicatorAxisGap = 4;
  double _priceAxisWidth = 0;
  var hasMA = false, hasEma = false, hasBoll = false, hasSar = false;

  Paint sarPainter = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.high
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke
    ..color = Colors.red;

  // 当前K线时间周期
  final int? timePeriodMilliseconds;

  /// draw 上 padding
  final double mDrawTopPadding;

  final Rect drawRect;

  MainRenderer(
    Rect mainRect,
    double maxValue,
    double minValue,
    double topPadding,
    this.candleType,
    this.isLine,
    this.chartStyle,
    this.chartColors,
    this.scaleX,
    this.verticalTextAlignment,
    this.priceNumFormat,
    this.mainCharts,
    this.historyOrders,
    this.timePeriodMilliseconds,
    this.mDrawTopPadding,
    this.drawRect,
  ) : super(
            chartRect: mainRect,
            maxValue: maxValue,
            minValue: minValue,
            topPadding: topPadding,
            gridColor: chartColors.gridColor) {
    mCandleWidth = this.chartStyle.mainChartStyle.candleWidth * scaleX;
    mCandleLineWidth = this.chartStyle.mainChartStyle.candleLineWidth;
    mLinePaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = mLineStrokeWidth
      ..color = this.chartColors.kLineColor;
    _contentRect = Rect.fromLTRB(
        chartRect.left,
        chartRect.top + _contentPadding,
        chartRect.right,
        chartRect.bottom - _contentPadding);
    if (maxValue == minValue) {
      maxValue *= 1.5;
      minValue /= 2;
    }
    scaleY = _contentRect.height / (maxValue - minValue);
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
  }

  @override
  void drawText(Canvas canvas, CandleEntity data, double x) {
    final spans = MainIndicatorUtils.createTextSpan(
        data, chartStyle.mainChartStyle, mainCharts, priceNumFormat);
    if (spans.isEmpty) return;

    // 刻度先于指标绘制，按本帧实际字宽为价格轴腾出空间。
    // MA 等指标在剩余宽度内换行，并裁掉可能越出图例区域的字形。
    final axisInset = _priceAxisWidth == 0
        ? 0.0
        : _priceAxisWidth + _axisEdgePadding + _indicatorAxisGap;
    final axisOnLeft = verticalTextAlignment == VerticalTextAlignment.left;
    final left = axisOnLeft ? math.max(x, axisInset) : x;
    final right = chartRect.width - (axisOnLeft ? 0.0 : axisInset);
    if (right <= left) return;
    final tp = TextPainter(
        text: TextSpan(children: spans), textDirection: TextDirection.ltr)
      ..layout(maxWidth: right - left);
    final top = chartRect.top - topPadding + 5;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(left, top, right, top + tp.height));
    tp.paint(canvas, Offset(left, top));
    canvas.restore();
    tp.dispose();
  }

  @override
  void drawChart(CandleEntity lastPoint, CandleEntity curPoint, double lastX,
      double curX, Size size, Canvas canvas) {
    if (isLine) {
      // 改为 drawPolylineV2
      // drawPolyline(lastPoint.close, curPoint.close, canvas, lastX, curX);
    } else {
      drawCandle(curPoint, canvas, curX);
    }
    if (hasMA) {
      drawMaLine(lastPoint, curPoint, canvas, lastX, curX);
    }
    if (hasBoll) {
      drawBollLine(lastPoint, curPoint, canvas, lastX, curX);
    }

    if (hasEma) {
      drawEMALine(lastPoint, curPoint, canvas, lastX, curX);
    }
    if (hasSar) {
      drawSAR(lastPoint, curPoint, canvas, lastX, curX);
    }

    /// 绘制 历史订单
    _drawHistoryOrder(lastPoint, curPoint, curX, canvas);
  }

  Shader? mLineFillShader;
  Path? mLinePath, mLineFillPath;
  Paint mLineFillPaint = Paint()
    ..style = PaintingStyle.fill
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;

  drawPolylineV2(Canvas canvas, List<double> prices, List<double> xs) {
    if (!isLine) return;
    mLinePath ??= Path();
    mLineFillPath ??= Path();
    //画阴影
    mLineFillShader ??= LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      tileMode: TileMode.clamp,
      colors: [
        this.chartColors.lineFillColor,
        this.chartColors.lineFillInsideColor
      ],
    ).createShader(Rect.fromLTRB(
        chartRect.left, chartRect.top, chartRect.right, chartRect.bottom));
    mLineFillPaint..shader = mLineFillShader;

    if (prices.length > 1) {
      final endX = xs[prices.length - 1];
      for (int i = 0; i < prices.length; i++) {
        var curX = xs[i], curPrice = prices[i], curY = getY(curPrice);
        if (i == 0) {
          mLinePath!.moveTo(curX, curY);
          mLineFillPath!.moveTo(curX, chartRect.height + chartRect.top);
          mLineFillPath!.lineTo(curX, curY);
        } else {
          mLinePath!.lineTo(curX, curY);
          mLineFillPath!.lineTo(curX, curY);
        }
      }
      mLineFillPath!.lineTo(endX, chartRect.height + chartRect.top);
      mLineFillPath!.close();

      canvas.drawPath(mLineFillPath!, mLineFillPaint);
      mLineFillPath!.reset();

      canvas.drawPath(
          mLinePath!,
          mLinePaint
            ..strokeCap = StrokeCap.round
            ..strokeWidth = (mLineStrokeWidth / scaleX).clamp(0.1, 1.0));
      mLinePath!.reset();
    }
  }

  //画折线图
  ///// 这个方法绘制效率 很低 改为drawPolylineV2
  @deprecated
  drawPolyline(double lastPrice, double curPrice, Canvas canvas, double lastX,
      double curX) {
    mLinePath ??= Path();
    if (lastX == curX) lastX = 0; //起点位置填充
    mLinePath!.moveTo(lastX, getY(lastPrice));
    mLinePath!.cubicTo((lastX + curX) / 2, getY(lastPrice), (lastX + curX) / 2,
        getY(curPrice), curX, getY(curPrice));

    //画阴影
    mLineFillShader ??= LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      tileMode: TileMode.clamp,
      colors: [
        this.chartColors.lineFillColor,
        this.chartColors.lineFillInsideColor
      ],
    ).createShader(Rect.fromLTRB(
        chartRect.left, chartRect.top, chartRect.right, chartRect.bottom));
    mLineFillPaint..shader = mLineFillShader;

    mLineFillPath ??= Path();

    mLineFillPath!.moveTo(lastX, chartRect.height + chartRect.top);
    mLineFillPath!.lineTo(lastX, getY(lastPrice));
    mLineFillPath!.cubicTo((lastX + curX) / 2, getY(lastPrice),
        (lastX + curX) / 2, getY(curPrice), curX, getY(curPrice));
    mLineFillPath!.lineTo(curX, chartRect.height + chartRect.top);
    mLineFillPath!.close();

    canvas.drawPath(mLineFillPath!, mLineFillPaint);
    mLineFillPath!.reset();

    canvas.drawPath(mLinePath!,
        mLinePaint..strokeWidth = (mLineStrokeWidth / scaleX).clamp(0.1, 1.0));
    mLinePath!.reset();
  }

  void drawMaLine(CandleEntity lastPoint, CandleEntity curPoint, Canvas canvas,
      double lastX, double curX) {
    for (int i = 0; i < (curPoint.maValueList?.length ?? 0); i++) {
      if ((lastPoint.maValueList?.length ?? 0) > i &&
          lastPoint.maValueList?[i] != 0) {
        drawLine(lastPoint.maValueList?[i], curPoint.maValueList?[i], canvas,
            lastX, curX, this.chartStyle.mainChartStyle.maSettings[i].color);
      }
    }
  }

  void drawBollLine(CandleEntity lastPoint, CandleEntity curPoint,
      Canvas canvas, double lastX, double curX) {
    if (lastPoint.up != 0) {
      drawLine(lastPoint.up, curPoint.up, canvas, lastX, curX,
          this.chartStyle.mainChartStyle.bollIndicatorSetting.mdColor);
    }
    if (lastPoint.mb != 0) {
      drawLine(lastPoint.mb, curPoint.mb, canvas, lastX, curX,
          this.chartStyle.mainChartStyle.bollIndicatorSetting.upColor);
    }
    if (lastPoint.dn != 0) {
      drawLine(lastPoint.dn, curPoint.dn, canvas, lastX, curX,
          this.chartStyle.mainChartStyle.bollIndicatorSetting.dnColor);
    }
  }

  void drawSAR(CandleEntity lastPoint, CandleEntity curPoint, Canvas canvas,
      double lastX, double curX) {
    if (curPoint.sar != null && curPoint.sarIsUp != null && curPoint.sar != 0) {
      canvas
        ..drawCircle(
            Offset(curX, getY(curPoint.sar!)),
            2,
            sarPainter
              ..strokeWidth = 1
              ..color = curPoint.sarIsUp!
                  ? this.chartStyle.mainChartStyle.sarIndicatorSetting.upColor
                  : this.chartStyle.mainChartStyle.sarIndicatorSetting.downColor
              ..style = PaintingStyle.stroke);
    }
  }

  void drawEMALine(CandleEntity lastPoint, CandleEntity curPoint, Canvas canvas,
      double lastX, double curX) {
    for (int i = 0; i < (curPoint.emaValueList?.length ?? 0); i++) {
      if (lastPoint.emaValueList?[i] != 0) {
        drawLine(lastPoint.emaValueList?[i], curPoint.emaValueList?[i], canvas,
            lastX, curX, this.chartStyle.mainChartStyle.emaSettings[i].color);
      }
    }
  }

  void drawCandle(CandleEntity curPoint, Canvas canvas, double curX) {
    var high = getY(curPoint.high);
    var low = getY(curPoint.low);
    var open = getY(curPoint.open);
    var close = getY(curPoint.close);
    double r = mCandleWidth / 2;
    double lineR = mCandleLineWidth / 2;
    final candleRadius = chartStyle.mainChartStyle.candleRadius;
    if (open >= close) {
      // 实体高度>= CandleLineWidth
      if (open - close < mCandleLineWidth) {
        open = close + mCandleLineWidth;
      }
      chartPaint.color = this.chartColors.upColor;
      if (candleType == CandleType.upStroke ||
          candleType == CandleType.stroke) {
        chartPaint.style = PaintingStyle.stroke;
      } else {
        chartPaint.style = PaintingStyle.fill;
      }
      final rect = Rect.fromLTRB(curX - r, close, curX + r, open);
      if(candleRadius > 0){
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          chartPaint,
        );
      }else{
        canvas.drawRect(rect, chartPaint);
      }
      // canvas.drawRect(
      //     Rect.fromLTRB(curX - r, close, curX + r, open), chartPaint);
      chartPaint.style = PaintingStyle.fill;
      chartPaint.color = chartPaint.color.withOpacity(0.6);
      canvas.drawLine(Offset(curX, high), Offset(curX, close), chartPaint);
      canvas.drawLine(Offset(curX, open), Offset(curX, low), chartPaint);
      // Rect.fromLTRB(curX - lineR, open, curX + lineR, low), chartPaint);
    } else if (close > open) {
      // 实体高度>= CandleLineWidth
      if (close - open < mCandleLineWidth) {
        open = close - mCandleLineWidth;
      }
      chartPaint.color = this.chartColors.dnColor;
      chartPaint.style = PaintingStyle.fill;
      if (candleType == CandleType.downStroke ||
          candleType == CandleType.stroke) {
        chartPaint.style = PaintingStyle.stroke;
      } else {
        chartPaint.style = PaintingStyle.fill;
      }
      final rect = Rect.fromLTRB(curX - r, open, curX + r, close);
      if(candleRadius > 0){
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          chartPaint,
        );
      }else{
        canvas.drawRect(rect, chartPaint);
      }
      // canvas.drawRect(
      //     Rect.fromLTRB(curX - r, open, curX + r, close), chartPaint);
      chartPaint.style = PaintingStyle.fill;
      chartPaint.color = chartPaint.color.withOpacity(0.6);
      canvas.drawLine(Offset(curX, high), Offset(curX, open), chartPaint);
      canvas.drawLine(Offset(curX, close), Offset(curX, low), chartPaint);
    }
  }

  @override
  void drawVerticalText(canvas, textStyle, int gridRows) {
    _priceAxisWidth = 0;
    double rowSpace = drawRect.height / gridRows;
    for (var i = 0; i <= gridRows; ++i) {
      final dy = rowSpace * i + mDrawTopPadding;
      double value = yAxisToPrice(dy);
      TextSpan span =
          TextSpan(text: "${priceNumFormat(value)}", style: textStyle);
      TextPainter tp =
          TextPainter(text: span, textDirection: TextDirection.ltr);
      tp.layout();
      _priceAxisWidth = math.max(_priceAxisWidth, tp.width);

      double offsetX;
      switch (verticalTextAlignment) {
        case VerticalTextAlignment.left:
          offsetX = _axisEdgePadding;
          break;
        case VerticalTextAlignment.right:
          offsetX = chartRect.width - tp.width - _axisEdgePadding;
          break;
      }
      tp.paint(canvas, Offset(offsetX, dy - tp.height - 5));
      tp.dispose();
    }
  }

  @override
  void drawGrid(Canvas canvas, int gridRows, int gridColumns) {
    final int gridRows = 4, gridColumns = 4;
    double rowSpace = drawRect.height / gridRows;
    for (int i = 0; i <= gridRows; i++) {
      final dy = rowSpace * i + mDrawTopPadding;
      canvas.drawLine(Offset(0, dy), Offset(chartRect.width, dy), gridPaint);
    }
    double columnSpace = chartRect.width / gridColumns;
    double xOffset = columnSpace / 2;
    for (int i = 0; i <= columnSpace; i++) {
      double x = columnSpace * i + xOffset;
      canvas.drawLine(Offset(x, 0),
          Offset(x, chartRect.bottom), gridPaint);
    }
  }

  @override
  double getY(double y) {
    return (maxValue - y) * scaleY + _contentRect.top;
  }

  @override
  double yAxisToPrice(double axisY) {
    double result = maxValue - (axisY - _contentRect.top) / scaleY;
    if (result < 0) {
      result = 0;
    }
    return result;
  }

  void _drawHistoryOrder(CandleEntity lastPoint, CandleEntity curPoint,
      double curX, Canvas canvas) {
    var timePeriod = timePeriodMilliseconds;
    // 不止一根K线的时候时间周期通过计算 避免周期切换了 k线还在老数据导致数据错乱
    if (lastPoint.time != null &&
        curPoint.time != null &&
        lastPoint.time != curPoint.time) {
      timePeriod = curPoint.time! - lastPoint.time!;
    }
    if (chartStyle.mainChartStyle.showHistoryOrder &&
        timePeriod != null &&
        curPoint.time != null) {
      bool hasB = false, hasS = false;
      historyOrders?.forEach((element) {
        if (element.time >= curPoint.time! &&
            element.time < curPoint.time! + timePeriod!) {
          if (element.orderType == OrderDirection.sell) {
            hasS = true;
          } else if (element.orderType == OrderDirection.buy) {
            hasB = true;
          }
        }
      });
      if (hasB) {
        _drawBubble(canvas, curX, getY(curPoint.low), OrderDirection.buy);
      }
      if (hasS) {
        _drawBubble(canvas, curX, getY(curPoint.high), OrderDirection.sell);
      }
    }
  }

  Paint? bubblePaint;

  void _drawBubble(
      Canvas canvas, double x, double y, OrderDirection orderDirection) {
    if (bubblePaint == null) {
      bubblePaint = new Paint()
        ..style = PaintingStyle.fill
        ..strokeCap = StrokeCap.round;
    }

    if (orderDirection == OrderDirection.sell) {
      bubblePaint!.color = chartColors.dnColor;
      const txtStyle = TextStyle(fontSize: 10, color: Colors.white, height: 0);
      const ts = TextSpan(text: "S", style: txtStyle);

      final bubbleSellTp =
          TextPainter(text: ts, textDirection: TextDirection.ltr);
      bubbleSellTp.layout();
      final tagWidth = bubbleSellTp.width + 4,
          tagHeight = bubbleSellTp.height + 2;
      final halfTagWidth = tagWidth / 2.0, halfTagHeight = tagHeight / 2.0;
      final center = Offset(x, y - halfTagHeight - 4);

      final path = Path()
        ..moveTo(center.dx - halfTagWidth + 1, center.dy - halfTagHeight)
        ..quadraticBezierTo(center.dx - halfTagWidth, center.dy - halfTagHeight,
            center.dx - halfTagWidth, center.dy - halfTagHeight + 1)
        ..lineTo(center.dx - halfTagWidth, center.dy + 3)
        ..lineTo(center.dx, center.dy + halfTagHeight)
        ..lineTo(center.dx + halfTagWidth, center.dy + 3)
        ..lineTo(center.dx + halfTagWidth, center.dy - halfTagHeight + 1)
        ..quadraticBezierTo(center.dx + halfTagWidth, center.dy - halfTagHeight,
            center.dx + halfTagWidth - 1, center.dy - halfTagHeight)
        ..close();
      canvas.drawPath(path, bubblePaint!);
      bubbleSellTp.paint(
          canvas,
          Offset(center.dx - bubbleSellTp.width / 2,
              center.dy - bubbleSellTp.height / 2 - 1));
    } else if (orderDirection == OrderDirection.buy) {
      bubblePaint!.color = chartColors.upColor;
      const txtStyle =
          TextStyle(fontSize: 10, color: Colors.white, height: 0.0);
      const ts = TextSpan(text: "B", style: txtStyle);
      final bubbleBuyTp =
          TextPainter(text: ts, textDirection: TextDirection.ltr);
      bubbleBuyTp.layout();
      final center = Offset(x, y + bubbleBuyTp.height / 2 + 4);
      // 标签的宽高
      final tagWidth = bubbleBuyTp.width + 4,
          tagHeight = bubbleBuyTp.height + 2;
      final halfTagWidth = tagWidth / 2.0, halfTagHeight = tagHeight / 2.0;
      final path = Path()
        ..moveTo(center.dx - halfTagWidth + 1, center.dy + halfTagHeight)
        ..quadraticBezierTo(center.dx - halfTagWidth, center.dy + halfTagHeight,
            center.dx - halfTagWidth, center.dy + halfTagHeight - 1)
        ..lineTo(center.dx - halfTagWidth, center.dy - 3)
        ..lineTo(center.dx, center.dy - halfTagHeight)
        ..lineTo(center.dx + halfTagWidth, center.dy - 3)
        ..lineTo(center.dx + halfTagWidth, center.dy + halfTagHeight - 1)
        ..quadraticBezierTo(center.dx + halfTagWidth, center.dy + halfTagHeight,
            center.dx + halfTagWidth - 1, center.dy + halfTagHeight)
        ..close();
      canvas.drawPath(path, bubblePaint!);
      bubbleBuyTp.paint(
          canvas,
          Offset(center.dx - bubbleBuyTp.width / 2,
              center.dy - bubbleBuyTp.height / 2 + 1));
    }
  }
}
