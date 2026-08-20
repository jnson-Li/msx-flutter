import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';

import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXStocksMarketConfigRepository {
  MSXStocksMarketConfigRepository._internal();

  static final MSXStocksMarketConfigRepository _singleton =
  MSXStocksMarketConfigRepository._internal();

  factory MSXStocksMarketConfigRepository() => _singleton;

  bool _isLoading = false;
  String? _lastVersion;
  DateTime _lastUpdateTime = DateTime.now();

  final Map<String, MSXSpotMarketConfig> _cacheSymbolDatas =
      <String, MSXSpotMarketConfig>{};

  ///从本地缓存中拿一下市场配置
  void getSPStocksMarketConfig() {

    final value = MSXConfigPrefs.getStocksMarketConfig();
    if (value != null) {
      _disposalData(value);
    }
  }

  /// 更新市场配置
  void updateMarketConfig() {
    _isLoading = true;
    stocksDataController.updateStockSymbolList().then((version){
      _isLoading = false;

      final symbols = version?.symbols;
      _lastVersion = version?.version;

      if (symbols != null) {
        MSXConfigPrefs.setStocksMarketConfig(marketConfig: version!.toJson());
        _disposalData(symbols);
      }

      _lastUpdateTime = DateTime.now();
    }).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

    /// 更新市场配置
  Future<void> updateMarketConfigFuture({bool useCache = true}) async {
    _isLoading = true;
    await  stocksDataController.updateStockSymbolList().then((version){
      _isLoading = false;

      final symbols = version?.symbols;
      _lastVersion = version?.version;

      if (symbols != null) {
        MSXConfigPrefs.setMarketConfig(marketConfig: version!.toJson());
        _disposalData(symbols);
      }

      _lastUpdateTime = DateTime.now();
    }).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  // 整理数据
  void _disposalData(List<MSXSpotMarketConfig> symbols) {
    for (var config in symbols) {
      final symbol = config.symbol;
      if (symbol != null) {
        _cacheSymbolDatas[symbol] = config;
      }
    }
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheSymbolDatas.isEmpty) {
      if (_isLoading == false) {
        updateMarketConfig();
      }
      return false;
    } else {
      if (DateTime.now().difference(_lastUpdateTime).inSeconds > 30) {
        if (_isLoading == false) {
          updateMarketConfig();
        }
      }
      return true;
    }
  }

  /// 获取市场配置
  // MSXSpotMarketConfig? getStocksMarketConfig({required String symbol}) {
  //   _detectCacheDataIsAvailable();
  //   return _cacheSymbolDatas[symbol];
  // }

  ///获取数量步进
  double? getTickerSize({required String symbol}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas[symbol]
        ?.filters
        ?.firstWhereOrNull((element) => element.filter == 'QUANTITY')
        ?.tickSize
        ?.toDoubleOrNull();
  }

  /// 获取价格步进
  double? getPriceTickSize({required String symbol}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas[symbol]
        ?.filters
        ?.firstWhereOrNull((element) => element.filter == 'PRICE')
        ?.tickSize
        ?.toDoubleOrNull();
  }

  ///接口获取
  Future<List<MSXSpotMarketConfig>> getStocksMarketConfigFromApi() async {
    MSXSpotMarketConfigVersion? version = await stocksDataController.updateStockSymbolList();
    _isLoading = false;

    final symbols = version?.symbols;
    _lastVersion = version?.version;

    if (symbols != null) {
      MSXConfigPrefs.setMarketConfig(marketConfig: version!.toJson());
      _disposalData(symbols);
    }

    _lastUpdateTime = DateTime.now();

    return version?.symbols ?? [];
  }

  /// 获取全部市场配置
  List<MSXSpotMarketConfig> getAllMarketConfig() {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas.values.toList();
  }

}
