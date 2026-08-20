import 'package:flutter/material.dart';

import '../flutter_k_chart.dart';

class SecondaryRenderer extends BaseChartRenderer<MACDEntity> {
  late double mMACDWidth;
  final ChartStyle chartStyle;
  final SecondaryState state;
  final ChartColors chartColors;
  final double scaleX;
  final I18nNumFormat priceNumFormat;
  final I18nFixedNumberFormat fixedNumFormat;
  final List<IIndicatorSetting> indicators;
  final Rect mainRect;

  SecondaryRenderer(
      this.mainRect,
      double maxValue,
      double minValue,
      double topPadding,
      this.state,
      this.chartStyle,
      this.chartColors,
      this.scaleX,
      this.priceNumFormat,
      this.fixedNumFormat,
      this.indicators)
      : super(
            chartRect: Rect.fromLTRB(
                mainRect.left,
                mainRect.top + chartStyle.secondaryChartStyle.paddingTop,
                mainRect.right,
                mainRect.bottom),
            maxValue: maxValue,
            minValue: minValue,
            topPadding: topPadding,
            gridColor: chartColors.gridColor) {
    mMACDWidth = this.chartStyle.secondaryChartStyle.macdWidth;
  }

  @override
  void drawChart(MACDEntity lastPoint, MACDEntity curPoint, double lastX,
      double curX, Size size, Canvas canvas) {
    final setting = indicators.first;
    switch (state) {
      case SecondaryState.MACD:
        drawMACD(curPoint, canvas, curX, lastPoint, lastX);
        break;
      case SecondaryState.KDJ:
        final setting = indicators.first as KDJIndicatorSetting;
        drawLine(lastPoint.k, curPoint.k, canvas, lastX, curX, setting.kColor);
        drawLine(lastPoint.d, curPoint.d, canvas, lastX, curX, setting.dColor);
        drawLine(lastPoint.j, curPoint.j, canvas, lastX, curX, setting.jColor);
        break;
      case SecondaryState.RSI:
        for (int i = 0; i < indicators.length; i++) {
          drawLine(lastPoint.rsi?[i], curPoint.rsi?[i], canvas, lastX, curX,
              (indicators[i] as RSIIndicatorSetting).color);
        }
        break;
      case SecondaryState.WR:
        for (int i = 0; i < indicators.length; i++) {
          final setting = indicators[i] as WRIndicatorSetting;
          drawLine(lastPoint.r[i], curPoint.r[i], canvas, lastX, curX,
              setting.color);
        }
        break;
      case SecondaryState.OBV:
        final setting = indicators.first as OBVIndicatorSetting;
        drawLine(
            lastPoint.obv, curPoint.obv, canvas, lastX, curX, setting.color);
        break;
      case SecondaryState.StochRSI:
        final setting = indicators.first as StochRSIIndicatorSetting;
        drawLine(lastPoint.stochK, curPoint.stochK, canvas, lastX, curX,
            setting.kColor);
        drawLine(lastPoint.stochD, curPoint.stochD, canvas, lastX, curX,
            setting.dColor);
        break;
      default:
        break;
    }
  }

  void drawMACD(MACDEntity curPoint, Canvas canvas, double curX,
      MACDEntity lastPoint, double lastX) {
    final macd = curPoint.macd ?? 0;
    double macdY = getY(macd);
    double r = mMACDWidth * scaleX / 2;
    double zeroy = getY(0);
    if (macd > 0) {
      canvas.drawRect(Rect.fromLTRB(curX - r, macdY, curX + r, zeroy),
          chartPaint..color = this.chartColors.upColor);
    } else {
      canvas.drawRect(Rect.fromLTRB(curX - r, zeroy, curX + r, macdY),
          chartPaint..color = this.chartColors.dnColor);
    }
    final setting = indicators.first as MACDIndicatorSetting;
    if (lastPoint.dif != 0) {
      drawLine(
          lastPoint.dif, curPoint.dif, canvas, lastX, curX, setting.difColor);
    }
    if (lastPoint.dea != 0) {
      drawLine(
          lastPoint.dea, curPoint.dea, canvas, lastX, curX, setting.deaColor);
    }
  }

