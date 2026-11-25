
import 'package:dartx/dartx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:k_chart/flutter_k_chart.dart';

class MSXKlineIndicatorParamsState extends StateNotifier<MSXKlineIndicatorParams?> {
  MSXKlineIndicatorParamsState(super.state);

  factory MSXKlineIndicatorParamsState.defaultParams() {
    final defauleState = MSXKlineIndicatorParams(
        ma: MSXDefaultKlineData.getDefaultMaEmaData(),
        ema: MSXDefaultKlineData.getDefaultMaEmaData(),
        boll: MSXDefaultKlineData.getDefaultBollData(),
        sar: MSXDefaultKlineData.getDefaultSarData(),
        macd: MSXDefaultKlineData.getDefaultMacdData(),
        kdj: MSXDefaultKlineData.getDefaultKdjData(),
        rsi: MSXDefaultKlineData.getDefaultRsiData(),
        wr: MSXDefaultKlineData.getDefaultWrData(),
        obv: MSXDefaultKlineData.getDefaultObvData(),
        stochRSI: MSXDefaultKlineData.getDefaultStochRSIData(),
    );
    return MSXKlineIndicatorParamsState(defauleState);
  }

  //更新ma的配置数据
  void updateMA(List<MSXProxyData> ma) {
    state = MSXKlineIndicatorParams(
        ma: ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setMA(ma);
  }

  //更新ema的配置数据
  void updateEMA(List<MSXProxyData> ema) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setEMA(ema);
  }

  //更新boll的配置数据
  void updateBoll(MSXBollData boll) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setBoll(boll);
  }

  //更新sar的配置数据
  void updateSar(MSXSarData sar) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setSar(sar);
  }

  //更新macd的配置数据
  void updateMacd(MSXMacdData macd) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setMacd(macd);
  }

  //更新kdj的配置数据
  void updateKdj(MSXKdjData kdj) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setKdj(kdj);
  }

  //更新RSI的配置数据
  void updateRsi(MSXRsiData rsi) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setRsi(rsi);
  }

  //更新WR的配置数据
  void updateWr(MSXWrData wr) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: wr,
        obv: state?.obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setWr(wr);
  }

  //更新OBV的配置数据
  void updateObv(MSXObvData obv) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: obv,
        stochRSI: state?.stochRSI);
    MSXKlineIndicatorPrefs.setObv(obv);
  }

  //更新StochRSI的配置数据
  void updateStochRSI(MSXStochRSIData stochRSI) {
    state = MSXKlineIndicatorParams(
        ma: state?.ma,
        ema: state?.ema,
        boll: state?.boll,
        sar: state?.sar,
        macd: state?.macd,
        kdj: state?.kdj,
        rsi: state?.rsi,
        wr: state?.wr,
        obv: state?.obv,
        stochRSI: stochRSI);
    MSXKlineIndicatorPrefs.setStochRSI(stochRSI);
  }
}

class MSXKlineIndicatorSettingsUtils {
  /// 设置项 转化为 K线的指标
  static List<MAIndicatorSetting> _maSettingMap(List<MSXProxyData> ma) {
    return ma
        .filter(
            (element) => element.isChecked && element.referenceValue != null)
        .map((e) => MAIndicatorSetting(
            color: Color(e.color), value: e.referenceValue ?? 7))
        .toList();
  }

  /// 设置项 转化为 K线的指标
  static List<EMAIndicatorSetting> _emaSettingMap(List<MSXProxyData> ema) {
    return ema
        .filter(
            (element) => element.isChecked && element.referenceValue != null)
        .map((e) => EMAIndicatorSetting(
            color: Color(e.color), value: e.referenceValue ?? 7))
        .toList();
  }

  /// 设置项 转化为 K线的指标 boll
  static BollIndicatorSetting _bollSettingMap(MSXBollData boll) {
    return BollIndicatorSetting(Color(boll.upColor), Color(boll.mbColor),
        Color(boll.dnColor), boll.period ?? 21, boll.bandwidth?.toInt() ?? 2);
  }

  /// 设置项 转化为 K线的指标
  static SarIndicatorSetting _sarSettingMap(MSXSarData sar) {
    return SarIndicatorSetting(sar.startValue ?? 0.02, sar.maxValue ?? 0.2,
        Color(sar.sarColor), Color(sar.sarColor));
  }

