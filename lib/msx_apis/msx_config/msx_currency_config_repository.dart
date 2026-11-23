import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

/// 币种配置请求函数，默认指向 `MSXHomeRepository().currencies`。
typedef MSXCurrencyConfigLoader = Future<dynamic> Function({
  String? version,
  bool includeHidden,
});

class MSXCurrencyConfigRepository {
  MSXCurrencyConfigRepository._internal({
    MSXCurrencyConfigLoader? loader,
    void Function(Map currencyConfig)? saveCache,
    List<MSXCurrencyConfig>? Function()? readCache,
  })  : _loader = loader,
        _saveCache = saveCache,
        _readCache = readCache;

  /// 测试用实例：注入请求和本地缓存，避免依赖网络与 MMKV。
  @visibleForTesting
  factory MSXCurrencyConfigRepository.forTest({
    required MSXCurrencyConfigLoader loader,
    void Function(Map currencyConfig)? saveCache,
    List<MSXCurrencyConfig>? Function()? readCache,
  }) =>
      MSXCurrencyConfigRepository._internal(
        loader: loader,
        saveCache: saveCache ?? (_) {},
        readCache: readCache ?? () => null,
      );

  final MSXCurrencyConfigLoader? _loader;
  final void Function(Map currencyConfig)? _saveCache;
  final List<MSXCurrencyConfig>? Function()? _readCache;

  /// 统一请求入口：普通币币配置一律带 includeHidden=true。
  Future<dynamic> _fetch({String? version}) {
    final loader = _loader ?? MSXHomeRepository().currencies;
    return loader(version: version, includeHidden: true);
  }

  void _save(Map config) {
    final save = _saveCache;
    if (save != null) {
      save(config);
    } else {
      MSXConfigPrefs.setCurrencyConfig(currencyConfig: config);
    }
  }

  List<MSXCurrencyConfig>? _read() {
    final read = _readCache;
    return read != null ? read() : MSXConfigPrefs.getCurrencyConfig();
  }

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
    final value = _read();
    if (value != null) {
      _disposalData(value);
    }
  }

  void cleanUpdateCurrencyConfig() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    _lastVersion = null;
    updateCurrencyConfig();
  }

  /// 更新市场配置
  Future<void> updateCurrencyConfig() {
    // 环境切换已关闭本进程的连接，保留当前缓存和版本。
    if (MSXEnvironmentSwitchGate.blocked) return Future<void>.value();
    _isLoading = true;
    return _fetch(version: _lastVersion).then((value) {
      _isLoading = false;

      MSXCurrencyConfigVersion? version =
          value != null ? MSXCurrencyConfigVersion.fromJson(value) : null;
      final currencies = version?.currencies;
      _lastVersion = version?.version;

      if (currencies != null) {
        _save(value);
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
    if (MSXEnvironmentSwitchGate.blocked) {
      return _cacheCurrencyDatas.values.toList();
    }
    final result = await _fetch();
    _isLoading = false;

    MSXCurrencyConfigVersion? version =
        result != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
    final currencies = version?.currencies;
    _lastVersion = version?.version;

    if (currencies != null) {
      _save(result);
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
    // 停用后读取只检查已有缓存，避免为惰性刷新调度任务。
    if (MSXEnvironmentSwitchGate.blocked) return _cacheCurrencyDatas.isNotEmpty;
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
      dynamic value = await _fetch();
      MSXCurrencyConfigVersion? version =
          value != null ? MSXCurrencyConfigVersion.fromJson(value) : null;
      final currencies = version?.currencies;
      return currencies;
    }
  }

  /// 选币、资产等列表用的币种配置：过滤 is_display=0 的隐藏币，
  /// 隐藏币在 [heldCurrencies]（小写币种名，用户持有余额）中时仍保留。
  /// 按币种或 id 查 logo、名称请继续用含隐藏币的 [getCurrencyConfig] 等方法。
  List<MSXCurrencyConfig> getDisplayCurrencyConfig(
      {Set<String> heldCurrencies = const {}}) {
    return filterDisplayable(getAllCurrencyConfig() ?? const [],
        heldCurrencies: heldCurrencies);
  }

  /// [getDisplayCurrencyConfig] 的异步版本，缓存为空时等待接口返回
  Future<List<MSXCurrencyConfig>> asynGetDisplayCurrencyConfig(
      {Set<String> heldCurrencies = const {}}) async {
    final list = await asynGetAllCurrencyConfig();
    return filterDisplayable(list ?? const [], heldCurrencies: heldCurrencies);
  }

  static List<MSXCurrencyConfig> filterDisplayable(
    Iterable<MSXCurrencyConfig> configs, {
    Set<String> heldCurrencies = const {},
  }) {
    return configs
        .where((config) =>
            config.isDisplayed ||
            heldCurrencies.contains(config.currency?.toLowerCase()))
        .toList();
  }

  /// 从余额列表中取出数量大于 0 的币种（小写），金额无法解析时视为无余额
  static Set<String> currenciesWithPositiveAmount<T>(
    Iterable<T?>? items, {
    required String? Function(T item) currency,
    required String? Function(T item) amount,
  }) {
    final result = <String>{};
    for (final item in items ?? Iterable<T?>.empty()) {
      if (item == null) continue;
      final name = currency(item)?.toLowerCase();
      final value = Decimal.tryParse(amount(item)?.trim() ?? '');
      if (name != null && value != null && value > Decimal.zero) {
        result.add(name);
      }
    }
    return result;
  }

  Future<MSXCurrencyConfig?> getCurrencyConfigSync(
      {required String currency}) async {
    if (_cacheCurrencyDatas.isNotEmpty) {
      return _cacheCurrencyDatas[currency.toLowerCase()];
    } else {
      final value = _read();
      if (value != null) {
        _disposalData(value);
        return _cacheCurrencyDatas[currency.toLowerCase()];
      } else {
        final result = await _fetch(version: _lastVersion);
        // 本地无缓存时解析的是接口响应 result，而不是本地缓存 value（此时必为 null）
        MSXCurrencyConfigVersion? version =
            result != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
        final currencies = version?.currencies;
        if (currencies != null) {
          _lastVersion = version?.version;
          _save(result);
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
      final value = _read();
      if (value != null) {
        _disposalData(value);
        return _cacheCurrencyIdDatas[currencyId];
      } else {
        final result = await _fetch(version: _lastVersion);
        // 本地无缓存时解析的是接口响应 result，而不是本地缓存 value（此时必为 null）
        MSXCurrencyConfigVersion? version =
            result != null ? MSXCurrencyConfigVersion.fromJson(result) : null;
        final currencies = version?.currencies;
        if (currencies != null) {
          _lastVersion = version?.version;
          _save(result);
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
