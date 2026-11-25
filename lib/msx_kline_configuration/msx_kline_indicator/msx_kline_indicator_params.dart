///MA,EMA的数据类，
class MSXProxyData {
  bool isChecked; //是否启用
  int? referenceValue; //参考值
  int color; //颜色

  MSXProxyData(
      {required this.isChecked, this.referenceValue, required this.color});

  Map<String, dynamic> toJson() {
    return {
      'isChecked': isChecked,
      'referenceValue': referenceValue,
      'color': color,
    };
  }
}

///BOLL的数据类
class MSXBollData {
  int? period; //计算周期
  double? bandwidth; //带宽
  int upColor; //UP 颜色
  int mbColor; //MB 颜色
  int dnColor; //DN 颜色

  MSXBollData({this.period,
    this.bandwidth,
    required this.upColor,
    required this.mbColor,
    required this.dnColor});

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'bandwidth': bandwidth,
      'upColor': upColor,
      'mbColor': mbColor,
      'dnColor': dnColor,
    };
  }

  
}

///SAR的数据类
class MSXSarData {
  double? startValue; //开始
  double? maxValue; //最大
  int sarColor; //sar 颜色

  MSXSarData({this.maxValue, this.startValue, required this.sarColor});

  Map<String, dynamic> toJson() {
    return {
      'startValue': startValue,
      'maxValue': maxValue,
      'sarColor': sarColor
    };
  }
}

///MACD的数据类
class MSXMacdData {
  int? shortPeriod; //短周期
  int? longPeriod; //长周期
  int? avgPeriod; //移动平均周期
  int difColor; //DIF 颜色
  int deaColor; //DEA 颜色

  MSXMacdData({this.shortPeriod,
    this.longPeriod,
    this.avgPeriod,
    required this.deaColor,
    required this.difColor});

  Map<String, dynamic> toJson() {
    return {
      'shortPeriod': shortPeriod,
      'longPeriod': longPeriod,
      'avgPeriod': avgPeriod,
      'difColor': difColor,
      'deaColor': deaColor,
    };
  }
}

///KDJ的数据类
class MSXKdjData {
  int? period; //计算周期
  int? avgPeriod1; //移动平均周期1
  int? avgPeriod2; //移动平均周期2
  int kColor; //K 颜色
  int dColor; //D 颜色
  int jColor; //J 颜色

  MSXKdjData({this.period,
    this.avgPeriod1,
    this.avgPeriod2,
    required this.kColor,
    required this.dColor,
    required this.jColor});

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'avgPeriod1': avgPeriod1,
      'avgPeriod2': avgPeriod2,
      'kColor': kColor,
      'dColor': dColor,
      'jColor': jColor,
    };
  }
}

///RSI的数据类
class MSXRsiData {
  int? rsi1Value; //rsi1的参考值
  int? rsi2Value; //rsi2的参考值
  int? rsi3Value; //rsi3的参考值
  int rsi1Color; //rsi1的颜色
  int rsi2Color; //rsi2的颜色
  int rsi3Color; //rsi3的颜色

  MSXRsiData({this.rsi1Value,
    this.rsi2Value,
    this.rsi3Value,
    required this.rsi1Color,
    required this.rsi2Color,
    required this.rsi3Color});

  Map<String, dynamic> toJson() {
    return {
      'rsi1Value': rsi1Value,
      'rsi2Value': rsi2Value,
      'rsi3Value': rsi3Value,
      'rsi1Color': rsi1Color,
      'rsi2Color': rsi2Color,
      'rsi3Color': rsi3Color,
    };
  }
}

///OBV的数据类
class MSXObvData {
  int obvColor;

  MSXObvData({required this.obvColor});

  Map<String, dynamic> toJson() {
    return {'obvColor': obvColor};
  }
}

///WR的数据类
class MSXWrData {
  int? wr1Value;
  int? wr2Value;
  int wr1Color;
  int wr2Color;

  MSXWrData({this.wr1Value,
    this.wr2Value,
    required this.wr1Color,
    required this.wr2Color});

  Map<String, dynamic> toJson() {
    return {
      'wr1Value': wr1Value,
      'wr2Value': wr2Value,
      'wr1Color': wr1Color,
      'wr2Color': wr2Color,
    };
  }
}

///StochRSI的数据类
class MSXStochRSIData {
  int? rsiPeriod; //RSI周期
  int? stochPeriod; //Stoch周期
  int? kValue; //平滑K
  int? dValue; //平滑D
  int kColor; //k颜色
  int dColor; //d颜色
  MSXStochRSIData({
    this.rsiPeriod,
    this.stochPeriod,
    this.kValue,
    this.dValue,
    required this.kColor,
    required this.dColor,
  });

  Map<String, dynamic> toJson() {
    return {
      'rsiPeriod': rsiPeriod,
      'stochPeriod': stochPeriod,
      'kValue': kValue,
      'dValue': dValue,
      'kColor': kColor,
      'dColor': dColor,
    };
  }
}

///k线指标设置
class MSXKlineIndicatorParams {
  MSXKlineIndicatorParams({this.ma,
    this.ema,
    this.boll,
    this.sar,
    this.macd,
    this.kdj,
    this.rsi,
    this.wr,
    this.obv,
    this.stochRSI});

