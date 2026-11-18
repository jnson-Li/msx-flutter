import 'dart:async';
import 'dart:math';

import 'package:k_chart/renderer/index.dart';

import '../entity/index.dart';

class DataUtil {
  /// 处理推送的数据
  static Future<List<KLineEntity>?> mergeWsData(
      List<KLineEntity>? dataList,
      KLineEntity data,
      MainChartStyle mainCharts,
      SecondaryChartStyle secondCharts) {
    return Future(() {
      if (dataList == null) {
        return null;
      }
      var isNewChart = true;
      for (var i = 0; i < dataList.length; i++) {
        if (dataList[i].time == data.time) {
          dataList[i].close = data.close;
          dataList[i].open = data.open;
          dataList[i].high = data.high;
          dataList[i].low = data.low;
          dataList[i].vol = data.vol;
          dataList[i].amount = data.amount;
          dataList[i].turnover = data.turnover;
          isNewChart = false;
        }
      }
      if (isNewChart) {
        dataList.add(data);
        resolveData(dataList, mainCharts, secondCharts);
      }
      return dataList;
    });
  }

  static Future<List<KLineEntity>> resolveData(List<KLineEntity> dataList,
      MainChartStyle mainCharts, SecondaryChartStyle secondCharts) async {
    return Future(() {
      _calculate(dataList, mainCharts, secondCharts);
      return dataList;
    });
  }

  static List<KLineEntity> _calculate(List<KLineEntity> dataList,
      MainChartStyle mainCharts, SecondaryChartStyle secondCharts) {
    try {
      final startTime = DateTime.now().millisecondsSinceEpoch;
      final maDayList = mainCharts.maSettings
          .map(
            (e) => e.value,
          )
          .toList();

      final emaDayList = mainCharts.emaSettings
          .map(
            (e) => e.value,
          )
          .toList();

      _calcMA(dataList, maDayList);
      _calcEMA(dataList, emaDayList);
      final sarParams = mainCharts.sarIndicatorSetting;
      _calcSAR(dataList, sarParams.n, sarParams.minAF, sarParams.maxAF);

      final bollParams = mainCharts.bollIndicatorSetting;
      _calcBOLL(dataList, bollParams.mid, bollParams.std);
      _calcVolumeMA(dataList);
      final kdjParams = secondCharts.kdjSetting;
      _calculateKDJ(
          dataList, kdjParams.period, kdjParams.maPeriod1, kdjParams.maPeriod2);
      final macdParams = secondCharts.macdSetting;
      _calcMACD(dataList, macdParams.short.toInt(), macdParams.long.toInt(),
          macdParams.ma.toInt());
      final rsiSetting = secondCharts.rsiSettings;
      _calcRSI(dataList, rsiSetting.map((e) => e.value.toInt()).toList());
      final wrSetting = secondCharts.wrSettings;
      _calcWR(dataList, wrSetting.map((e) => e.value.toInt()).toList());
      // _calcCCI(dataList);
      _calcOBV(dataList);
      final stochRsi = secondCharts.stochRSIIndicatorSetting;
      StockRSIUtils().stochRSI(dataList, stochRsi.stochLength.toInt(),
          stochRsi.smoothK.toInt(), stochRsi.smoothD.toInt());
      final timeAll = DateTime.now().millisecondsSinceEpoch - startTime;
      // print("计算花费时间$timeAll");
    } catch (e) {
      // print(e.toString());
    }
    return dataList;
  }

  static _calcEMAWithLast(double lastEMA, double close, int n) {
    double a = 2.0 / ((n + 1).toDouble());
    return a * close + (1 - a) * lastEMA;
  }

