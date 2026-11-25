
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXLeverMarketConfigRepository{

  MSXLeverMarketConfigRepository._internal();

  static final MSXLeverMarketConfigRepository _singleton =
  MSXLeverMarketConfigRepository._internal();

  factory MSXLeverMarketConfigRepository() => _singleton;

  bool _isLoading = false;
  DateTime _lastUpdateTime = DateTime.now();

  final Map<String, MSXLeverMarketConfig> _cacheSymbolDatas =
  <String, MSXLeverMarketConfig>{};

  ///从本地缓存中拿一下市场配置
  void getSPMarketConfig() {

    final value = MSXConfigPrefs.getLeverMarketConfig();
    if (value != null) {
      _disposalData(value);
    }
  }

  /// 更新市场配置
  void updateMarketConfig() {
    _isLoading = true;
    MSXHomeRepository().lever().then((value) {
      _isLoading = false;

      List<MSXLeverMarketConfig>? leverList;
      if (value != null) {
        if (value is List) {
          try{
            leverList = value.map((e) => MSXLeverMarketConfig.fromJson(e)).toList();
          }catch(e){
            logger.e('$e');
          }
        }
      }

      if (leverList != null) {
        MSXConfigPrefs.setLeverMarketConfig(marketConfig: value);
        _disposalData(leverList);
      }

      _lastUpdateTime = DateTime.now();
    },
    ).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  // 整理数据
  void _disposalData(List<MSXLeverMarketConfig> symbols) {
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
  MSXLeverMarketConfig? getLeverMarketConfig({required String symbol}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas[symbol];
  }


  ///接口获取
  Future<List<MSXLeverMarketConfig>> getLeverMarketConfigFromApi() async {
    final result = await MSXHomeRepository().lever();
    _isLoading = false;

    List<MSXLeverMarketConfig>? leverList;
    if (result != null) {
      if (result is List) {
        leverList = result.map((e) => MSXLeverMarketConfig.fromJson(e)).toList();
      }
    }

    if (leverList != null) {
      MSXConfigPrefs.setLeverMarketConfig(marketConfig: result);
      _disposalData(leverList);
    }

    _lastUpdateTime = DateTime.now();

    return leverList ?? [];
  }

  /// 获取全部市场配置
  List<MSXLeverMarketConfig> getAllMarketConfig() {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas.values.toList();
  }
}