  List<MSXProxyData>? ma; //MA 移动平均线
  List<MSXProxyData>? ema; //EMA 加权移动平均线
  MSXBollData? boll; //BOLL 布林线
  MSXSarData? sar; //SAR 转向点指标
  MSXMacdData? macd; //MACD
  MSXKdjData? kdj; //KDJ
  MSXRsiData? rsi; //RSI
  MSXWrData? wr; //WR
  MSXObvData? obv; //OBV
  MSXStochRSIData? stochRSI; //StochRSI

  Object encode() {
    return <Object?>[ma, ema, boll, sar, macd, kdj, rsi, wr, obv, stochRSI];
  }

  static MSXKlineIndicatorParams decode(Object result) {
    result as List<Object?>;
    return MSXKlineIndicatorParams(
        ma: result[0] as List<MSXProxyData>,
        ema: result[1] as List<MSXProxyData>,
        boll: result[2] as MSXBollData,
        sar: result[3] as MSXSarData,
        macd: result[4] as MSXMacdData,
        kdj: result[5] as MSXKdjData,
        rsi: result[6] as MSXRsiData,
        wr: result[7] as MSXWrData,
        obv: result[8] as MSXObvData,
        stochRSI: result[9] as MSXStochRSIData,
    );
  }
}

///默认初始化的kline相关配置信息
class MSXDefaultKlineData {
  //默认初始化的EMA,MA数据
  static List<MSXProxyData> getDefaultMaEmaData() {
    List<MSXProxyData> list = [];
    list.add(
        MSXProxyData(isChecked: true, referenceValue: 7, color: MSXKlineColor.main));
    list.add(MSXProxyData(
        isChecked: true, referenceValue: 25, color: MSXKlineColor.lightBlue));
    list.add(MSXProxyData(
        isChecked: true, referenceValue: 99, color: MSXKlineColor.lightPurple));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.deepPurple));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.cyan));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.deepRed));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.purplishRed));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.lightCyan));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.deepBlue));
    list.add(MSXProxyData(isChecked: false, color: MSXKlineColor.orange));
    return list;
  }

  //默认初始化的BOLL数据
  static MSXBollData getDefaultBollData() {
    return MSXBollData(
        period: 21,
        bandwidth: 2,
        upColor: MSXKlineColor.main,
        mbColor: MSXKlineColor.lightBlue,
        dnColor: MSXKlineColor.lightPurple);
  }

  //默认初始化的SAR数据
  static MSXSarData getDefaultSarData() {
    return MSXSarData(startValue: 0.02, maxValue: 0.2, sarColor: MSXKlineColor.main);
  }

  //默认初始化的MACD数据
  static MSXMacdData getDefaultMacdData() {
    return MSXMacdData(
        shortPeriod: 12,
        longPeriod: 26,
        avgPeriod: 9,
        difColor: MSXKlineColor.main,
        deaColor: MSXKlineColor.lightBlue);
  }

  //默认初始化的KDJ数据
  static MSXKdjData getDefaultKdjData() {
    return MSXKdjData(
        period: 9,
        avgPeriod1: 3,
        avgPeriod2: 3,
        kColor: MSXKlineColor.main,
        dColor: MSXKlineColor.lightBlue,
        jColor: MSXKlineColor.lightPurple);
  }

  //默认初始化的RSI数据
  static MSXRsiData getDefaultRsiData() {
    return MSXRsiData(
        rsi1Value: 6,
        rsi2Value: 12,
        rsi3Value: 24,
        rsi1Color: MSXKlineColor.main,
        rsi2Color: MSXKlineColor.lightBlue,
        rsi3Color: MSXKlineColor.lightPurple);
  }

  //默认初始化WR数据
  static MSXWrData getDefaultWrData() {
    return MSXWrData(wr1Value: 10,
        wr2Value: 6,
        wr1Color: MSXKlineColor.main,
        wr2Color: MSXKlineColor.lightBlue);
  }

  //默认初始化的OBV数据
  static MSXObvData getDefaultObvData() {
    return MSXObvData(obvColor: MSXKlineColor.main);
  }

  //默认初始化StochRSI数据
  static MSXStochRSIData getDefaultStochRSIData() {
    return MSXStochRSIData(
      rsiPeriod: 14,
      stochPeriod: 14,
      kValue: 3,
      dValue: 3,
      kColor: MSXKlineColor.main,
      dColor: MSXKlineColor.lightBlue,);
  }
}

///MA,EMA十个颜色
class MSXKlineColor {
  static const main = 0xFFFFC453;
  static const lightBlue = 0xFF238FDD;
  static const lightPurple = 0xFF8A67CA;
  static const deepPurple = 0xFF5C00F3;
  static const cyan = 0xFF6CDF86;
  static const deepRed = 0xFFAA1660;
  static const purplishRed = 0xFFE343B3;
  static const lightCyan = 0xFF3DDFB9;
  static const deepBlue = 0xFF0075FF;
  static const orange = 0xFFFF7A00;
}