  /// SAR指标又叫抛物线指标或停损转向操作点指标
  ///
  /// 计算Tn周期的SAR值为例，计算公式如下：
  /// SAR(Tn)=SAR(Tn-1)+AF(Tn)*[EP(Tn-1)-SAR(Tn-1)]
  /// 其中，SAR(Tn)为第Tn周期的SAR值，SAR(Tn-1)为第(Tn-1)周期的值
  /// AF为加速因子(或叫加速系数)，EP为极点价(最高价或最低价)
  /// 在计算SAR值时，要注意以下几项原则：
  /// 1、初始值SAR(T0)的确定
  /// 若T1周期中SAR(T1)上涨趋势，则SAR(T0)为T0周期的最低价，若T1周期下跌趋势，则SAR(T0)为T0周期 的最高价；
  /// 2、极点价EP的确定
  /// 若Tn周期为上涨趋势（SAR在K线下方），EP(Tn-1)为Tn-1周期的最高价，若Tn周期为下跌趋势（SAR在K线上方），EP(Tn-1)为Tn-1周期的最低价；
  /// 3、加速因子AF的确定
  /// (a)加速因子初始值为0.02，即AF(T0)=0.02；
  /// (b)若Tn-1，Tn周期都为上涨趋势时，当Tn周期的最高价>Tn-1周期的最高价,则AF(Tn)=AF(Tn-1)+0.02， 当Tn周期的最高价<=Tn-1周期的最高价,则AF(Tn)=AF(Tn-1)，但加速因子AF最高不超过0.2；
  /// (c)若Tn-1，Tn周期都为下跌趋势时，当Tn周期的最低价<Tn-1周期的最低价,则AF(Tn)=AF(Tn-1)+0.02， 当Tn周期的最低价>=Tn-1周期的最低价,则AF(Tn)=AF(Tn-1)；
  /// (d)任何一次行情的转变，加速因子AF都必须重新由0.02起算；
  /// 比如，Tn-1周期为上涨趋势，Tn周期为下跌趋势(或Tn-1下跌，Tn上涨)，AF(Tn)需重新由0.02为基础进 行计算，即AF(Tn)=AF(T0)=0.02；
  /// (e)加速因子AF最高不超过0.2,当AF>0.2时，维持最大值；
  /// 4、确定今天的SAR值
  /// (a)通过公式SAR(Tn)=SAR(Tn-1)+AF(Tn)*[EP(Tn-1)-SAR(Tn-1)]，计算出Tn周期的值；
  /// (b)若Tn周期为上涨趋势，当SAR(Tn)>Tn周期的收盘价，则Tn周期最终 SAR值应为基准周期段的最高价中的最大值，
  /// 当SAR(Tn)<=Tn周期的收盘价，则Tn周期最终SAR值为SAR(Tn)，即 SAR=SAR(Tn)；
  /// (c)若Tn周期为下跌趋势，当SAR(Tn)<Tn周期的收盘价，则Tn周期最终 SAR值应为基准周期段的最低价中的最小值，
  /// 当SAR(Tn)>=Tn周期的收盘价，则Tn周期最终SAR值为SAR(Tn)，即 SAR=SAR(Tn)；
  /// 5、SAR指标周期的计算基准周期的参数为2，如2日、2周、2月等，其计算周期的参数变动范围为2—8。（多数推荐4）
  /// 6、SAR指标的计算方法和过程比较烦琐，对于投资者来说只要掌握其演算过程和原理，在实际操作中并不 需要投资者自己计算SAR值，更重要的是投资者要灵活掌握和运用SAR指标的研判方法和功能。
  ///
  // SAR(Tn)=SAR(Tn-1)+AF(Tn)*[EP(Tn-1)-SAR(Tn-1)]
  // n 默认是 4
  // minAF = 0.02 maxAF = 0.2
  static _calcSAR(
      List<KLineEntity> dataList, int n, double minAF, double maxAF) {
    var sar = 0.0, af = minAF, ep = 0.0;
    var isUP = true;
    //这个指标至少2条数据才显示
    if (dataList.length <= 2 || n < 2) {
      dataList.forEach((element) {
        element.sar = 0;
        element.sarIsUp = isUP;
      });
      return;
    }

    /// 1、初始值SAR(T0)的确定
    /// 若T1周期中SAR(T1)上涨趋势，则SAR(T0)为T0周期的最低价，若T1周期下跌趋势，则SAR(T0)为T0周期 的最高价；
    if (dataList[1].close > dataList[0].close) {
      sar = dataList[0].low;
      isUP = true;
    } else {
      sar = dataList[0].high;
      isUP = false;
    }
    //记录第1日
    var preData = dataList[0];

    for (var i = 0; i < dataList.length; i++) {
      dataList[i].sar = 0;
      dataList[i].sarIsUp = true;
      if (i > 0) {
        final finalSAR = _getFinalSAR(n, sar, i, isUP, dataList);
        //出现行情反转，充值AF加速因子
        if (isUP != finalSAR.second) {
          af = minAF;
        }
        sar = finalSAR.first;
        isUP = finalSAR.second;
      }
      dataList[i].sar = sar;
      dataList[i].sarIsUp = isUP;
      //预算下一天的sar值

      /// SAR(Tn)=SAR(Tn-1)+AF(Tn)*[EP(Tn-1)-SAR(Tn-1)]
      /// SAR(1) = SAR(0) + AF(1)*[EP(0)-SAR(0)] 第1天
      /// 2、极点价EP的确定
      /// 若Tn周期为上涨趋势（SAR在K线下方），EP(Tn-1)为Tn-1周期的最高价，若Tn周期为下跌趋势（SAR在K线上方），EP(Tn-1)为Tn-1周期的最低价；
      if (isUP) {
        ep = preData.high;
      } else {
        ep = preData.low;
      }

      /// 3、加速因子AF的确定
      /// (a)加速因子初始值为0.02，即AF(T0)=0.02；
      /// (b)若Tn-1，Tn周期都为上涨趋势时，当Tn周期的最高价>Tn-1周期的最高价,则AF(Tn)=AF(Tn-1)+0.02， 当Tn周期的最高价<=Tn-1周期的最高价,则AF(Tn)=AF(Tn-1)，但加速因子AF最高不超过0.2；
      /// (c)若Tn-1，Tn周期都为下跌趋势时，当Tn周期的最低价<Tn-1周期的最低价,则AF(Tn)=AF(Tn-1)+0.02， 当Tn周期的最低价>=Tn-1周期的最低价,则AF(Tn)=AF(Tn-1)；
      /// (d)任何一次行情的转变，加速因子AF都必须重新由0.02起算；
      /// 比如，Tn-1周期为上涨趋势，Tn周期为下跌趋势(或Tn-1下跌，Tn上涨)，AF(Tn)需重新由0.02为基础进 行计算，即AF(Tn)=AF(T0)=0.02；
      /// (e)加速因子AF最高不超过0.2,当AF>0.2时，维持最大值；
      if (isUP) {
        if (dataList[i].high > preData.high) {
          af = af + minAF;
        }
      } else {
        if (dataList[i].low < preData.low) {
          af = af + minAF;
        }
      }
      if (af > maxAF) {
        af = maxAF;
      }
      sar = sar + af * (ep - sar);
      preData = dataList[i];
    }
  }

