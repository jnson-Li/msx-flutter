// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'package:flutter/material.dart';

import 'package:k_chart/k_chart_widget.dart';
import 'package:k_chart/renderer/index.dart';

import 'index.dart';

/// 指标设置接口
/// 颜色 例如 ma 红色
/// 值 ma 7
///
class IIndicatorSetting {}

class MainChartIndicatorConfig {
  bool hasMA;
  bool hasEMA;
  bool hasBoll;
  bool hasSAR;

  MainChartIndicatorConfig._internal({
    required this.hasMA,
    required this.hasEMA,
    required this.hasBoll,
    required this.hasSAR,
  });

  static MainChartIndicatorConfig fromSettings(
      List<IIndicatorSetting> indicators) {
    var hasMA, hasEMA, hasBoll, hasSAR = false;
    for (var indicator in indicators) {
      if (indicator is MAIndicatorSetting) {
        hasMA = true;
      } else if (indicator is EMAIndicatorSetting) {
        hasEMA = true;
      } else if (indicator is BollIndicatorSetting) {
        hasBoll = true;
      } else if (indicator is SarIndicatorSetting) {
        hasSAR = true;
      }
    }
    return MainChartIndicatorConfig._internal(
        hasMA: hasMA, hasEMA: hasEMA, hasBoll: hasBoll, hasSAR: hasSAR);
  }
}

class SecondaryChartIndicatorConfig {
  bool hasMACD;
  bool hasRSI;
  bool hasOBV;
  bool hasWR;
  bool hasStochRSI;
  bool hasVol;

  SecondaryChartIndicatorConfig._internal(
      {required this.hasMACD,
      required this.hasRSI,
      required this.hasOBV,
      required this.hasWR,
      required this.hasVol,
      required this.hasStochRSI});

  static SecondaryChartIndicatorConfig fromSettings(
      List<IIndicatorSetting> indicators) {
    var hasMACD, hasRSI, hasOBV, hasWR, hasStochRSI, hasVol = false;
    for (var indicator in indicators) {
      if (indicator is MACDIndicatorSetting) {
        hasMACD = true;
      } else if (indicator is RSIIndicatorSetting) {
        hasRSI = true;
      } else if (indicator is WRIndicatorSetting) {
        hasWR = true;
      } else if (indicator is StochRSIIndicatorSetting) {
        hasStochRSI = true;
      } else if (indicator is OBVIndicatorSetting) {
        hasOBV = true;
      } else if (indicator is VolIndicatorSetting) {
        hasVol = true;
      }
    }
    return SecondaryChartIndicatorConfig._internal(
        hasMACD: hasMACD,
        hasOBV: hasOBV,
        hasRSI: hasRSI,
        hasStochRSI: hasStochRSI,
        hasVol: hasVol,
        hasWR: hasWR);
  }
}

