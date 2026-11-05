import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:k_chart/flutter_k_chart.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXKlineDataParamsState extends StateNotifier<MSXKlineDataParams?> {
  MSXKlineDataParamsState(super.state);

  factory MSXKlineDataParamsState.defaultState() {
    final defaultParams = MSXKlineDataParams(
      spotSelectedInterval: MSXKlineInterval.minute15,
      futuresSelectedInterval: MSXKlineInterval.minute15,
      spotSortIntervals: MSXKlineInterval.spotDefaultSortedCases(),
      futuresSortIntervals: MSXKlineInterval.futuresDefaultSortedCases(),
      onChainSelectedInterval: MSXKlineInterval.minute15,
      onChainSortIntervals: MSXKlineInterval.onChainDefaultSortedCases(),
      stockSortIntervals: MSXKlineInterval.stockDefaultSortedCases(),
      stockSelectedInterval: MSXKlineInterval.minute15,
      // Provider 首帧和配置加载失败的回退也开启 MA，与首次偏好读取保持一致。
      mainStates: [MainState.MA],
      secondaryStates: [],
    );
    return MSXKlineDataParamsState(defaultParams);
  }

  /// 更新现货K线选中的时间间隔
  void updateSpotSelectedInterval(MSXKlineInterval interval) {
    state = MSXKlineDataParams(
      spotSelectedInterval: interval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setSpotSelectedInterval(interval);
  }

  /// 更新股票K线选中的时间间隔
  void updateStockSelectedInterval(MSXKlineInterval interval) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSelectedInterval: interval,
      stockSortIntervals: state?.stockSortIntervals,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setStockSelectedInterval(interval);
  }
  /// 更新on chain K线选中的时间间隔
  void updateOnChainSelectedInterval(MSXKlineInterval interval) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: interval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setOnChainSelectedInterval(interval);
  }

  /// 更新现货K线选中的时间间隔
  void updateFuturesSelectedInterval(MSXKlineInterval interval) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: interval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setFuturesSelectedInterval(interval);
  }

  /// 更新现货时间间隔排序
  void updateSpotSortIntervals(List<MSXKlineInterval> intervals) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: intervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setSpotSortIntervals(intervals);
  }

  /// 更新现货时间间隔排序
  void updateStockSortIntervals(List<MSXKlineInterval> intervals) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: intervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setStockSortIntervals(intervals);
  }
  /// 更新OnChain时间间隔排序
  void updateOnChainSortIntervals(List<MSXKlineInterval> intervals) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: intervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setOnChainSortIntervals(intervals);
  }

  /// 更新合约时间间隔排序
  void updateFuturesSortIntervals(List<MSXKlineInterval> intervals) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: intervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setFuturesSortIntervals(intervals);
  }

  /// 更新主线指标
  void updateMainStates(List<MainState> states) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: states,
      secondaryStates: state?.secondaryStates,
    );
    MSXKlineDataPrefs.setMainStates(states);
  }

  /// 更新次线指标
  void updateSecondaryStates(List<SecondaryState> states) {
    state = MSXKlineDataParams(
      spotSelectedInterval: state?.spotSelectedInterval,
      futuresSelectedInterval: state?.futuresSelectedInterval,
      spotSortIntervals: state?.spotSortIntervals,
      futuresSortIntervals: state?.futuresSortIntervals,
      onChainSelectedInterval: state?.onChainSelectedInterval,
      onChainSortIntervals: state?.onChainSortIntervals,
      stockSortIntervals: state?.stockSortIntervals,
      stockSelectedInterval: state?.stockSelectedInterval,
      mainStates: state?.mainStates,
      secondaryStates: states,
    );
    MSXKlineDataPrefs.setSecondaryStates(states);
  }
}
