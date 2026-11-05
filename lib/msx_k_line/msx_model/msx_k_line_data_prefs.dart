import 'package:dartx/dartx.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:k_chart/flutter_k_chart.dart';


class MSXKlineDataPrefs {
  static Future<MSXKlineDataParams> getAwaitSP() async {
    var spotSelectedInterval = await getSpotSelectedInterval();
    var futuresSelectedInterval = await getFuturesSelectedInterval();
    var onChainSelectedInterval = await getOnChainSelectedInterval();
    var stockSelectedInterval = await getStockSelectedInterval();
    var spotSortIntervals = await getSpotSortIntervals();
    var futuresSortIntervals = await getFuturesSortIntervals();
    var onChainSortIntervals = await getOnChainSortIntervals();
    var stockSortIntervals = await getStockSortIntervals();
    var mainStates = await getMainStates();
    var secondaryStates = await getSecondaryStates();

    var data = MSXKlineDataParams(
      spotSelectedInterval: spotSelectedInterval,
      futuresSelectedInterval: futuresSelectedInterval,
      spotSortIntervals: spotSortIntervals,
      futuresSortIntervals: futuresSortIntervals,
      onChainSortIntervals: onChainSortIntervals,
      onChainSelectedInterval: onChainSelectedInterval,
      stockSortIntervals: stockSortIntervals,
      stockSelectedInterval: stockSelectedInterval,
      mainStates: mainStates,
      secondaryStates: secondaryStates,
    );
    return data;
  }

  /// 设置现货K线选中的时间间隔
  static void setSpotSelectedInterval(MSXKlineInterval interval) async {
    
    MSXMMKVUtil.setString('spotSelectedInterval', interval.value);
  }

  static void setStockSelectedInterval(MSXKlineInterval interval) async {
    
    MSXMMKVUtil.setString('stockSelectedInterval', interval.value);
  }

  /// 设置on chain K线选中的时间间隔
  static void setOnChainSelectedInterval(MSXKlineInterval interval) async {
    
    MSXMMKVUtil.setString('onChainSelectedInterval', interval.value);
  }

  /// 获取现货K线选中的时间间隔
  static Future<MSXKlineInterval> getSpotSelectedInterval() async {
    
    final key = MSXMMKVUtil.getString('spotSelectedInterval');
    return MSXKlineInterval.fromString(key,
        defaultInterval: MSXKlineInterval.minute15);
  }

  /// 获取stock K线选中的时间间隔
  static Future<MSXKlineInterval> getStockSelectedInterval() async {
    
    final key = MSXMMKVUtil.getString('stockSelectedInterval');
    return MSXKlineInterval.fromString(key,
        defaultInterval: MSXKlineInterval.minute15);
  }

  /// 获取onCHain K线选中的时间间隔
  static Future<MSXKlineInterval> getOnChainSelectedInterval() async {
    
    final key = MSXMMKVUtil.getString('onChainSelectedInterval');
    return MSXKlineInterval.fromString(key,
        defaultInterval: MSXKlineInterval.minute15);
  }

  /// 设置合约K线选中的时间间隔
  static void setFuturesSelectedInterval(MSXKlineInterval interval) async {
    
    MSXMMKVUtil.setString('futuresSelectedInterval', interval.value);
  }

  /// 获取合约K线选中的时间间隔
  static Future<MSXKlineInterval> getFuturesSelectedInterval() async {
    
    final key = MSXMMKVUtil.getString('futuresSelectedInterval');
    return MSXKlineInterval.fromString(key,
        defaultInterval: MSXKlineInterval.minute15);
  }

  /// 设置现货时间间隔排序
  static void setSpotSortIntervals(List<MSXKlineInterval> intervals) async {
    
    MSXMMKVUtil.setStringList(
        'spotSortIntervals', intervals.map((e) => e.value).toList());
  }

  /// 设置现货时间间隔排序
  static void setStockSortIntervals(List<MSXKlineInterval> intervals) async {
    
    MSXMMKVUtil.setStringList(
        'stockSortIntervals', intervals.map((e) => e.value).toList());
  }

  /// 设置OnChain时间间隔排序
  static void setOnChainSortIntervals(List<MSXKlineInterval> intervals) async {
    
    MSXMMKVUtil.setStringList(
        'onChainSortIntervals', intervals.map((e) => e.value).toList());
  }

  /// 获取现货时间间隔排序
  static Future<List<MSXKlineInterval>> getSpotSortIntervals() async {
    
    final keys = MSXMMKVUtil.getStringList('spotSortIntervals');
    if (keys != null) {
      return keys.map((e) => MSXKlineInterval.fromString(e)).toList();
    } else {
      return MSXKlineInterval.spotDefaultSortedCases();
    }
  }

