import 'dart:convert';

import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


class MSXKlineIndicatorPrefs {
  static Future<MSXKlineIndicatorParams> getAwaitIndicatorSP() async {
    var ma = await getMA();
    var ema = await getEMA();
    var boll = await getBoll();
    var sar = await getSar();
    var macd = await getMacd();
    var kdj = await getKdj();
    var rsi = await getRsi();
    var wr = await getWr();
    var obv = await getObv();
    var stochRSI = await getStochRSI();

    var data = MSXKlineIndicatorParams(
        ma: ma,
        ema: ema,
        boll: boll,
        sar: sar,
        macd: macd,
        kdj: kdj,
        rsi: rsi,
        wr: wr,
        obv: obv,
        stochRSI: stochRSI);
    return data;
  }

  ///设置MA相关设置数据
  static void setMA(List<MSXProxyData> ma) async {
     
    await MSXMMKVUtil.setString('ma', json.encode(ma));
  }

  ///获取MA相关设置数据
  static Future<List<MSXProxyData>> getMA() async {
    
    var sp = MSXMMKVUtil.getString('ma');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultMaEmaData();
    }
    return toProxyDataList(sp);
  }

  ///设置EMA相关设置数据
  static void setEMA(List<MSXProxyData> ema) async {
     
    await MSXMMKVUtil.setString('ema', json.encode(ema));
  }

  ///获取EMA相关设置数据
  static Future<List<MSXProxyData>> getEMA() async {
    
    var sp = MSXMMKVUtil.getString('ema');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultMaEmaData();
    }
    return toProxyDataList(sp);
  }

  ///设置BOLL相关设置数据
  static void setBoll(MSXBollData boll) async {
     
    await MSXMMKVUtil.setString('boll', json.encode(boll));
  }

  ///获取BOLL相关设置数据
  static Future<MSXBollData> getBoll() async {
    
    var sp = MSXMMKVUtil.getString('boll');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultBollData();
    }
    return toBollData(sp);
  }

  ///设置SAR相关设置数据
  static void setSar(MSXSarData sar) async {
     
    await MSXMMKVUtil.setString('sar', json.encode(sar));
  }

  ///获取BOLL相关设置数据
  static Future<MSXSarData> getSar() async {
    
    var sp = MSXMMKVUtil.getString('sar');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultSarData();
    }
    return toSarData(sp);
  }

  ///设置MACD相关设置数据
  static void setMacd(MSXMacdData macd) async {
     
    await MSXMMKVUtil.setString('macd', json.encode(macd));
  }

  ///获取BOLL相关设置数据
  static Future<MSXMacdData> getMacd() async {
    
    var sp = MSXMMKVUtil.getString('macd');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultMacdData();
    }
    return toMacdData(sp);
  }

  ///设置KDJ相关设置数据
  static void setKdj(MSXKdjData kdj) async {
     
    await MSXMMKVUtil.setString('kdj', json.encode(kdj));
  }

  ///获取KDJ相关设置数据
  static Future<MSXKdjData> getKdj() async {
    
    var sp = MSXMMKVUtil.getString('kdj');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultKdjData();
    }
    return toKdjData(sp);
  }

  ///设置RSI相关设置数据
  static void setRsi(MSXRsiData rsi) async {
     
    await MSXMMKVUtil.setString('rsi', json.encode(rsi));
  }

  ///获取RSI相关设置数据
  static Future<MSXRsiData> getRsi() async {
    
    var sp = MSXMMKVUtil.getString('rsi');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultRsiData();
    }
    return toRsiData(sp);
  }

  ///设置WR相关设置数据
  static void setWr(MSXWrData rsi) async {
     
    await MSXMMKVUtil.setString('wr', json.encode(rsi));
  }

  ///获取WR相关设置数据
  static Future<MSXWrData> getWr() async {
    
    var sp = MSXMMKVUtil.getString('wr');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultWrData();
    }
    return toWrData(sp);
  }

  ///设置OBV相关设置数据
  static void setObv(MSXObvData obv) async {
     
    await MSXMMKVUtil.setString('obv', json.encode(obv));
  }

  ///获取OBV相关设置数据
  static Future<MSXObvData> getObv() async {
    
    var sp = MSXMMKVUtil.getString('obv');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultObvData();
    }
    return toObvData(sp);
  }

  ///设置StochRSI相关设置数据
  static void setStochRSI(MSXStochRSIData stochRSI) async {
     
    await MSXMMKVUtil.setString('stochRSI', json.encode(stochRSI));
  }

  ///获取OBV相关设置数据
  static Future<MSXStochRSIData> getStochRSI() async {
    
    var sp = MSXMMKVUtil.getString('stochRSI');
    if (sp == null) {
      return MSXDefaultKlineData.getDefaultStochRSIData();
    }
    return toStochRSIData(sp);
  }

  //将字符串转化为StochRSI的数据类
  static MSXStochRSIData toStochRSIData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXStochRSIData(
      rsiPeriod: bean['rsiPeriod'],
      stochPeriod: bean['stochPeriod'],
      kValue: bean['kValue'],
      dValue: bean['dValue'],
      kColor: bean['kColor'],
      dColor: bean['dColor'],
    );
  }

  //将字符串转化为Obv的数据类
  static MSXObvData toObvData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXObvData(obvColor: bean['obvColor']);
  }

  //将字符串转化为WR的数据类
  static MSXWrData toWrData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXWrData(
        wr1Value: bean['wr1Value'],
        wr2Value: bean['wr2Value'],
        wr1Color: bean['wr1Color'],
        wr2Color: bean['wr2Color']);
  }

  //将字符串转化为RSI的数据类
  static MSXRsiData toRsiData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXRsiData(
        rsi1Value: bean['rsi1Value'],
        rsi2Value: bean['rsi2Value'],
        rsi3Value: bean['rsi3Value'],
        rsi1Color: bean['rsi1Color'],
        rsi2Color: bean['rsi2Color'],
        rsi3Color: bean['rsi3Color'],
    );
  }

  //将字符串转化为KDJ的数据类
  static MSXKdjData toKdjData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXKdjData(
      period: bean['period'],
      avgPeriod1: bean['avgPeriod1'],
      avgPeriod2: bean['avgPeriod2'],
      kColor: bean['kColor'],
      dColor: bean['dColor'],
      jColor: bean['jColor'],
    );
  }

  //将字符串转化为MACD的数据类
  static MSXMacdData toMacdData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXMacdData(
        shortPeriod: bean['shortPeriod'],
        longPeriod: bean['longPeriod'],
        avgPeriod: bean['avgPeriod'],
        difColor: bean['difColor'],
        deaColor: bean['deaColor']);
  }

  //将字符串转化为SAR的数据类
  static MSXSarData toSarData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXSarData(
        startValue: bean['startValue'],
        maxValue: bean['maxValue'],
        sarColor: bean['sarColor']);
  }

  //将字符串转化为BOLL的数据类
  static MSXBollData toBollData(String jsonString) {
    dynamic bean = json.decode(jsonString);
    return MSXBollData(
      period: bean['period'],
      bandwidth: bean['bandwidth'],
      upColor: bean['upColor'],
      mbColor: bean['mbColor'],
      dnColor: bean['dnColor'],
    );
  }

  //将字符串转化为MA,EMA的 list
  static List<MSXProxyData> toProxyDataList(String jsonString) {
    List<dynamic> jsonList = json.decode(jsonString);
    List<MSXProxyData> maList = jsonList
        .map((json) => MSXProxyData(
            isChecked: json['isChecked'],
            referenceValue: json['referenceValue'],
            color: json['color']))
        .toList();
    return maList;
  }
}
