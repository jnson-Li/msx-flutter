import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXEtfMarketConfigRepository {
  MSXEtfMarketConfigRepository._internal();

  static final MSXEtfMarketConfigRepository _singleton =
      MSXEtfMarketConfigRepository._internal();

  factory MSXEtfMarketConfigRepository() => _singleton;

  bool _isLoading = false;
  DateTime _lastUpdateTime = DateTime.now();

  final Map<String, MSXETFMarketConfig> _cacheSymbolData =
      <String, MSXETFMarketConfig>{};

  ///从本地缓存中拿一下市场配置
  void getSPMarketConfig() {

    final value = MSXConfigPrefs.getEtfMarketConfig();
    if (value != null) {
      _disposalData(value);
    }
  }

  /// 更新市场配置
  void updateMarketConfig() {
    _isLoading = true;
    MSXHomeRepository().etfList().then((value) {
      _isLoading = false;

      List<MSXETFMarketConfig>? list;
      if (value != null) {
        if (value is List) {
          try {
            list = value.map((e) => MSXETFMarketConfig.fromJson(e)).toList();
          } catch (e) {
            logger.e('$e');
          }
        }
      }

      if (list != null) {
        MSXConfigPrefs.setEtfMarketConfig(marketConfig: value);
        _disposalData(list);
      }

      _lastUpdateTime = DateTime.now();
    },
    ).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  // 整理数据
  void _disposalData(List<MSXETFMarketConfig> symbols) {
    for (var config in symbols) {
      final symbol = config.symbol;
      if (symbol != null) {
        _cacheSymbolData[symbol] = config;
      }
    }
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheSymbolData.isEmpty) {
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
  MSXETFMarketConfig? getEtfMarketConfig({required String symbol}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolData[symbol];
  }

  ///接口获取
  Future<List<MSXETFMarketConfig>> getEtfMarketConfigFromApi() async {
    final result = await MSXHomeRepository().etfList();
    _isLoading = false;

    List<MSXETFMarketConfig>? list;
    if (result != null) {
      if (result is List) {
        list = result.map((e) => MSXETFMarketConfig.fromJson(e)).toList();
      }
    }

    if (list != null) {
      MSXConfigPrefs.setEtfMarketConfig(marketConfig: result);
      _disposalData(list);
    }

    _lastUpdateTime = DateTime.now();

    return list ?? [];
  }

  /// 获取全部市场配置
  List<MSXETFMarketConfig> getAllMarketConfig() {
    _detectCacheDataIsAvailable();
    return _cacheSymbolData.values.toList();
  }
}