  static Future<List<MSXKlineInterval>> getStockSortIntervals() async {
    
    final keys = MSXMMKVUtil.getStringList('stockSortIntervals');
    if (keys != null) {
      return keys.map((e) => MSXKlineInterval.fromString(e)).toList();
    } else {
      return MSXKlineInterval.stockDefaultSortedCases();
    }
  }

  /// 获取onChain时间间隔排序
  static Future<List<MSXKlineInterval>> getOnChainSortIntervals() async {
    
    final keys = MSXMMKVUtil.getStringList('onChainSortIntervals');
    if (keys != null) {
      return keys.map((e) => MSXKlineInterval.fromString(e)).toList();
    } else {
      return MSXKlineInterval.onChainDefaultSortedCases();
    }
  }

  /// 设置合约时间间隔排序
  static void setFuturesSortIntervals(List<MSXKlineInterval> intervals) async {
    
    MSXMMKVUtil.setStringList(
        'futuresSortIntervals', intervals.map((e) => e.value).toList());
  }

  /// 获取合约时间间隔排序
  static Future<List<MSXKlineInterval>> getFuturesSortIntervals() async {
    
    final keys = MSXMMKVUtil.getStringList('futuresSortIntervals');
    if (keys != null) {
      return keys.map((e) => MSXKlineInterval.fromString(e)).toList();
    } else {
      return MSXKlineInterval.futuresDefaultSortedCases();
    }
  }

  /// 设置主线指标
  static Future<void> setMainStates(List<MainState> states, {
    void Function(String key, List<String> value)? writeStringList,
  }) async {
    
    final statesList = states.map((e) {
      switch (e) {
        case MainState.MA:
          return 'ma';
        case MainState.EMA:
          return 'ema';
        case MainState.BOLL:
          return 'boll';
        case MainState.SAR:
          return 'sar';
      }
    }).toList();
    final write = writeStringList ?? MSXMMKVUtil.setStringList;
    // 同步旧键保持兼容；新键区分升级前的空默认值与用户主动关闭全部指标。
    write('mainStates', statesList);
    write('mainStatesSelectionV2', statesList);
  }

  /// 获取主线指标；可注入读取函数以隔离原生存储进行测试。
  static Future<List<MainState>> getMainStates({
    List<String>? Function(String key)? readStringList,
  }) async {
    
    final read = readStringList ?? MSXMMKVUtil.getStringList;
    final selection = read('mainStatesSelectionV2');
    final keys = selection ?? read('mainStates');
    // 旧版空选择升级为默认 MA；新版保存的空选择仍代表用户主动关闭。
    if (selection == null && (keys == null || keys.isEmpty)) {
      return [MainState.MA];
    }
    if (keys != null) {
      final states = keys.mapNotNull((e) {
        if (e == 'ma') {
          return MainState.MA;
        } else if (e == 'ema') {
          return MainState.EMA;
        } else if (e == 'boll') {
          return MainState.BOLL;
        } else if (e == 'sar') {
          return MainState.SAR;
        } else {
          return null;
        }
      }).toList();
      return states;
    } else {
      // 没有有效存储结果时保持与 Provider 首帧一致的默认指标。
      return [MainState.MA];
    }
  }

  /// 设置次线指标
  static void setSecondaryStates(List<SecondaryState> states) async {
    
    final statesList = states.map((e) {
      switch (e) {
        case SecondaryState.VOL:
          return 'vol';
        case SecondaryState.MACD:
          return 'macd';
        case SecondaryState.KDJ:
          return 'kdj';
        case SecondaryState.RSI:
          return 'rsi';
        case SecondaryState.WR:
          return 'wr';
        case SecondaryState.OBV:
          return 'obv';
        case SecondaryState.StochRSI:
          return 'stochrsi';
      }
    }).toList();
    MSXMMKVUtil.setStringList('secondaryStates', statesList);
  }

  /// 获取次线指标
  static Future<List<SecondaryState>> getSecondaryStates() async {
    
    final keys = MSXMMKVUtil.getStringList('secondaryStates');
    if (keys != null) {
      final states = keys.mapNotNull((e) {
        if (e == 'vol') {
          return SecondaryState.VOL;
        } else if (e == 'macd') {
          return SecondaryState.MACD;
        } else if (e == 'kdj') {
          return SecondaryState.KDJ;
        } else if (e == 'rsi') {
          return SecondaryState.RSI;
        } else if (e == 'wr') {
          return SecondaryState.WR;
        } else if (e == 'obv') {
          return SecondaryState.OBV;
        } else if (e == 'stochrsi') {
          return SecondaryState.StochRSI;
        } else {
          return null;
        }
      }).toList();
      return states;
    } else {
      return [];
    }
  }
}
