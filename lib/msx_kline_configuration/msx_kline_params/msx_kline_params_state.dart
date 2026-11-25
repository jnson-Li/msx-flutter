import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_prefs.dart';

class MSXKlineParamsState extends StateNotifier<MSXKlineParams?> {
  MSXKlineParamsState(super.state);

  factory MSXKlineParamsState.defaultState() {
    final defaultParams = MSXKlineParams(
        lastPriceDisplay: true,
        countdownDisplay: false,
        depthPriceDisplay: false,
        currentEntrustDisplay: false,
        historyEntrustDisplay: false,
        holdPosDisplay: false,
        chartHeight: 300,
        klineLand: 0,
        crossFloatingLayer: 1,
        scaleStyle: 1);
    return MSXKlineParamsState(defaultParams);
  }

  //更新最新价
  void updateLastPrice(bool lastPrice) {
    state = MSXKlineParams(
        lastPriceDisplay: lastPrice,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setLastPriceDisplay(lastPrice);
  }

  //更新倒计时
  void updateCountdown(bool countdown) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: countdown,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setCountDownDisplay(countdown);
  }

  //更新盘口价格
  void updateDepthPrice(bool depthPrice) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: depthPrice,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setDepthPriceDisplay(depthPrice);
  }

  //更新当前委托
  void updateCurrentEntrust(bool currentEntrust) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: currentEntrust,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setCurrentEntrustDisplay(currentEntrust);
  }

  //更新当前委托
  void updateHistoryEntrust(bool historyEntrust) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: historyEntrust,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setHistoryEntrustDisplay(historyEntrust);
  }

  //更新当前委托
  void updateHoldPos(bool holdPos) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: holdPos,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setHoldPosDisplay(holdPos);
  }

  //更新图表高度
  void updateChartHeight(double height) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: height,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
  }

  //更新k线阳性样式
  void updateKlineLandStyle(int landStyle) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: landStyle,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: state?.scaleStyle,
    );
    MSXKlinePrefs.setKlineLandStyle(landStyle);
  }

  //更新k线十字摘要
  void updateCrossFloatingLayer(int crossFloatingLayer) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: crossFloatingLayer,
        scaleStyle: state?.scaleStyle);
    MSXKlinePrefs.setCrossFloatingLayerStyle(crossFloatingLayer);
  }

  //更新k线十字摘要
  void updateScaleStyle(int scaleStyle) {
    state = MSXKlineParams(
        lastPriceDisplay: state?.lastPriceDisplay,
        countdownDisplay: state?.countdownDisplay,
        depthPriceDisplay: state?.depthPriceDisplay,
        currentEntrustDisplay: state?.currentEntrustDisplay,
        historyEntrustDisplay: state?.historyEntrustDisplay,
        holdPosDisplay: state?.holdPosDisplay,
        chartHeight: state?.chartHeight,
        klineLand: state?.klineLand,
        crossFloatingLayer: state?.crossFloatingLayer,
        scaleStyle: scaleStyle);
    MSXKlinePrefs.setScaleStyle(scaleStyle);
  }
}
