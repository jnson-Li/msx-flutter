import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_quota/msx_api/msx_quota_api.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

///从后台返回前台需要刷新
///网络变化需要刷新
///固定每个整点需要刷新
///如果刷新失败，需要有重试机制

class MSXOpenPriceManager {
  static late final _instance = MSXOpenPriceManager._();
  factory MSXOpenPriceManager() => _instance;

  Map<String, MSXOpenPriceBean> _spotOpenPriceMap = {};
  Map<String, MSXOpenPriceBean> _futureOpenPriceMap = {};

  Timer? _loopTimer;
  Timer? _spotRetryTimer;
  Timer? _futureRetryTimer;

  int _spotRetryInterval = 3;
  int _futureRetryInterval = 3;

  MSXOpenPriceManager._() {
    /// 监听网络变化
    Connectivity()
        .onConnectivityChanged
        .skip(1)
        .listen((List<ConnectivityResult> results) async {
      if (results.isNotEmpty &&
          results.any((result) => result != ConnectivityResult.none)) {
        _executeTask();
      }
    });
    // Connectivity()
    //     .onConnectivityChanged
    //     .skip(1)
    //     .listen((ConnectivityResult result) async {
    //   if (result != ConnectivityResult.none) {
    //     _executeTask();
    //   }
    // });
    timeZoneSettingController.timezoneRx.listen((value) {
      _executeTask();
    });
    MSXAppLifecycleManager().addLifecycleStateListener(_lifecycleFunc);
  }

  void _executeTask() {
    _resetSpotRetryTimer();
    _resetFutureRetryTimer();

    _updateOpenPrice();

    _loopTimer?.cancel();

    DateTime now = DateTime.now();
    DateTime nextHour =
        DateTime(now.year, now.month, now.day, now.hour + 1, 0, 1);
    Duration delay = nextHour.difference(now);
    _loopTimer = Timer(delay, () {
      _loopTimer = null;
      _executeTask();
    });
  }

  Future<void> _lifecycleFunc(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      _executeTask();
    } else if (state == AppLifecycleState.paused) {
      _loopTimer?.cancel();
      _loopTimer = null;

      _resetSpotRetryTimer();
      _resetFutureRetryTimer();
    }
  }

  void _updateOpenPrice() {
    _updateSpotOpenPrice();
    _updateFutureOpenPrice();
  }

  Future<void> _updateSpotOpenPrice() async {
    List<MSXOpenPriceBean> result = await MSXQuotaApi.getSpotOpenPrice();

    _spotOpenPriceMap.clear();
    if (result.isNotEmpty) {
      _resetSpotRetryTimer();
      result.forEach((value) {
        _spotOpenPriceMap[value.symbol ?? ''] = value;
      });
    }

    if (_spotOpenPriceMap.length == 0) {
      _spotRetryTimer = Timer(Duration(seconds: _spotRetryInterval), () {
        _spotRetryInterval = _spotRetryInterval * 2;
        _updateSpotOpenPrice();
      });
    }
  }

  Future<void> _updateFutureOpenPrice() async {
    List<MSXOpenPriceBean> result = await MSXQuotaApi.getFutureOpenPrice();

    _futureOpenPriceMap.clear();
    if (result.isNotEmpty) {
      _resetFutureRetryTimer();

      result.forEach((value) {
        _futureOpenPriceMap[value.symbol ?? ''] = value;
      });
    }
    if (_futureOpenPriceMap.length == 0) {
      _futureRetryTimer = Timer(Duration(seconds: _futureRetryInterval), () {
        _futureRetryInterval = _futureRetryInterval * 2;
        _updateSpotOpenPrice();
      });
    }
  }

  void _resetFutureRetryTimer() {
    _futureRetryInterval = 3;
    _futureRetryTimer?.cancel();
    _futureRetryTimer = null;
  }

  void _resetSpotRetryTimer() {
    _spotRetryInterval = 3;
    _spotRetryTimer?.cancel();
    _spotRetryTimer = null;
  }

  String? getSpotOpenPrice(String symbol, String? open24H) {
    return _spotOpenPriceMap[symbol]?.price;
  }

  String? getFutureOpenPrice(String symbol, String? open24H) {
    return _futureOpenPriceMap[symbol]?.price;
  }

  String? getSpotPriceChange(String symbol, String? close, String? cr24h) {
    String? openPrice = _spotOpenPriceMap[symbol]?.price;
    if (openPrice != null && close != null) {
      return _calcPercent(close, openPrice);
    }
    return cr24h;
  }

  String? getSpotPriceChangeOrigin(
      String symbol, String? close, String? cr24h) {
    String? openPrice = _spotOpenPriceMap[symbol]?.price;
    String? result = cr24h;

    if (openPrice != null && close != null) {
      Decimal openD = openPrice.decimal;

      if (openD > Decimal.zero) {
        result = ((close.decimal - openD) / openD)
            .toDecimal(scaleOnInfinitePrecision: 5)
            .toString();
      }
    }

    return result;
  }

  String? getFuturePriceChange(String symbol, String? close, String? cr24h) {
    String? openPrice = _futureOpenPriceMap[symbol]?.price;
    if (openPrice != null && close != null) {
      return _calcPercent(close, openPrice);
    }
    return cr24h;
  }

  String? getFuturePriceChangeOrigin(
      String symbol, String? close, String? cr24h) {
    String? openPrice = _futureOpenPriceMap[symbol]?.price;
    String? result = cr24h;

    if (openPrice != null && close != null) {
      Decimal openD = openPrice.decimal;
      if (openD > Decimal.zero) {
        result = ((close.decimal - openD) / openD)
            .toDecimal(scaleOnInfinitePrecision: 5)
            .toString();
      }
    }
    return result;
  }

  /// return +5.1%, -5.1%
  String? _calcPercent(
    String close,
    String openPrice,
  ) {
    Decimal openD = openPrice.decimal;
    if (openD > Decimal.zero) {
      Decimal percent = ((close.decimal - openD) * Decimal.fromInt(100) / openD)
          .toDecimal(scaleOnInfinitePrecision: 5);
      String percentString = percent.toStringAsFixed(2);
      if (percent > Decimal.zero) {
        return '+${percentString}%';
      }
      return '${percentString}%';
    }
    return null;
  }
}
