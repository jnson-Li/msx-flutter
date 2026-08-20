import 'package:dartx/dartx.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXFuturesMarketConfigRepository {
  MSXFuturesMarketConfigRepository._internal();

  static final MSXFuturesMarketConfigRepository _singleton =
      MSXFuturesMarketConfigRepository._internal();

  factory MSXFuturesMarketConfigRepository() => _singleton;

  //U本位数据
  bool _isLoadingU = false;
  String? _lastVersionU;
  DateTime _lastUpdateTimeU = DateTime.now();

  final Map<String?, MSXFuturesSymbolModel> _cacheUSymbolDatas =
      <String?, MSXFuturesSymbolModel>{};

  //币本位数据
  bool _isLoadingB = false;
  String? _lastVersionB;
  DateTime _lastUpdateTimeB = DateTime.now();

  final Map<String?, MSXFuturesSymbolModel> _cacheBSymbolDatas =
      <String?, MSXFuturesSymbolModel>{};

  ///从本地缓存中拿一下市场配置
  void getSPMarketConfig({required bool isUFutures}) {


    final value = MSXConfigPrefs.getFuturesMarketConfig(isUFutures: isUFutures);
    if (value != null) {
      _disposalData(value, isUFutures: isUFutures);
    }
  }

  /// 更新市场配置
  void updateMarketConfig({required bool isUFutures}) {
    if (isUFutures) {
      _isLoadingU = true;
    } else {
      _isLoadingB = true;
    }
    MSXHomeRepository()
        .futuresSymbol(
            version: isUFutures ? _lastVersionU : _lastVersionB,
            isUFutures: isUFutures)
        .then((value) {
      if (isUFutures) {
        _isLoadingU = false;
      } else {
        _isLoadingB = false;
      }

      MSXFuturesMarketConfigVersion? version =
          value != null ? MSXFuturesMarketConfigVersion.fromJson(value) : null;
      final symbols = version?.symbols;
      if (isUFutures) {
        _lastVersionU = version?.version;
      } else {
        _lastVersionB = version?.version;
      }

      if (symbols != null) {
        MSXConfigPrefs.setFuturesMarketConfig(
            marketList: symbols, isUFutures: isUFutures);
        _disposalData(symbols, isUFutures: isUFutures);
      }

      if (isUFutures) {
        _lastUpdateTimeU = DateTime.now();
      } else {
        _lastUpdateTimeB = DateTime.now();
      }
    }).onError((error, stackTrace) {
      if (isUFutures) {
        _isLoadingU = false;
      } else {
        _isLoadingB = false;
      }
      logger.e(error.toString());
    });
  }

  // 整理数据
  void _disposalData(List<MSXFuturesSymbolModel> symbols,
      {required bool isUFutures}) {
    for (var config in symbols) {
      final symbol = config.symbol;
      if (symbol.isNotNullOrEmpty) {
        if (isUFutures) {
          _cacheUSymbolDatas[symbol] = config;
        } else {
          _cacheBSymbolDatas[symbol] = config;
        }
      }
    }
  }

  bool _detectCacheDataIsAvailable({required bool isUFutures}) {
    if (isUFutures) {
      if (_cacheUSymbolDatas.isEmpty) {
        if (_isLoadingU == false) {
          updateMarketConfig(isUFutures: isUFutures);
        }
        return false;
      } else {
        if (DateTime.now().difference(_lastUpdateTimeU).inSeconds > 30) {
          if (_isLoadingU == false) {
            updateMarketConfig(isUFutures: isUFutures);
          }
        }
        return true;
      }
    } else {
      if (_cacheBSymbolDatas.isEmpty) {
        if (_isLoadingB == false) {
          updateMarketConfig(isUFutures: isUFutures);
        }
        return false;
      } else {
        if (DateTime.now().difference(_lastUpdateTimeB).inSeconds > 30) {
          if (_isLoadingB == false) {
            updateMarketConfig(isUFutures: isUFutures);
          }
        }
        return true;
      }
    }
  }

  /// 获取市场配置
  MSXFuturesSymbolModel? getFuturesMarketConfig(
      {required String symbol, required bool isUFutures}) {
    _detectCacheDataIsAvailable(isUFutures: isUFutures);
    if (isUFutures) {
      return _cacheUSymbolDatas[symbol];
    }
    return _cacheBSymbolDatas[symbol];
  }

  /// 获取合约配置（缓存优先，网络用于更新）
  ///
  /// 获取顺序与策略：
  /// 1) 内存缓存：若内存已有数据则直接返回；
  ///    - 如果距离上次更新超过 30 秒，异步发起刷新。
  /// 2) 本地缓存：若内存为空，尝试读取本地缓存；
  ///    - 读到数据则回填内存并立即返回，异步发起刷新。
  /// 3) 网络请求：当内存与本地缓存都没有时，发起网络请求；
  ///    - 成功后更新本地与内存缓存并返回。
  ///
  /// 其它说明：
  /// - 过期判断基于 `_lastUpdateTimeU` / `_lastUpdateTimeB`（TTL 30 秒）。
  /// - 并发保护：使用 `_isLoadingU` / `_isLoadingB` 避免重复请求。
  /// - 版本跟踪：网络响应中的 version 会写入 `_lastVersionU` / `_lastVersionB`。
  Future<List<MSXFuturesSymbolModel>> getFuturesMarketConfigFromApi(
      {required bool isUFutures}) async {
    // 1) 优先返回内存缓存
    final Map<String?, MSXFuturesSymbolModel> cache =
        isUFutures ? _cacheUSymbolDatas : _cacheBSymbolDatas;
    if (cache.isNotEmpty) {
      // 内存缓存有效期 30 秒；
      final bool isStale = DateTime.now()
              .difference(isUFutures ? _lastUpdateTimeU : _lastUpdateTimeB)
              .inSeconds >
          30;
      final bool isLoading = isUFutures ? _isLoadingU : _isLoadingB;
      if (isStale && !isLoading) {
        updateMarketConfig(isUFutures: isUFutures);
      }
      return cache.values.toList();
    }

    // 2) 尝试本地缓存
    try {
      final List<MSXFuturesSymbolModel>? local =
          await MSXConfigPrefs.getFuturesMarketConfig(isUFutures: isUFutures);
      if (local != null && local.isNotEmpty) {
        _disposalData(local, isUFutures: isUFutures);
        final bool isLoading = isUFutures ? _isLoadingU : _isLoadingB;
        if (!isLoading) {
          updateMarketConfig(isUFutures: isUFutures);
        }
        return local;
      }
    } catch (e) {
      logger.e(e.toString());
    }

    // 3) 两级缓存均无数据时，才进行网络请求并更新缓存
    try {
      if (isUFutures) {
        _isLoadingU = true;
      } else {
        _isLoadingB = true;
      }

      final result =
          await MSXHomeRepository().futuresSymbol(isUFutures: isUFutures);

      MSXFuturesMarketConfigVersion? version = result != null
          ? MSXFuturesMarketConfigVersion.fromJson(result)
          : null;
      final symbols = version?.symbols ?? <MSXFuturesSymbolModel>[];

      if (isUFutures) {
        _lastVersionU = version?.version;
      } else {
        _lastVersionB = version?.version;
      }
      if (symbols.isNotEmpty) {
        MSXConfigPrefs.setFuturesMarketConfig(
            marketList: symbols, isUFutures: isUFutures);
        _disposalData(symbols, isUFutures: isUFutures);
      }

      if (isUFutures) {
        _lastUpdateTimeU = DateTime.now();
      } else {
        _lastUpdateTimeB = DateTime.now();
      }

      return symbols;
    } catch (error) {
      logger.e(error.toString());
      return <MSXFuturesSymbolModel>[];
    } finally {
      if (isUFutures) {
        _isLoadingU = false;
      } else {
        _isLoadingB = false;
      }
    }
  }

  /// 获取全部市场配置
  List<MSXFuturesSymbolModel> getAllMarketConfig({required bool isUFutures}) {
    _detectCacheDataIsAvailable(isUFutures: isUFutures);
    if (isUFutures) {
      return _cacheUSymbolDatas.values.toList();
    }
    return _cacheBSymbolDatas.values.toList();
  }

  /// 获取是否有合约市场
  bool isContract({required String symbol}) {
    var bean = _cacheUSymbolDatas[symbol] ?? _cacheBSymbolDatas[symbol];
    return bean != null;
  }
}