  /// macd 射中指标
  static MACDIndicatorSetting _macdSettingMap(MSXMacdData macd) {
    return MACDIndicatorSetting(
      short: macd.shortPeriod ?? 12,
      long: macd.longPeriod ?? 26,
      ma: macd.avgPeriod ?? 9,
      difColor: Color(macd.difColor),
      deaColor: Color(macd.deaColor),
      macdColor: const Color(0xFF8A67CA),
    );
  }

  static KDJIndicatorSetting _kdjSettingMap(MSXKdjData kdj) {
    return KDJIndicatorSetting(
      period: kdj.period ?? 9,
      maPeriod1: kdj.avgPeriod1 ?? 3,
      maPeriod2: kdj.avgPeriod2 ?? 3,
      kColor: Color(kdj.kColor),
      dColor: Color(kdj.dColor),
      jColor: Color(kdj.jColor),
    );
  }

  static List<RSIIndicatorSetting> _rsiSettingMap(MSXRsiData rsi) {
    return [
      RSIIndicatorSetting(
          color: Color(rsi.rsi1Color), value: rsi.rsi1Value ?? 6),
      RSIIndicatorSetting(
          color: Color(rsi.rsi2Color), value: rsi.rsi2Value ?? 12),
      RSIIndicatorSetting(
          color: Color(rsi.rsi3Color), value: rsi.rsi3Value ?? 24),
    ];
  }

  static List<WRIndicatorSetting> _wrSettingMap(MSXWrData wr) {
    return [
      WRIndicatorSetting(color: Color(wr.wr1Color), value: wr.wr1Value ?? 10),
      WRIndicatorSetting(color: Color(wr.wr2Color), value: wr.wr2Value ?? 6),
    ];
  }

  static OBVIndicatorSetting _obvSettingMap(MSXObvData obv) {
    return OBVIndicatorSetting(color: Color(obv.obvColor));
  }

  static StochRSIIndicatorSetting _stochRsiSettingMap(MSXStochRSIData stochRsi) {
    return StochRSIIndicatorSetting(
      rsiLength: stochRsi.rsiPeriod ?? 14,
      stochLength: stochRsi.stochPeriod ?? 14,
      smoothK: stochRsi.kValue ?? 3,
      smoothD: stochRsi.dValue ?? 3,
      kColor: Color(stochRsi.kColor),
      dColor: Color(stochRsi.dColor),
    );
  }

  static MainChartStyle initMainChartStyle(MainChartStyle mainChartStyle,
      List<MSXProxyData>? ma, List<MSXProxyData>? ema, MSXBollData? boll, MSXSarData? sar) {
    if (ma != null) {
      mainChartStyle.maSettings = _maSettingMap(ma);
    }
    if (ema != null) {
      mainChartStyle.emaSettings = _emaSettingMap(ema);
    }
    if (boll != null) {
      mainChartStyle.bollIndicatorSetting = _bollSettingMap(boll);
    }
    if (sar != null) {
      mainChartStyle.sarIndicatorSetting = _sarSettingMap(sar);
    }
    return mainChartStyle;
  }

  static SecondaryChartStyle initSecondaryChartStyle(
      SecondaryChartStyle secondaryChart,
      MSXMacdData? macd,
      MSXKdjData? kdj,
      MSXRsiData? rsi,
      MSXWrData? wr,
      MSXObvData? obv,
      MSXStochRSIData? stochRSIData) {
    if (macd != null) {
      secondaryChart.macdSetting = _macdSettingMap(macd);
    }

    if (kdj != null) {
      secondaryChart.kdjSetting = _kdjSettingMap(kdj);
    }

    if (rsi != null) {
      secondaryChart.rsiSettings = _rsiSettingMap(rsi);
    }

    if (wr != null) {
      secondaryChart.wrSettings = _wrSettingMap(wr);
    }

    if (obv != null) {
      secondaryChart.obvSettings = _obvSettingMap(obv);
    }

    if (stochRSIData != null) {
      secondaryChart.stochRSIIndicatorSetting =
          _stochRsiSettingMap(stochRSIData);
    }

    return secondaryChart;
  }
}