  /// 确定当天最终的SAR值
  ///
  /// - Parameters:
  ///   - num: 趋势判断周期
  ///   - sar: 预算的sar值
  ///   - index: 该周期位置
  ///   - isUP: 趋势
  ///   - dataList: 数据集合
  /// - Returns: 最终值，是否行情翻转
  static Pair<double, bool> _getFinalSAR(
      int num, double sar, int index, bool isUP, List<KLineEntity> datas) {
    /// 4、确定今天的SAR值
    /// (a)通过公式SAR(Tn)=SAR(Tn-1)+AF(Tn)*[EP(Tn-1)-SAR(Tn-1)]，计算出Tn周期的值；
    /// (b)若Tn周期为上涨趋势，当SAR(Tn)>Tn周期的收盘价，则Tn周期最终 SAR值应为num天周期段的最高价中的最大值，
    /// 当SAR(Tn)<=Tn周期的收盘价，则Tn周期最终SAR值为SAR(Tn)，即 SAR=SAR(Tn)；
    /// (c)若Tn周期为下跌趋势，当SAR(Tn)<Tn周期的收盘价，则Tn周期最终 SAR值应为num天周期的最低价中的最小值，
    /// 当SAR(Tn)>=Tn周期的收盘价，则Tn周期最终SAR值为SAR(Tn)，即 SAR=SAR(Tn)；

    var finalSAR = sar;
    var finalIsUP = isUP;
    var start = index;
    if (isUP) {
      if (sar > datas[index].close) {
        //收盘跌破SAR，转向做空
        //以今天开始数前num天的最高价
        do {
          finalSAR = max(datas[start].high, finalSAR); //获取最大值
          start -= 1; //递减直到num天前
        } while (start >= max(index - num + 1, 0));
        finalIsUP = false;
      }
    } else {
      if (sar < datas[index].close) {
        //收盘突破SAR，转向做多
        //以今天开始数前num天的最低价
        do {
          finalSAR = min(datas[start].low, finalSAR); //获取最小值
          start -= 1; //递减直到num天前
        } while (start >= max(index - num + 1, 0));

        finalIsUP = true;
      }
    }

    return Pair(finalSAR, finalIsUP);
  }

/**
*  EMA(n) = 2 / (n + 1) * (C(n) - EMA(n - 1)) + EMA(n - 1)
*  C(n):本期收盘价格
*/
  static _calcEMA(List<KLineEntity> dataList, List<int> emaDayList) {
    List<double> ema = List<double>.filled(emaDayList.length, 0);
    if (dataList.isNotEmpty) {
      for (int i = 0; i < dataList.length; i++) {
        KLineEntity entity = dataList[i];
        final closePrice = entity.close;
        entity.emaValueList = List<double>.filled(emaDayList.length, 0);
        for (int j = 0; j < emaDayList.length; j++) {
          if (i == 0) {
            entity.emaValueList?[j] = closePrice;
          } else {
            entity.emaValueList?[j] = _calcEMAWithLast(
                dataList[i - 1].emaValueList![j], closePrice, emaDayList[j]);
          }
        }
      }
    }
  }

