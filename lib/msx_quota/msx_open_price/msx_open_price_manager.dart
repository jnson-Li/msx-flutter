import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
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

  /// 单测跳过网络、时区和前后台监听，避免初始化本地存储。
  @visibleForTesting
  static bool debugSkipPlatformBindings = false;

  Map<String, MSXOpenPriceBean> _spotOpenPriceMap = {};
  Map<String, MSXOpenPriceBean> _futureOpenPriceMap = {};

  /// RWA 现货今开。和币币分开缓存，详情解析 RWA ticker 时只查这张表。
  final Map<String, MSXOpenPriceBean> _rwaSpotOpenPriceMap = {};

  /// RWA 合约今开。和普通合约分开缓存，RWA ticker 只查这张表。
  final Map<String, MSXOpenPriceBean> _rwaFutureOpenPriceMap = {};

  Timer? _loopTimer;
  Timer? _spotRetryTimer;
  Timer? _futureRetryTimer;
  Timer? _rwaSpotRetryTimer;
  Timer? _rwaFutureRetryTimer;

  int _spotRetryInterval = 3;
  int _futureRetryInterval = 3;
  int _rwaSpotRetryInterval = 3;
  int _rwaFutureRetryInterval = 3;

  MSXOpenPriceManager._() {
    if (debugSkipPlatformBindings) {
      return;
    }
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
    _resetRwaSpotRetryTimer();
    _resetRwaFutureRetryTimer();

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
      _resetRwaSpotRetryTimer();
      _resetRwaFutureRetryTimer();
    }
  }

  void _updateOpenPrice() {
    _updateSpotOpenPrice();
    _updateRwaSpotOpenPrice();
    _updateFutureOpenPrice();
    _updateRwaFutureOpenPrice();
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

  /// 拉取 RWA 现货今开。接口与币币相同，用 assetType=1 分开，避免写进币币表。
  Future<void> _updateRwaSpotOpenPrice() async {
    final result = await MSXQuotaApi.getSpotOpenPrice(
      assetType: msxRwaSpotAssetType,
    );

    _rwaSpotOpenPriceMap.clear();
    if (result.isNotEmpty) {
      _resetRwaSpotRetryTimer();
      for (final value in result) {
        final symbol = value.symbol ?? '';
        if (symbol.isEmpty) {
          continue;
        }
        _rwaSpotOpenPriceMap[symbol] = value;
      }
    }

    if (_rwaSpotOpenPriceMap.isEmpty) {
      _rwaSpotRetryTimer = Timer(Duration(seconds: _rwaSpotRetryInterval), () {
        _rwaSpotRetryInterval = _rwaSpotRetryInterval * 2;
        _updateRwaSpotOpenPrice();
      });
    }
  }

  /// 拉取 RWA 合约今开。路径与普通合约相同，用 assetType=rwa 分开。
  Future<void> _updateRwaFutureOpenPrice() async {
    final result = await MSXQuotaApi.getFutureOpenPrice(
      assetType: msxRwaFuturesAssetType,
    );

    _rwaFutureOpenPriceMap.clear();
    if (result.isNotEmpty) {
      _resetRwaFutureRetryTimer();
      for (final value in result) {
        final symbol = value.symbol ?? '';
        if (symbol.isEmpty) {
          continue;
        }
        _rwaFutureOpenPriceMap[symbol] = value;
        final key = _rwaFutureSymbolKey(symbol);
        if (key != symbol) {
          _rwaFutureOpenPriceMap[key] = value;
        }
      }
    }

    if (_rwaFutureOpenPriceMap.isEmpty) {
      _rwaFutureRetryTimer = Timer(
        Duration(seconds: _rwaFutureRetryInterval),
        () {
          _rwaFutureRetryInterval = _rwaFutureRetryInterval * 2;
          _updateRwaFutureOpenPrice();
        },
      );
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

  void _resetRwaSpotRetryTimer() {
    _rwaSpotRetryInterval = 3;
    _rwaSpotRetryTimer?.cancel();
    _rwaSpotRetryTimer = null;
  }

  void _resetRwaFutureRetryTimer() {
    _rwaFutureRetryInterval = 3;
    _rwaFutureRetryTimer?.cancel();
    _rwaFutureRetryTimer = null;
  }

  String? getSpotOpenPrice(String symbol, String? open24H) {
    return _spotOpenPriceMap[symbol]?.price;
  }

  /// RWA 现货今开。没有缓存时返回空，调用方保留 24 小时涨跌幅。
  String? getRwaSpotOpenPrice(String symbol, String? open24H) {
    return _rwaSpotOpenPriceMap[symbol]?.price;
  }

  String? getRwaSpotPriceChangeOrigin(
      String symbol, String? close, String? cr24h) {
    final openPrice = _rwaSpotOpenPriceMap[symbol]?.price;
    String? result = cr24h;

    if (openPrice != null && close != null) {
      final openD = openPrice.decimal;
      if (openD > Decimal.zero) {
        result = ((close.decimal - openD) / openD)
            .toDecimal(scaleOnInfinitePrecision: 5)
            .toString();
      }
    }

    return result;
  }

  /// 单测写入币币今开，不触发网络刷新。
  @visibleForTesting
  void debugReplaceSpotOpenPrices(Iterable<MSXOpenPriceBean> prices) {
    _spotOpenPriceMap
      ..clear()
      ..addEntries(
        prices
            .where((item) => (item.symbol ?? '').isNotEmpty)
            .map((item) => MapEntry(item.symbol!, item)),
      );
  }

  /// 单测写入 RWA 今开，不触发网络刷新。
  @visibleForTesting
  void debugReplaceRwaSpotOpenPrices(Iterable<MSXOpenPriceBean> prices) {
    _rwaSpotOpenPriceMap
      ..clear()
      ..addEntries(
        prices
            .where((item) => (item.symbol ?? '').isNotEmpty)
            .map((item) => MapEntry(item.symbol!, item)),
      );
  }

  MSXOpenPriceBean? _rwaFutureOpen(String symbol) {
    final direct = _rwaFutureOpenPriceMap[symbol];
    if (direct != null) {
      return direct;
    }
    final key = _rwaFutureSymbolKey(symbol);
    if (key == symbol) {
      return null;
    }
    return _rwaFutureOpenPriceMap[key];
  }

  /// 和 RWA 合约列表使用同一套币对键。
  String _rwaFutureSymbolKey(String symbol) {
    return symbol.replaceAll('-', '_').trim().toLowerCase();
  }

  /// 单测写入 RWA 合约今开，不触发网络刷新。
  @visibleForTesting
  void debugReplaceRwaFutureOpenPrices(Iterable<MSXOpenPriceBean> prices) {
    _rwaFutureOpenPriceMap.clear();
    for (final item in prices) {
      final symbol = item.symbol ?? '';
      if (symbol.isEmpty) {
        continue;
      }
      _rwaFutureOpenPriceMap[symbol] = item;
      final key = _rwaFutureSymbolKey(symbol);
      if (key != symbol) {
        _rwaFutureOpenPriceMap[key] = item;
      }
    }
  }

  /// 单测写入普通合约今开，不触发网络刷新。
  @visibleForTesting
  void debugReplaceFutureOpenPrices(Iterable<MSXOpenPriceBean> prices) {
    _futureOpenPriceMap
      ..clear()
      ..addEntries(
        prices
            .where((item) => (item.symbol ?? '').isNotEmpty)
            .map((item) => MapEntry(item.symbol!, item)),
      );
  }

  @visibleForTesting
  void debugClearOpenPrices() {
    _spotOpenPriceMap.clear();
    _rwaSpotOpenPriceMap.clear();
    _futureOpenPriceMap.clear();
    _rwaFutureOpenPriceMap.clear();
  }

  String? getFutureOpenPrice(String symbol, String? open24H) {
    return _futureOpenPriceMap[symbol]?.price;
  }

  /// RWA 合约今开。没有缓存时返回空，调用方保留 ticker 的 `r`。
  String? getRwaFutureOpenPrice(String symbol, String? open24H) {
    return _rwaFutureOpen(symbol)?.price;
  }

  String? getRwaFuturePriceChangeOrigin(
      String symbol, String? close, String? cr24h) {
    final openPrice = _rwaFutureOpen(symbol)?.price;
    String? result = cr24h;

    if (openPrice != null && close != null) {
      final openD = openPrice.decimal;
      if (openD > Decimal.zero) {
        result = ((close.decimal - openD) / openD)
            .toDecimal(scaleOnInfinitePrecision: 5)
            .toString();
      }
    }

    return result;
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
