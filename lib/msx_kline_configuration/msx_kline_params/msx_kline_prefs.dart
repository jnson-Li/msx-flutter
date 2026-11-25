import 'package:msx/msx_untils/msx_mmkv_util.dart';


import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params.dart';

class MSXKlinePrefs {
  //获取KlineParams的所有sp值
  static Future<MSXKlineParams> getAwaitSP() async {
    var lastPriceDisplay = await getLastPriceDisplay();
    var countDownDisplay = await getCountDownDisplay();
    var depthPriceDisplay = await getDepthPriceDisplay();
    var currentEntrustDisplay = await getCurrentEntrustDisplay();
    var historyEntrustDisplay = await getHistoryEntrustDisplay();
    var holdPosDisplay = await getHoldPosDisplay();
    var chartHeight = await getChartHeight();

    var klineLandStyle = await getKlineLandStyle();
    var crossFloatingLayer = await getCrossFloatingLayerStyle();
    var scaleStyle = await getScaleStyle();

    var data = MSXKlineParams(
        lastPriceDisplay: lastPriceDisplay,
        currentEntrustDisplay: currentEntrustDisplay,
        depthPriceDisplay: depthPriceDisplay,
        historyEntrustDisplay: historyEntrustDisplay,
        holdPosDisplay: holdPosDisplay,
        chartHeight: chartHeight,
        countdownDisplay: countDownDisplay,
        klineLand: klineLandStyle,
        crossFloatingLayer: crossFloatingLayer,
        scaleStyle: scaleStyle,
    );
    return data;
  }

  ///设置最新价是否展示的sp
  static void setLastPriceDisplay(bool lastPriceDisplay) async {

    await MSXMMKVUtil.setBoolAsync('lastPriceDisplay', lastPriceDisplay);
  }

  ///获取最新价是否展示的sp
  static Future<bool> getLastPriceDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('lastPriceDisplay') ?? true;
  }

  ///设置倒计时是否展示的sp
  static void setCountDownDisplay(bool countDownDisplay) async {

    await MSXMMKVUtil.setBoolAsync('countDownDisplay', countDownDisplay);
  }

  ///获取倒计时是否展示的sp
  static Future<bool> getCountDownDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('countDownDisplay') ?? false;
  }

  ///设置盘口价格是否展示的sp
  static void setDepthPriceDisplay(bool depthPriceDisplay) async {

    await MSXMMKVUtil.setBoolAsync('depthPriceDisplay', depthPriceDisplay);
  }

  ///获取盘口价格是否展示的sp
  static Future<bool> getDepthPriceDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('depthPriceDisplay') ?? false;
  }

  ///设置当前委托是否展示的sp
  static void setCurrentEntrustDisplay(bool currentEntrustDisplay) async {

    await MSXMMKVUtil.setBoolAsync('currentEntrustDisplay', currentEntrustDisplay);
  }

  ///获取盘口价格是否展示的sp
  static Future<bool> getCurrentEntrustDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('currentEntrustDisplay') ?? false;
  }

  ///设置历史委托是否展示的sp
  static void setHistoryEntrustDisplay(bool historyEntrustDisplay) async {

    await MSXMMKVUtil.setBoolAsync('historyEntrustDisplay', historyEntrustDisplay);
  }

  ///获取历史委托是否展示的sp
  static Future<bool> getHistoryEntrustDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('historyEntrustDisplay') ?? false;
  }

  ///设置持有仓位是否展示的sp
  static void setHoldPosDisplay(bool holdPosDisplay) async {

    await MSXMMKVUtil.setBoolAsync('holdPosDisplay', holdPosDisplay);
  }

  ///获取持有仓位是否展示的sp
  static Future<bool> getHoldPosDisplay() async {
    
    return await MSXMMKVUtil.getBoolAsync('holdPosDisplay') ?? false;
  }

  ///设置图表高度的sp
  static void setChartHeight(double chartHeight) async {

    await MSXMMKVUtil.setDoubleAsync('chartHeight', chartHeight);
  }

  ///获取图表高度的sp:默认值暂时给330
  static Future<double> getChartHeight() async {
    
    return await MSXMMKVUtil.getDoubleAsync('chartHeight') ?? 330;
  }

  ///设置k线阳性样式
  static void setKlineLandStyle(int style) async {

    await MSXMMKVUtil.setIntAsync('klineLandStyle', style);
  }

  ///获取k线阳性样式
  static Future<int> getKlineLandStyle() async {
    
    return await MSXMMKVUtil.getIntAsync('klineLandStyle') ?? 0;
  }

  ///设置k线十字线摘要
  static void setCrossFloatingLayerStyle(int style) async {

    await MSXMMKVUtil.setIntAsync('CrossFloatingLayer', style);
  }

  ///获取k线十字线摘要 【是顶部浮层，还是悬浮窗口】
  static Future<int> getCrossFloatingLayerStyle() async {
    
    return await MSXMMKVUtil.getIntAsync('CrossFloatingLayer') ?? 0;
  }

  ///设置k线缩放样式
  static void setScaleStyle(int style) async {

    await MSXMMKVUtil.setIntAsync('scaleStyle', style);
  }

  ///获取k线缩放样式 【是柱状图，还是折线图，默认折线图】
  static Future<int> getScaleStyle() async {
    
    return await MSXMMKVUtil.getIntAsync('scaleStyle') ?? 1;
  }
}