class MainIndicatorUtils {
  static List<TextSpan> createTextSpan(
      CandleEntity data,
      MainChartStyle mainChartStyle,
      List<MainState> mainCharts,
      I18nNumFormat numFormat) {
    List<TextSpan> result = [];
    for (int i = 0; i < mainCharts.length; i++) {
      if (mainCharts[i] == MainState.MA) {
        if (data.maValueList?.isNotEmpty == true) {
          if (result.isNotEmpty) {
            result.add(const TextSpan(text: "\n"));
          }
          for (int j = 0; j < (data.maValueList?.length ?? 0); j++) {
            final ma = data.maValueList![j];
            final maString = (ma != 0) ? numFormat(ma) : "--";
            final maSetting = mainChartStyle.maSettings[j];
            var item = TextSpan(
                text: "MA${maSetting.value}: $maString    ",
                style: mainChartStyle.defaultTextStyle
                    .copyWith(color: maSetting.color));
            result.add(item);
          }
        }
      }
      if (mainCharts[i] == MainState.EMA) {
        if (data.emaValueList?.isNotEmpty == true) {
          if (result.isNotEmpty) {
            result.add(const TextSpan(text: "\n"));
          }
          if ((data.emaValueList?.length ?? 0) > i &&
              data.emaValueList?[i] != 0) {
            for (int j = 0; j < (data.emaValueList?.length ?? 0); j++) {
              final ema = data.emaValueList![j];
              final emaString = (ema != 0) ? numFormat(ema) : "--";
              final emaSetting = mainChartStyle.emaSettings[j];
              var item = TextSpan(
                  text: "EMA${emaSetting.value}: $emaString    ",
                  style: mainChartStyle.defaultTextStyle
                      .copyWith(color: emaSetting.color));
              result.add(item);
            }
          }
        }
      }

      if (mainCharts[i] == MainState.BOLL) {
        if (result.isNotEmpty) {
          result.add(const TextSpan(text: "\n"));
        }
        final bollSetting = mainChartStyle.bollIndicatorSetting;
        final bollSpan = TextSpan(
          children: [
            TextSpan(
                text: "BOLL: ${numFormat(data.mb ?? 0)}    ",
                style: mainChartStyle.defaultTextStyle
                    .copyWith(color: bollSetting.upColor)),
            TextSpan(
                text: "UB: ${numFormat(data.up ?? 0)}    ",
                style: mainChartStyle.defaultTextStyle
                    .copyWith(color: bollSetting.mdColor)),
            TextSpan(
                text: "LB: ${numFormat(data.dn ?? 0)}    ",
                style: mainChartStyle.defaultTextStyle
                    .copyWith(color: bollSetting.dnColor)),
          ],
        );

        result.add(bollSpan);
      }

      if (mainCharts[i] == MainState.SAR) {
        if (result.isNotEmpty) {
          result.add(const TextSpan(text: "\n"));
        }
        final sarSetting = mainChartStyle.sarIndicatorSetting;
        final sarSpan = TextSpan(
          children: [
            TextSpan(
                text:
                    "SAR:(${sarSetting.minAF},${sarSetting.maxAF})  ${(data.sar != null && data.sar != 0) ? numFormat(data.sar!) : "--"}",
                style: mainChartStyle.defaultTextStyle
                    .copyWith(color: sarSetting.upColor)),
          ],
        );

        result.add(sarSpan);
      }
    }
    return result;
  }
}

class MAIndicatorSetting extends IIndicatorSetting {
  Color color;
  int value;

  MAIndicatorSetting({
    required this.color,
    required this.value,
  });

  MAIndicatorSetting.ma7(
      {this.color = const Color(0xFFFFC453), this.value = 7});

  MAIndicatorSetting.ma25(
      {this.color = const Color(0xFF238FDD), this.value = 25});

  MAIndicatorSetting.ma99(
      {this.color = const Color(0xFF8A67CA), this.value = 99});
}

class EMAIndicatorSetting extends IIndicatorSetting {
  Color color;
  int value;

  EMAIndicatorSetting({
    required this.color,
    required this.value,
  });

  EMAIndicatorSetting.ema7(
      {this.color = const Color(0xFFFFC453), this.value = 7});

  EMAIndicatorSetting.ema25(
      {this.color = const Color(0xFF238FDD), this.value = 25});

  EMAIndicatorSetting.ema99(
      {this.color = const Color(0xFF8A67CA), this.value = 99});
}

class BollIndicatorSetting extends IIndicatorSetting {
  Color upColor;
  Color mdColor;
  Color dnColor;
  int mid;
  int std;

  BollIndicatorSetting(
    this.upColor,
    this.mdColor,
    this.dnColor,
    this.mid,
    this.std,
  );

  BollIndicatorSetting.defaultSetting({
    this.upColor = const Color(0xFFFFC453),
    this.mdColor = const Color(0xFF238FDD),
    this.dnColor = const Color(0xFF8A67CA),
    this.mid = 21,
    this.std = 2,
  });
}

class SarIndicatorSetting extends IIndicatorSetting {
  int n;
  double minAF;
  double maxAF;
  Color upColor;
  Color downColor;

  SarIndicatorSetting(this.minAF, this.maxAF, this.upColor, this.downColor,
      {this.n = 4});