  static _calcMA(List<KLineEntity> dataList, List<int> maDayList) {
    List<double> ma = List<double>.filled(maDayList.length, 0);

    if (dataList.isNotEmpty) {
      for (int i = 0; i < dataList.length; i++) {
        KLineEntity entity = dataList[i];
        final closePrice = entity.close;
        entity.maValueList = List<double>.filled(maDayList.length, 0);

        for (int j = 0; j < maDayList.length; j++) {
          ma[j] += closePrice;
          if (i == maDayList[j] - 1) {
            entity.maValueList?[j] = ma[j] / maDayList[j];
          } else if (i >= maDayList[j]) {
            ma[j] -= dataList[i - maDayList[j]].close;
            entity.maValueList?[j] = ma[j] / maDayList[j];
          } else {
            entity.maValueList?[j] = 0;
          }
        }
      }
    }
  }

  static void _calcBOLL(List<KLineEntity> dataList, int n, int k) {
    _calcBOLLMA(n, dataList);
    for (int i = 0; i < dataList.length; i++) {
      KLineEntity entity = dataList[i];
      if (i >= n) {
        double md = 0;
        for (int j = i - n + 1; j <= i; j++) {
          double c = dataList[j].close;
          double m = entity.BOLLMA!;
          double value = c - m;
          md += value * value;
        }
        md = md / (n - 1);
        md = sqrt(md);
        entity.mb = entity.BOLLMA!;
        entity.up = entity.mb! + k * md;
        entity.dn = entity.mb! - k * md;
      }
    }
  }

  static void _calcBOLLMA(int day, List<KLineEntity> dataList) {
    double ma = 0;
    for (int i = 0; i < dataList.length; i++) {
      KLineEntity entity = dataList[i];
      ma += entity.close;
      if (i == day - 1) {
        entity.BOLLMA = ma / day;
      } else if (i >= day) {
        ma -= dataList[i - day].close;
        entity.BOLLMA = ma / day;
      } else {
        entity.BOLLMA = null;
      }
    }
  }

  static void _calcMACD(
      List<KLineEntity> dataList, int short, int long, int signalPeriod) {
    double emaShort = 0;
    double emaLong = 0;
    double dif = 0;
    double dea = 0;
    double macd = 0;

    for (int i = 0; i < dataList.length; i++) {
      KLineEntity entity = dataList[i];
      final closePrice = entity.close;
      if (i == 0) {
        emaShort = closePrice;
        emaLong = closePrice;
      } else {
        // EMA（12） = 前一日EMA（12） X 11/13 + 今日收盘价 X 2/13
        emaShort =
            emaShort * (short - 1) / (short + 1) + closePrice * 2 / (short + 1);
        // EMA（26） = 前一日EMA（26） X 25/27 + 今日收盘价 X 2/27
        emaLong =
            emaLong * (long - 1) / (long + 1) + closePrice * 2 / (long + 1);
      }
      // DIF = EMA（12） - EMA（26） 。
      // 今日DEA = （前一日DEA X 8/10 + 今日DIF X 2/10）
      // 用（DIF-DEA）*2即为MACD柱状图。
      dif = emaShort - emaLong;
      dea = dea * (signalPeriod - 1) / (signalPeriod + 1) +
          dif * 2 / (signalPeriod + 1);
      macd = (dif - dea) * 2;
      entity.dif = dif;
      entity.dea = dea;
      entity.macd = macd;
    }
  }

