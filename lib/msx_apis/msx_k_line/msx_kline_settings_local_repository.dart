import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_params_state.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_prefs.dart';

import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_params.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_draw_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params.dart';
import 'package:msx/msx_kline_configuration/msx_kline_params/msx_kline_params_state.dart';

/// K线的各种设置选项
StateNotifierProvider<MSXKlineParamsState, MSXKlineParams?> klineParamsProvider =
    StateNotifierProvider((ref) => MSXKlineParamsState.defaultState());

///kline指标相关配置
StateNotifierProvider<MSXKlineIndicatorParamsState, MSXKlineIndicatorParams?>
    klineIndicatorParamsProvider =
    StateNotifierProvider((ref) => MSXKlineIndicatorParamsState.defaultParams());

/// k线数据设置相关配置
StateNotifierProvider<MSXKlineDataParamsState, MSXKlineDataParams?>
    klineDataParamsProvider =
    StateNotifierProvider((ref) => MSXKlineDataParamsState.defaultState());

/// k线画线配置
StateNotifierProvider<MSXKlineDrawParamsState, MSXKlineDrawParams>
    klineDrawParamsProvider =
    StateNotifierProvider((ref) => MSXKlineDrawParamsState.defaultState());

class MSXKlineSettingsLocalRepository {
  /// 添加流数据处理provider对象不一致导致OnChainK线页面ref.watch不生效的问题
  static final StreamController<String> _controller = StreamController<String>.broadcast();
  static Stream<String> get stream => _controller.stream;

  /// 重新加载存在内存的SP进行获取值
  /// 这个是用作多引擎时候内存不共享导致的
  static void initKLineConfigurationReload() async {
    initKLineConfiguration();
  }

  // 初始化配置信息
  static void initKLineConfiguration() async {
    //更新缓存里的kline配置信息
    MSXKlinePrefs.getAwaitSP().then((value) {
      var klineParams = MSXKlineParams(
          lastPriceDisplay: value.lastPriceDisplay,
          countdownDisplay: value.countdownDisplay,
          depthPriceDisplay: value.depthPriceDisplay,
          currentEntrustDisplay: value.currentEntrustDisplay,
          historyEntrustDisplay: value.historyEntrustDisplay,
          holdPosDisplay: value.holdPosDisplay,
          chartHeight: value.chartHeight,
          klineLand: value.klineLand,
          crossFloatingLayer: value.crossFloatingLayer,
          scaleStyle: value.scaleStyle);

      klineParamsProvider =
          StateNotifierProvider((ref) => MSXKlineParamsState(klineParams));
      _controller.add("klineParamsProviderUpdate");
    }).onError((error, stackTrace) {
      klineParamsProvider =
          StateNotifierProvider((ref) => MSXKlineParamsState.defaultState());
      _controller.add("klineParamsProviderUpdate");
    });

    //更新缓存里的kline指标配置信息
    MSXKlineIndicatorPrefs.getAwaitIndicatorSP().then((value) {
      var klineIndicatorParams = MSXKlineIndicatorParams(
        ma: value.ma,
        ema: value.ema,
        boll: value.boll,
        sar: value.sar,
        macd: value.macd,
        kdj: value.kdj,
        obv: value.obv,
        rsi: value.rsi,
        wr: value.wr,
        stochRSI: value.stochRSI,
      );

      klineIndicatorParamsProvider = StateNotifierProvider(
          (ref) => MSXKlineIndicatorParamsState(klineIndicatorParams));
    }).onError((error, stackTrace) {});

    //更新缓存里的k线数据设置相关配置
    MSXKlineDataPrefs.getAwaitSP().then((value) {
      var params = MSXKlineDataParams(
        spotSelectedInterval: value.spotSelectedInterval,
        futuresSelectedInterval: value.futuresSelectedInterval,
        spotSortIntervals: value.spotSortIntervals,
        futuresSortIntervals: value.futuresSortIntervals,
        onChainSortIntervals: value.onChainSortIntervals,
        onChainSelectedInterval: value.onChainSelectedInterval,
        stockSelectedInterval: value.stockSelectedInterval,
        stockSortIntervals: value.stockSortIntervals,
        mainStates: value.mainStates,
        secondaryStates: value.secondaryStates,
      );

      klineDataParamsProvider =
          StateNotifierProvider((ref) => MSXKlineDataParamsState(params));
      _controller.add("klineDataParamsProviderUpdate");
    },
    ).onError((error, stackTrace) {
      klineDataParamsProvider =
          StateNotifierProvider((ref) => MSXKlineDataParamsState.defaultState());
      _controller.add("klineDataParamsProviderUpdate");
    });

    // 更新缓存里的kline drawing配置信息
    MSXKlineDrawPrefs.getAwaitSP().then((value) {
      var drawParams = MSXKlineDrawParams(
        drawingLines: value.drawingLines,
        drawingLineConfig: value.drawingLineConfig,
        isDrawing: value.isDrawing,
        enableMagnet: value.enableMagnet,
        enableContinuous: value.enableContinuous,
        isHiddenDrawingLine: value.isHiddenDrawingLine,
        toolkitLastOffset: value.toolkitLastOffset,
      );

      klineDrawParamsProvider =
          StateNotifierProvider((ref) => MSXKlineDrawParamsState(drawParams));
    }).onError((error, stackTrace) {
      klineDrawParamsProvider =
          StateNotifierProvider((ref) => MSXKlineDrawParamsState.defaultState());
    });
  }
}
