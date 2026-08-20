
import 'package:flutter/material.dart';
import 'package:k_chart/flutter_k_chart.dart';

class VolRenderer extends BaseChartRenderer<VolumeEntity> {
  late double mVolWidth;
  final ChartStyle chartStyle;
  final ChartColors chartColors;
  final double scaleX;
  final I18nFixedNumberFormat volNumFormat;

  final Rect mainRect;

  VolRenderer(
      this.mainRect,
      double maxValue,
      double minValue,
      double topPadding,
      this.chartStyle,
      this.chartColors,
      this.scaleX,
      this.volNumFormat)
      : super(
          chartRect: Rect.fromLTRB(
              mainRect.left,
              mainRect.top + chartStyle.secondaryChartStyle.paddingTop,
              mainRect.right,
              mainRect.bottom),
          maxValue: maxValue,
          minValue: minValue,
          topPadding: topPadding,
          gridColor: chartColors.gridColor,
        ) {
    mVolWidth = this.chartStyle.secondaryChartStyle.volWidth * scaleX;
  }

  @override
  void drawChart(VolumeEntity lastPoint, VolumeEntity curPoint, double lastX,
      double curX, Size size, Canvas canvas) {
    double r = mVolWidth / 2;
    double top = getVolY(curPoint.vol);
    double bottom = chartRect.bottom;
    if (curPoint.vol != 0) {
      canvas.drawRect(
          Rect.fromLTRB(curX - r, top, curX + r, bottom),
          chartPaint
            ..color = curPoint.close > curPoint.open
                ? this.chartColors.upColor
                : this.chartColors.dnColor);
    }

    if (lastPoint.MA5Volume != 0) {
      drawLine(lastPoint.MA5Volume, curPoint.MA5Volume, canvas, lastX, curX,
          this.chartStyle.secondaryChartStyle.volSetting.first.color);
    }

    if (lastPoint.MA10Volume != 0) {
      drawLine(lastPoint.MA10Volume, curPoint.MA10Volume, canvas, lastX, curX,
          this.chartStyle.secondaryChartStyle.volSetting[1].color);
    }
  }

  double getVolY(double value) =>
      (maxValue - value) * ((chartRect.height) / maxValue) + chartRect.top;

  @override
  void drawText(Canvas canvas, VolumeEntity data, double x) {
    TextSpan span = TextSpan(
      children: [
        TextSpan(
            text: "VOL:${NumberUtil.format(data.vol, volNumFormat)}    ",
            style: chartStyle.secondaryChartStyle.defaultTextStyle
                .copyWith(color: this.chartColors.volColor)),
        if (data.MA5Volume.notNullOrZero)
          TextSpan(
              text:
                  "MA5:${NumberUtil.format(data.MA5Volume!, volNumFormat)}    ",
              style: chartStyle.secondaryChartStyle.defaultTextStyle.copyWith(
                  color: this
                      .chartStyle
                      .secondaryChartStyle
                      .volSetting
                      .first
                      .color)),
        if (data.MA10Volume.notNullOrZero)
          TextSpan(
              text:
                  "MA10:${NumberUtil.format(data.MA10Volume!, volNumFormat)}    ",
              style: chartStyle.secondaryChartStyle.defaultTextStyle.copyWith(
                  color:
                      this.chartStyle.secondaryChartStyle.volSetting[1].color)),
      ],
    );
    TextPainter tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout();
    tp.height;
    tp.paint(canvas, Offset(x, mainRect.top + 5));
  }

  @override
  void drawVerticalText(canvas, textStyle, int gridRows) {
    TextSpan span = TextSpan(
        text: "${NumberUtil.format(maxValue, volNumFormat)}", style: textStyle);
    TextPainter tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, Offset(chartRect.width - tp.width, chartRect.top));
    TextSpan minSpan = TextSpan(
        text: "${NumberUtil.format(0, volNumFormat)}", style: textStyle);
    TextPainter tpMin =
        TextPainter(text: minSpan, textDirection: TextDirection.ltr);
    tpMin.layout();
    tpMin.paint(canvas,
        Offset(chartRect.width - tpMin.width, chartRect.bottom - tpMin.height));
  }

  @override
  void drawGrid(Canvas canvas, int gridRows, int gridColumns) {
    canvas.drawLine(Offset(0, chartRect.bottom),
        Offset(chartRect.width, chartRect.bottom), gridPaint);
  }
}