  static void _calcVolumeMA(List<KLineEntity> dataList) {
    double volumeMa5 = 0;
    double volumeMa10 = 0;

    for (int i = 0; i < dataList.length; i++) {
      KLineEntity entry = dataList[i];

      volumeMa5 += entry.vol;
      volumeMa10 += entry.vol;

      if (i == 4) {
        entry.MA5Volume = (volumeMa5 / 5);
      } else if (i > 4) {
        volumeMa5 -= dataList[i - 5].vol;
        entry.MA5Volume = volumeMa5 / 5;
      } else {
        entry.MA5Volume = 0;
      }

      if (i == 9) {
        entry.MA10Volume = volumeMa10 / 10;
      } else if (i > 9) {
        volumeMa10 -= dataList[i - 10].vol;
        entry.MA10Volume = volumeMa10 / 10;
      } else {
        entry.MA10Volume = 0;
      }
    }
  }

  static void _calcRSI(List<KLineEntity> dataList, List<int> periods) {
    for (int i = 0; i < periods.length; i++) {
      _calcRSISingle(dataList, periods[i], i, periods.length);
    }
  }

  static void _calcRSISingle(List<KLineEntity> dataList, int period,
      int position, int periodListLength) {
    double? rsi;
    double rsiABSEma = 0;
    double rsiMaxEma = 0;
    for (int i = 0; i < dataList.length; i++) {
      KLineEntity entity = dataList[i];
      if (entity.rsi == null) {
        entity.rsi = List.filled(periodListLength, 0);
      }
      final double closePrice = entity.close;
      if (i == 0) {
        rsi = 0;
        rsiABSEma = 0;
        rsiMaxEma = 0;
      } else {
        double rMax = max(0, closePrice - dataList[i - 1].close.toDouble());
        double rAbs = (closePrice - dataList[i - 1].close.toDouble()).abs();

        rsiMaxEma = (rMax + (period - 1) * rsiMaxEma) / period;
        rsiABSEma = (rAbs + (period - 1) * rsiABSEma) / period;
        rsi = (rsiMaxEma / rsiABSEma) * 100;
      }
      if (i < 13) rsi = null;
      if (rsi != null && rsi.isNaN) rsi = null;
      entity.rsi![position] = rsi ?? 0;
    }
  }

  static void _calculateKDJ(
      List<KLineEntity> dataList, int period, int maPeriod1, int maPeriod2) {
    List<double> highList = [];
    List<double> lowList = [];
    List<double> rsvList = [];
    List<double> kList = [];
    List<double> dList = [];
    List<double> jList = [];

    double preK = 50.0;
    double preD = 50.0;

    for (int i = 0; i < dataList.length; i++) {
      double high = dataList[i].close;
      double low = dataList[i].close;
      highList.add(high);
      lowList.add(low);

      for (int j = i; j > i - period; j--) {
        if (j >= 0) {
          if (dataList[j].close > high) {
            high = dataList[j].close;
          }
          if (dataList[j].close < low) {
            low = dataList[j].close;
          }
        }
      }

      double rsv = 0.0;
      if (high != low) {
        rsv = (dataList[i].close - low) / (high - low) * 100;
      }
      rsvList.add(rsv);

      double k = 0.0;
      double d = 0.0;
      if (i >= period - 1) {
        double ma1 =
            _calculateMA(rsvList.sublist(i - maPeriod1 + 1, i + 1), maPeriod1);
        double ma2 =
            _calculateMA(rsvList.sublist(i - maPeriod2 + 1, i + 1), maPeriod2);
        k = (2 * preK + ma1) / 3;
        d = (2 * preD + k) / 3;
        jList.add(3 * k - 2 * d);
        preK = k;
        preD = d;
      } else {
        jList.add(0);
      }
      kList.add(k);
      dList.add(d);
    }

    for (int i = 0; i < dataList.length; i++) {
      dataList[i].k = kList[i];
      dataList[i].d = dList[i];
      dataList[i].j = jList[i];
    }
  }

  static double _calculateMA(List<double> dataList, int period) {
    double sum = 0.0;
    for (int i = 0; i < period; i++) {
      sum += dataList[i];
    }
    return sum / period;
  }