  /// 画指标显示
  @override
  void drawText(Canvas canvas, MACDEntity data, double x) {
    List<TextSpan>? children;
    final setting = indicators.first;
    switch (state) {
      case SecondaryState.MACD:
        if (setting is MACDIndicatorSetting) {
          final macdS = setting;
          children = [
            if (data.dif != 0)
              TextSpan(
                  text: "DIF: ${priceNumFormat(data.dif ?? 0)}    ",
                  style: chartStyle.secondaryChartStyle.defaultTextStyle
                      .copyWith(color: setting.difColor)),
            if (data.dea != 0)
              TextSpan(
                  text: "DEA: ${priceNumFormat(data.dea ?? 0)}    ",
                  style: chartStyle.secondaryChartStyle.defaultTextStyle
                      .copyWith(color: setting.deaColor)),
            if (data.macd != 0)
              TextSpan(
                  text: "MACD: ${priceNumFormat(data.macd ?? 0)}    ",
                  style: chartStyle.secondaryChartStyle.defaultTextStyle
                      .copyWith(color: setting.macdColor)),
          ];
        }

        break;
      case SecondaryState.KDJ:
        if (data.macd != 0 && setting is KDJIndicatorSetting) {
          children = [
            TextSpan(
                text: "K: ${priceNumFormat(data.k ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: setting.kColor)),
            if (data.dif != 0)
              TextSpan(
                  text: "D: ${priceNumFormat(data.d ?? 0)}    ",
                  style: chartStyle.secondaryChartStyle.defaultTextStyle
                      .copyWith(color: setting.dColor)),
            if (data.dea != 0)
              TextSpan(
                  text: "J: ${priceNumFormat(data.j ?? 0)}    ",
                  style: chartStyle.secondaryChartStyle.defaultTextStyle
                      .copyWith(color: setting.jColor)),
          ];
        }
        break;
      case SecondaryState.RSI:
        children = [];
        for (int i = 0; i < indicators.length; i++) {
          if (indicators[i] is RSIIndicatorSetting &&
              (data.rsi?.length ?? 0) > i) {
            final e = indicators[i] as RSIIndicatorSetting;
            children.add(TextSpan(
                text:
                    "RSI(${e.value}): ${priceNumFormat(data.rsi?[i] ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: e.color)));
          }
        }
        break;
      case SecondaryState.WR:
        children = [];
        for (int i = 0; i < indicators.length; i++) {
          if (indicators[i] is WRIndicatorSetting && data.r.length > i) {
            final e = indicators[i] as WRIndicatorSetting;
            children.add(TextSpan(
                text: "WR(${e.value}): ${priceNumFormat(data.r[i] ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: e.color)));
          }
        }

        break;
      case SecondaryState.OBV:
        if (setting is OBVIndicatorSetting) {
          children = [
            TextSpan(
                text: "OBV: ${priceNumFormat(data.obv ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: setting.color)),
          ];
        }
        break;
      case SecondaryState.StochRSI:
        if (setting is StochRSIIndicatorSetting) {
          children = [
            TextSpan(
                text: "STOCHRSI: ${priceNumFormat(data.stochK ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: setting.kColor)),
            TextSpan(
                text: "MASTOCHRSI: ${priceNumFormat(data.stochD ?? 0)}    ",
                style: chartStyle.secondaryChartStyle.defaultTextStyle
                    .copyWith(color: setting.dColor)),
          ];
        }
        break;
      default:
        break;
    }
    TextPainter tp = TextPainter(
        text: TextSpan(children: children ?? []),
        textDirection: TextDirection.ltr);
    tp.layout(maxWidth: chartRect.width);
    tp.paint(canvas, Offset(x, mainRect.top + 5));
  }

  @override
  void drawVerticalText(canvas, textStyle, int gridRows) {
    final TextSpan maxTpText;
    final TextSpan minTpText;
    switch (state) {
      case SecondaryState.MACD:
        maxTpText =
            TextSpan(text: "${priceNumFormat(maxValue)}", style: textStyle);
        minTpText =
            TextSpan(text: "${priceNumFormat(minValue)}", style: textStyle);
        break;

      default:
        maxTpText =
            TextSpan(text: "${fixedNumFormat(maxValue, 1)}", style: textStyle);
        minTpText = TextSpan(
            text:
                "${fixedNumFormat(minValue == double.maxFinite ? 0 : minValue, 1)}",
            style: textStyle);
        break;
    }
    TextPainter maxTp =
        TextPainter(text: maxTpText, textDirection: TextDirection.ltr);
    maxTp.layout();
    TextPainter minTp =
        TextPainter(text: minTpText, textDirection: TextDirection.ltr);
    minTp.layout();

    maxTp.paint(canvas, Offset(chartRect.width - maxTp.width, chartRect.top));
    minTp.paint(canvas,
        Offset(chartRect.width - minTp.width, chartRect.bottom - minTp.height));
  }

  @override
  void drawGrid(Canvas canvas, int gridRows, int gridColumns) {
    canvas.drawLine(Offset(0, chartRect.bottom),
        Offset(chartRect.width, chartRect.bottom), gridPaint);
  }
}