  SarIndicatorSetting.defaultSetting({
    this.minAF = 0.02,
    this.maxAF = 0.2,
    this.n = 4,
    this.upColor = Colors.green,
    this.downColor = Colors.red,
  });
}

//副图指标设置

// 成交量副图设置
class VolIndicatorSetting extends IIndicatorSetting {
  Color color;
  Color volColor;
  num value;

  VolIndicatorSetting({
    required this.volColor,
    required this.color,
    required this.value,
  });

  VolIndicatorSetting.vol5({
    this.volColor = const Color(0xff4729AE),
    this.color = const Color(0xFFFFC453),
    this.value = 5,
  });

  VolIndicatorSetting.vol10({
    this.volColor = const Color(0xff4729AE),
    this.color = const Color(0xFF238FDD),
    this.value = 10,
  });
}

class MACDIndicatorSetting extends IIndicatorSetting {
  num short; // 短周期
  num long; // 长周期
  num ma; // 移动平均周期
  Color difColor;
  Color deaColor;
  Color macdColor;

  MACDIndicatorSetting({
    required this.short,
    required this.long,
    required this.ma,
    required this.difColor,
    required this.deaColor,
    required this.macdColor,
  });

  MACDIndicatorSetting.defaultSetting({
    this.short = 12,
    this.long = 26,
    this.ma = 9,
    this.difColor = const Color(0xFF238FDD),
    this.deaColor = const Color(0xFFFFC453),
    this.macdColor = const Color(0xFF8A67CA),
  });
}

class KDJIndicatorSetting extends IIndicatorSetting {
  int period; // k周期
  int maPeriod1; // d周期
  int maPeriod2; // j周期
  Color kColor; //
  Color dColor;
  Color jColor;

  KDJIndicatorSetting({
    required this.period,
    required this.maPeriod1,
    required this.maPeriod2,
    required this.kColor,
    required this.dColor,
    required this.jColor,
  });

  KDJIndicatorSetting.defaultSetting({
    this.period = 9,
    this.maPeriod1 = 3,
    this.maPeriod2 = 3,
    this.kColor = const Color(0xFFFFC453),
    this.dColor = const Color(0xFF238FDD),
    this.jColor = const Color(0xFF8A67CA),
  });
}

class RSIIndicatorSetting extends IIndicatorSetting {
  Color color;
  num value;

  RSIIndicatorSetting({
    required this.color,
    required this.value,
  });

  RSIIndicatorSetting.rsi6({
    this.color = const Color(0xFFFFC453),
    this.value = 6,
  });

  RSIIndicatorSetting.rsi12({
    this.color = const Color(0xFF238FDD),
    this.value = 12,
  });

  RSIIndicatorSetting.rsi24({
    this.color = const Color(0xFF8A67CA),
    this.value = 24,
  });
}

class OBVIndicatorSetting extends IIndicatorSetting {
  Color color;

  OBVIndicatorSetting({
    required this.color,
  });

  OBVIndicatorSetting.defaultSetting({
    this.color = const Color(0xFF238FDD),
  });
}

class WRIndicatorSetting extends IIndicatorSetting {
  Color color;
  num value;

  WRIndicatorSetting({
    required this.color,
    required this.value,
  });

  WRIndicatorSetting.wr10({
    this.color = const Color(0xFFFFC453),
    this.value = 10,
  });

  WRIndicatorSetting.wr6({
    this.color = const Color(0xFF238FDD),
    this.value = 6,
  });
}

class StochRSIIndicatorSetting extends IIndicatorSetting {
  num rsiLength; // rsi周期
  num stochLength; // stoch周期
  num smoothK; // 平滑K
  num smoothD; // 平滑D
  Color kColor;
  Color dColor;

  StochRSIIndicatorSetting({
    required this.rsiLength,
    required this.stochLength,
    required this.smoothK,
    required this.smoothD,
    required this.kColor,
    required this.dColor,
  });

  StochRSIIndicatorSetting.defaultSetting({
    this.rsiLength = 14,
    this.stochLength = 14,
    this.smoothK = 3,
    this.smoothD = 3,
    this.kColor = const Color(0xFFFFC453),
    this.dColor = const Color(0xFF238FDD),
  });
}