  static void _calcWR(List<KLineEntity> dataList, List<int> values) {
    for (int j = 0; j < values.length; j++) {
      double r;
      int value = values[j];
      for (int i = 0; i < dataList.length; i++) {
        KLineEntity entity = dataList[i];
        if (entity.r.length != values.length) {
          entity.r = List.filled(values.length, 0);
        }
        int startIndex = i - value;
        if (startIndex < 0) {
          startIndex = 0;
        }
        double max14 = double.minPositive;
        double min14 = double.maxFinite;
        for (int index = startIndex; index <= i; index++) {
          max14 = max(max14, dataList[index].high);
          min14 = min(min14, dataList[index].low);
        }
        if (i < (value - 1)) {
          entity.r[j] = -10;
        } else {
          r = -100 * (max14 - dataList[i].close) / (max14 - min14);
          if (r.isNaN) {
            entity.r[j] = null;
          } else {
            entity.r[j] = r;
          }
        }
      }
    }
  }

  static void _calcCCI(List<KLineEntity> dataList) {
    final size = dataList.length;
    final count = 14;
    for (int i = 0; i < size; i++) {
      final kline = dataList[i];
      final tp = (kline.high + kline.low + kline.close) / 3;
      final start = max(0, i - count + 1);
      var amount = 0.0;
      var len = 0;
      for (int n = start; n <= i; n++) {
        amount += (dataList[n].high + dataList[n].low + dataList[n].close) / 3;
        len++;
      }
      final ma = amount / len;
      amount = 0.0;
      for (int n = start; n <= i; n++) {
        amount +=
            (ma - (dataList[n].high + dataList[n].low + dataList[n].close) / 3)
                .abs();
      }
      final md = amount / len;
      kline.cci = ((tp - ma) / 0.015 / md);
      if (kline.cci!.isNaN) {
        kline.cci = 0.0;
      }
    }
  }

  static void _calcOBV(List<KLineEntity> dataList) {
    // # 把成交量换算成万手
    for (var i = 0; i < dataList.length; i++) {
      final data = dataList[i];
      final volByHand = data.vol / 1000000;
      if (i == 0) {
        data.obv = 0;
      } else {
        final preData = dataList[i - 1];
        if (data.close > preData.close) {
          data.obv = (preData.obv ?? 0) + volByHand;
        } else {
          data.obv = (preData.obv ?? 0) - volByHand;
        }
      }
    }
  }
}

class StockRSIUtils {
  List<double> stochRSI(
      List<KLineEntity> dataList, int period, int kPeriod, int dPeriod) {
    final prices = dataList.map((e) => e.close).toList();
    List<double> rsiList = rsi(prices, period);
    List<double> stochList = List.generate(rsiList.length - period + 1, (i) {
      int start = i;
      int end = i + period;
      double max = rsiList.sublist(start, end).reduce((a, b) => a > b ? a : b);
      double min = rsiList.sublist(start, end).reduce((a, b) => a < b ? a : b);
      return (rsiList[end - 1] - min) / (max - min);
    });
    List<double> dList = ma(stochList, kPeriod);
    dList = ma(dList, dPeriod);
    for (int i = 0; i < dataList.length; i++) {
      dataList[dataList.length - 1 - i].stochK =
          stochList.length - 1 > i ? stochList[stochList.length - 1 - i] : 0;
      dataList[dataList.length - 1 - i].stochD =
          dList.length - 1 > i ? dList[dList.length - 1 - i] : 0;
    }
    return [stochList.last, dList.last];
  }

  List<double> rsi(List<double> prices, int period) {
    List<double> changes =
        List.generate(prices.length - 1, (i) => prices[i + 1] - prices[i]);
    List<double> gains = changes.map((change) => max(change, 0.0)).toList();
    List<double> losses = changes.map((change) => max(-change, 0.0)).toList();
    List<double> avgGains = ma(gains, period);
    List<double> avgLosses = ma(losses, period);
    return List.generate(
        avgGains.length, (i) => 100 - 100 / (1 + avgGains[i] / avgLosses[i]));
  }

  List<double> ma(List<double> values, int period) {
    return List.generate(values.length - period + 1, (i) {
      return values.sublist(i, i + period).reduce((a, b) => a + b) / period;
    });
  }
}
