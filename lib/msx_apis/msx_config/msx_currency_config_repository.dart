import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXCurrencyConfigRepository {
  MSXCurrencyConfigRepository._internal();

  static final MSXCurrencyConfigRepository _singleton =
      MSXCurrencyConfigRepository._internal();

  factory MSXCurrencyConfigRepository() => _singleton;

  bool _isLoading = false;
  String? _lastVersion;
  DateTime _lastUpdateTime = DateTime.now();

  final Map<String, MSXCurrencyConfig> _cacheCurrencyDatas =
      <String, MSXCurrencyConfig>{};
  final Map<int, MSXCurrencyConfig> _cacheCurrencyIdDatas =
      <int, MSXCurrencyConfig>{};

  ///从本地缓存中拿一下市场配置
  void getSPCurrencyConfig() {
    final value = MSXConfigPrefs.getCurrencyConfig();
    if (value != null) {
      _disposalData(value);
    }
  }

  void cleanUpdateCurrencyConfig() {
    _lastVersion = null;
    updateCurrencyConfig();
  }

  /// 更新市场配置
  Future<void> updateCurrencyConfig() {
    _isLoading = true;
    return MSXHomeRepository().currencies(version: _lastVersion).then((value) {
      _isLoading = false;

      MSXCurrencyConfigVersion? version =
          value != null ? MSXCurrencyConfigVersion.fromJson(value) : null;
      final currencies = version?.currencies;
      _lastVersion = version?.version;

      if (currencies != null) {
        MSXConfigPrefs.setCurrencyConfig(currencyConfig: value);
        _disposalData(currencies);
      }
      _lastUpdateTime = DateTime.now();
    }).onError((error, stackTrace) {
      _isLoading = false;
      logger.e(error.toString());
    });
  }

  ///强制接口请求
  Future<List<MSXCurrencyConfig>> getCurrencyConfigFromApi() async {
    final result = await MSXHomeRepository().currencies();
    _isLoading = false;

    MSXCurrencyConfigVersion? version =
        result != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
    final currencies = version?.currencies;
    _lastVersion = version?.version;

    if (currencies != null) {
      MSXConfigPrefs.setCurrencyConfig(currencyConfig: result);
      _disposalData(currencies);
    }

    _lastUpdateTime = DateTime.now();

    return version?.currencies ?? [];
  }

  // 整理数据
  void _disposalData(List<MSXCurrencyConfig> currencies) {
    for (var config in currencies) {
      final currency = config.currency?.toLowerCase();
      if (currency != null) {
        _cacheCurrencyDatas[currency] = config;
      }
      final id = config.id;
      if (id != null) {
        _cacheCurrencyIdDatas[id] = config;
      }
    }
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheCurrencyDatas.isEmpty) {
      if (_isLoading == false) {
        updateCurrencyConfig();
      }
      return false;
    } else {
      if (DateTime.now().difference(_lastUpdateTime).inSeconds > 10) {
        if (_isLoading == false) {
          updateCurrencyConfig();
        }
      }
      return true;
    }
  }

  /// 获取币种配置
  MSXCurrencyConfig? getCurrencyConfig({required String currency}) {
    _detectCacheDataIsAvailable();
    return _cacheCurrencyDatas[currency.toLowerCase()];
  }

  /// 根据币种 id 获取币种配置
  MSXCurrencyConfig? getCurrencyConfigById({required int currencyId}) {
    _detectCacheDataIsAvailable();
    return _cacheCurrencyIdDatas[currencyId];
  }

  /// 获取全部币种配置
  List<MSXCurrencyConfig>? getAllCurrencyConfig() {
    _detectCacheDataIsAvailable();
    return _cacheCurrencyDatas.values.toList();
  }

  ///异步获取所有币种配置
  Future<List<MSXCurrencyConfig>?> asynGetAllCurrencyConfig() async {
    if (_detectCacheDataIsAvailable()) {
      return _cacheCurrencyDatas.values.toList();
    } else {
      dynamic value = await MSXHomeRepository().currencies(version: null);
      MSXCurrencyConfigVersion? version =
          value != null ? MSXCurrencyConfigVersion.fromJson(value) : null;
      final currencies = version?.currencies;
      return currencies;
    }
  }

  Future<MSXCurrencyConfig?> getCurrencyConfigSync(
      {required String currency}) async {
    if (_cacheCurrencyDatas.isNotEmpty) {
      return _cacheCurrencyDatas[currency.toLowerCase()];
    } else {
      final value = await MSXConfigPrefs.getCurrencyConfig();
      if (value != null) {
        _disposalData(value);
        return _cacheCurrencyDatas[currency.toLowerCase()];
      } else {
        final result =
            await MSXHomeRepository().currencies(version: _lastVersion);
        MSXCurrencyConfigVersion? version =
            value != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
        final currencies = version?.currencies;
        if (currencies != null) {
          MSXConfigPrefs.setCurrencyConfig(currencyConfig: result);
          _disposalData(currencies);
          return _cacheCurrencyDatas[currency.toLowerCase()];
        }
      }
    }
    return null;
  }

  Future<MSXCurrencyConfig?> getCurrencyConfigByIdSync(
      {required int currencyId}) async {
    if (_cacheCurrencyIdDatas.isNotEmpty) {
      return _cacheCurrencyIdDatas[currencyId];
    } else {
      final value = await MSXConfigPrefs.getCurrencyConfig();
      if (value != null) {
        _disposalData(value);
        return _cacheCurrencyIdDatas[currencyId];
      } else {
        final result =
            await MSXHomeRepository().currencies(version: _lastVersion);
        MSXCurrencyConfigVersion? version =
            value != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
        final currencies = version?.currencies;
        if (currencies != null) {
          MSXConfigPrefs.setCurrencyConfig(currencyConfig: result);
          _disposalData(currencies);
          return _cacheCurrencyIdDatas[currencyId];
        }
      }
    }
    return null;
  }

  /// 币种ids
  List<MSXCurrencyConfig> getSpotCoinList(List<int>? ids) {
    if (ids != null && ids.isNotEmpty) {
      List<MSXCurrencyConfig> list = [];
      for (var id in ids) {
        _detectCacheDataIsAvailable();

        MSXCurrencyConfig? config = _cacheCurrencyIdDatas[id];
        if (config != null) {
          list.add(config);
        }
      }
      return list;
    } else {
      _detectCacheDataIsAvailable();
      return _cacheCurrencyDatas.values.toList();
    }
  }
}
