import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:k_chart/flutter_k_chart.dart';

class MSXKlineDataParams {
  MSXKlineDataParams(
      {this.spotSelectedInterval,
      this.futuresSelectedInterval,
      this.spotSortIntervals,
      this.futuresSortIntervals,
      this.stockSelectedInterval,
      this.stockSortIntervals,
      this.onChainSelectedInterval,
      this.onChainSortIntervals,
      this.mainStates,
      this.secondaryStates});

  /// 现货K线选中的时间间隔
  MSXKlineInterval? spotSelectedInterval;

  /// 合约K线选中的时间间隔
  MSXKlineInterval? futuresSelectedInterval;

  /// on chain K线选中的时间间隔
  MSXKlineInterval? onChainSelectedInterval;

  /// 股票 K线选中的时间间隔
  MSXKlineInterval? stockSelectedInterval;

  /// 现货时间间隔排序
  List<MSXKlineInterval>? spotSortIntervals;

  /// 合约时间间隔排序
  List<MSXKlineInterval>? futuresSortIntervals;

  /// 合约时间间隔排序
  List<MSXKlineInterval>? onChainSortIntervals;


  /// stock时间间隔排序
  List<MSXKlineInterval>? stockSortIntervals;

  /// 主线指标
  List<MainState>? mainStates;

  /// 次线指标
  List<SecondaryState>? secondaryStates;
}
