import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXFuturesMarketConfigRepository {
  // 生产使用 HTTP/本地缓存，测试注入隔离实现，避免污染单例或访问原生存储。
  MSXFuturesMarketConfigRepository._internal()
      : _loader = ((isU) => MSXHomeRepository().futuresSymbol(isUFutures: isU)),
        _persist = ((symbols, isU) => MSXConfigPrefs.setFuturesMarketConfig(
            marketList: symbols, isUFutures: isU));

  @visibleForTesting
  MSXFuturesMarketConfigRepository.forTesting({
    required Future<dynamic> Function(bool) loader,
    required void Function(List<MSXFuturesSymbolModel>, bool) persist,
  }) : _loader = loader, _persist = persist;

  final Future<dynamic> Function(bool) _loader;
  final void Function(List<MSXFuturesSymbolModel>, bool) _persist;

  static final MSXFuturesMarketConfigRepository _singleton =
      MSXFuturesMarketConfigRepository._internal();

  factory MSXFuturesMarketConfigRepository() => _singleton;

  //U本位数据
  bool _isLoadingU = false;
  DateTime _lastUpdateTimeU = DateTime.now();

  Map<String?, MSXFuturesSymbolModel> _cacheUSymbolDatas =
      <String?, MSXFuturesSymbolModel>{};

  //币本位数据
  bool _isLoadingB = false;
  DateTime _lastUpdateTimeB = DateTime.now();

  Map<String?, MSXFuturesSymbolModel> _cacheBSymbolDatas =
      <String?, MSXFuturesSymbolModel>{};

  ///从本地缓存中拿一下市场配置
  void getSPMarketConfig({required bool isUFutures}) {


    final value = MSXConfigPrefs.getFuturesMarketConfig(isUFutures: isUFutures);
    if (value != null) {
      _disposalData(value, isUFutures: isUFutures);
    }
  }

  /// 启动预热和旧调用方也加入共享目录请求，避免与首页/弹层各发一次 HTTP。
  void updateMarketConfig({required bool isUFutures}) {
    if (isUFutures) {
      _isLoadingU = true;
    } else {
      _isLoadingB = true;
    }
    getFuturesMarketConfigFromApi(isUFutures: isUFutures)
        .catchError((Object error, StackTrace stack) {
      logger.e('合约公共目录刷新失败', error: error, stackTrace: stack);
      return <MSXFuturesSymbolModel>[];
    }).whenComplete(() {
      if (isUFutures) {
        _isLoadingU = false;
      } else {
        _isLoadingB = false;
      }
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

  /// 共享目录入口显式拉取完整快照；失败向上传递并保留旧缓存，
  /// 成功后替换（而非追加），使下架交易对不会永久留在内存中。
  Future<List<MSXFuturesSymbolModel>> refreshFromApi(
      {required bool isUFutures}) async {
    final result = await _loader(isUFutures);
    if (result is! List) throw StateError('Invalid futures symbol snapshot');
    final symbols = MSXFuturesMarketConfigVersion.fromJson(result).symbols!;
    // 空响应不是有效目录：保留内存及本地旧快照，并让共享层保留重试状态。
    // 完整解析、校验和持久化后再整体替换，避免解析/写入失败时暴露半份目录。
    if (symbols.isEmpty) throw StateError('Empty futures symbol snapshot');
    final next = <String?, MSXFuturesSymbolModel>{};
    for (final config in symbols) {
      final symbol = config.symbol;
      if (symbol.isEmpty) {
        throw StateError('Invalid futures symbol');
      }
      next[symbol] = config;
    }
    _persist(symbols, isUFutures);
    if (isUFutures) {
      _cacheUSymbolDatas = next;
      _lastUpdateTimeU = DateTime.now();
    } else {
      _cacheBSymbolDatas = next;
      _lastUpdateTimeB = DateTime.now();
    }
    return symbols;
  }

  /// 旧异步入口统一使用公共目录的有效期、并发合并和失败重试规则。
  Future<List<MSXFuturesSymbolModel>> getFuturesMarketConfigFromApi(
      {required bool isUFutures}) {
    return MSXFuturesMarketDataRepository.instance.load(
        isUFutures ? MSXKlineMarketType.uType : MSXKlineMarketType.cType);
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
