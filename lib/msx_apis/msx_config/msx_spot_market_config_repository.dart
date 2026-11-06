import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_limit_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'dart:async';
import 'msx_market_config_load_gate.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXSpotMarketConfigRepository {
  MSXSpotMarketConfigRepository._internal(
    this.product, {
    Future<MSXSpotMarketConfigVersion> Function(String? version)? rwaLoader,
    DateTime Function()? clock,
  })  : _rwaLoader = rwaLoader ?? _fetchRwaDirectory,
        _clock = clock ?? DateTime.now;

  MSXSpotMarketConfigRepository.rwa({
    required Future<MSXSpotMarketConfigVersion> Function(String? version) loader,
    DateTime Function()? clock,
  }) : this._internal(MSXSpotProduct.rwa, rwaLoader: loader, clock: clock);

  final Future<MSXSpotMarketConfigVersion> Function(String? version) _rwaLoader;
  final DateTime Function() _clock;
  DateTime? _rwaDirectoryUpdatedAt;

  final MSXSpotProduct product;

  static final MSXSpotMarketConfigRepository _singleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.spot);

  static final MSXSpotMarketConfigRepository _rwaSingleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.rwa);

  factory MSXSpotMarketConfigRepository() => _singleton;

  factory MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct product) =>
      product == MSXSpotProduct.rwa ? _rwaSingleton : _singleton;

  bool _isLoading = false;
  final _loadGate = MSXMarketConfigLoadGate();
  String? _lastVersion;
  DateTime _lastUpdateTime = DateTime.now();

  final Map<String, MSXSpotMarketConfig> _cacheSymbolDatas =
      <String, MSXSpotMarketConfig>{};

  // 添加回调
  final List<VoidCallback> _listeners = [];

  // 添加监听器
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  // 移除监听器
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  // 通知监听器
  void _notifyListeners() {
    for (final listener in List<VoidCallback>.from(_listeners)) {
      listener();
    }
  }

  ///从本地缓存中拿一下市场配置
  void getSPMarketConfig() {
    if (product == MSXSpotProduct.rwa) return;
    MSXConfigPrefs.getMarketConfig().then((value) {
      if (value != null) {
        _disposalData(value);
        _notifyListeners();
      }
    });
  }

  /// 更新市场配置（调整)-》使用黑白名单筛选
  void updateMarketConfig() {
    // 源代码
    //  _isLoading = true;
    //     MSXHomeRepository().symbol(version: _lastVersion).then((value) {
    //       _isLoading = false;
    //
    //       MSXSpotMarketConfigVersion? version =
    //           value != null ? MSXSpotMarketConfigVersion.fromJson(value) : null;
    //       final symbols = version?.symbols;
    //       _lastVersion = version?.version;
    //
    //       if (symbols != null) {
    //         MSXConfigPrefs.setMarketConfig(marketConfig: value);
    //         _disposalData(symbols);
    //       }
    //
    //       _lastUpdateTime = DateTime.now();
    //     }).onError((error, stackTrace) {
    //       _isLoading = false;
    //       logger.e(error.toString());
    //     });

    updateMarketConfigWithFilter(useCache: true);
  }

  /// 更新市场配置(调整)-》使用黑白名单筛选
  Future<void> updateMarketConfigFuture({bool useCache = true}) async {
    //源代码
    //    _isLoading = true;
    //     await MSXHomeRepository().symbol(version: useCache ? _lastVersion : null).then((value) {
    //       _isLoading = false;
    //
    //       MSXSpotMarketConfigVersion? version =
    //           value != null ? MSXSpotMarketConfigVersion.fromJson(value) : null;
    //       final symbols = version?.symbols;
    //       _lastVersion = version?.version;
    //
    //       if (symbols != null) {
    //         MSXConfigPrefs.setMarketConfig(marketConfig: value);
    //         _disposalData(symbols);
    //       }
    //
    //       _lastUpdateTime = DateTime.now();
    //     }).onError((error, stackTrace) {
    //       _isLoading = false;
    //       logger.e(error.toString());
    //     });

    // 直接调用带筛选的方法
    await updateMarketConfigWithFilter(useCache: useCache);
  }

  ///接口获取(调整)-》修改为使用黑白名单筛选
  Future<List<MSXSpotMarketConfig>> getSpotMarketConfigFromApi() async {
    //源代码
    //   final result = await MSXHomeRepository().symbol();
    //     _isLoading = false;
    //
    //     MSXSpotMarketConfigVersion? version =
    //         result != null ? MSXSpotMarketConfigVersion.fromJson(result) : null;
    //     final symbols = version?.symbols;
    //     _lastVersion = version?.version;
    //
    //     if (symbols != null) {
    //       MSXConfigPrefs.setMarketConfig(marketConfig: result);
    //       _disposalData(symbols);
    //     }
    //
    //     _lastUpdateTime = DateTime.now();
    //
    //     return version?.symbols ?? [];

    // 使用带筛选的方法更新数据
    await updateMarketConfigWithFilter(useCache: false);

    // 返回当前缓存中的数据（是筛选后的）
    return _cacheSymbolDatas.values.toList();
  }

  /// 等待市场配置进入内存。启动后立刻进入交易页时，symbol 接口可能还在请求中。
  Future<void> ensureMarketConfigReady() async {
    if (product == MSXSpotProduct.rwa) {
      if (_cacheSymbolDatas.values.any(isUsableSpotSymbol)) {
        // 首屏可先绑定已有币对；目录过期时沿用共享请求门，后台检查版本。
        unawaited(updateMarketConfigWithFilter(useCache: true));
        return;
      }
    } else if (_cacheSymbolDatas.isNotEmpty) {
      return;
    }
    // 无可用配置时等待共享请求，冷启动并发调用不会重复发起币对接口。
    await updateMarketConfigWithFilter(useCache: true);
  }

  ///带黑白名单筛选的筛选方法
  Future<void> updateMarketConfigWithFilter({bool useCache = true}) async {
    if (product == MSXSpotProduct.rwa) {
      try {
        await loadRwaDirectory(refresh: !useCache);
      } catch (error) {
        logger.e('RWA 现货配置加载失败，异常类型: ${error.runtimeType}');
      }
      return;
    }
    await _loadGate.run(() => _loadMarketConfigWithFilter(useCache: useCache));
  }

  static Future<MSXSpotMarketConfigVersion> _fetchRwaDirectory(
    String? version,
  ) async {
    final result = await MSXRequest().getGzipJson(
      path: MSXHomeRepository.symbolPath,
      queryParameters: MSXHomeRepository.symbolQuery(
        version: version,
        assetType: msxRwaSpotAssetType,
      ),
    );
    if (result is! Map) throw StateError('RWA 现货目录响应无效');
    return MSXSpotMarketConfigVersion.fromJson(Map<String, dynamic>.from(result));
  }

  /// 首页行情与交易页复用目录。有效缓存优先返回，过期和强制刷新共享在途请求。
  Future<List<MSXSpotMarketConfig>> loadRwaDirectory({bool refresh = false}) async {
    if (product != MSXSpotProduct.rwa) throw StateError('需要 RWA 现货配置仓库');
    final updatedAt = _rwaDirectoryUpdatedAt;
    if (!refresh &&
        updatedAt != null &&
        _clock().difference(updatedAt).inSeconds < 30) {
      return peekAllMarketConfig();
    }

    await _loadGate.run(() async {
      _isLoading = true;
      try {
        // 同版本响应可省略目录。失败保留旧目录和有效期，下一次仍可重试。
        final requestedVersion = refresh ? null : _lastVersion;
        final response = await _rwaLoader(requestedVersion);
        final symbols = response.symbols;
        final unchanged = requestedVersion != null &&
            requestedVersion == response.version &&
            (symbols == null || symbols.isEmpty);
        if (!unchanged && symbols == null) {
          throw StateError('RWA 现货币对目录缺失');
        }
        if (!unchanged) {
          _cacheSymbolDatas
            ..clear()
            ..addEntries(symbols!.where((item) => item.symbol != null)
                .map((item) => MapEntry(item.symbol!, item)));
        }
        _lastVersion = response.version;
        _rwaDirectoryUpdatedAt = _clock();
        _lastUpdateTime = DateTime.now();
        if (!unchanged) _notifyListeners();
      } finally {
        _isLoading = false;
      }
    });
    return peekAllMarketConfig();
  }

  Future<void> _loadMarketConfigWithFilter({required bool useCache}) async {
    _isLoading = true;

    try {
      // 并行发起三个请求（symbol 是原始数据，需要最先获得，然后在根据后面两个接口筛选，为了不影响列表显示，所以并行请求）
      final symbolFuture =
          MSXHomeRepository().symbol(version: useCache ? _lastVersion : null);
      final spotLimitFuture = _getFilteredSpotLimitData();

      // 先等待 symbol 接口完成
      final value = await symbolFuture;

      MSXSpotMarketConfigVersion? version =
          value != null ? MSXSpotMarketConfigVersion.fromJson(value) : null;
      final symbols = version?.symbols;
      _lastVersion = version?.version;

      if (symbols != null) {
        MSXConfigPrefs.setMarketConfig(marketConfig: value);

        // 先用原始数据设置（保持原有逻辑）
        _disposalData(symbols);
        _notifyListeners(); // 第一次通知

        // 2.等待黑白名单数据完成，然后进行筛选
        final spotLimitData = await spotLimitFuture;
        final filteredSymbols =
            _filterSymbolsBySpotLimit(symbols, spotLimitData);
        // 3用筛选后的数据重新设置缓存
        if (filteredSymbols.isNotEmpty) {
          _updateCacheWithFilteredData(filteredSymbols);
          _notifyListeners(); // 最终通知
        }
      }

      _lastUpdateTime = DateTime.now();
    } catch (error) {
      logger.e('现货市场配置加载失败，异常类型: ${error.runtimeType}');
    } finally {
      _isLoading = false;
    }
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

  // 使用筛选后的数据更新缓存
  void _updateCacheWithFilteredData(List<MSXSpotMarketConfig> filteredSymbols) {
    _cacheSymbolDatas.clear();
    for (var config in filteredSymbols) {
      final symbol = config.symbol;
      if (symbol != null) {
        _cacheSymbolDatas[symbol] = config;
      }
    }
  }

  ///黑白名单筛选
  Future<Map<String, Set<String>>> _getFilteredSpotLimitData() async {
    try {
      // 并行获取城市代码和黑白名单数据
      final results = await Future.wait([
        MSXUserIpConfigRepository().getCityCode(),
        MSXSpotLimitManager().getSpotLimitList(),
      ]);

      final userCityCodeStr = results[0] as String?;
      final spotLimitList = results[1] as List<UserSymbolLimitModel>?;
      // 创建结果集合：需要移除的symbol
      final symbolsToRemove = <String>{};

      // 如果城市代码为空或黑白名单数据为空，直接返回空结果
      if (userCityCodeStr == null ||
          userCityCodeStr.isEmpty ||
          spotLimitList == null) {
        return {'symbolsToRemove': symbolsToRemove};
      }

      // 将城市代码转换为整数
      final userCityCode = int.tryParse(userCityCodeStr);
      if (userCityCode == null) {
        return {'symbolsToRemove': symbolsToRemove};
      }

      for (var spotItem in spotLimitList) {
        final symbol = spotItem.symbol;
        final allowedDisallowed = spotItem.allowedDisallowed;
        final countryIdsStr = spotItem.countryIds;

        if (symbol == null ||
            allowedDisallowed == null ||
            countryIdsStr == null) {
          continue;
        }

        final countryIds = _parseCountryIds(countryIdsStr);

        if (allowedDisallowed == 'ALLOWED') {
          // 白名单是如果用户不在白名单的countryIds中，移除
          final isUserInWhitelist = countryIds.contains(userCityCode);
          if (!isUserInWhitelist) {
            symbolsToRemove.add(symbol);
          }
        } else if (allowedDisallowed == 'DISALLOWED') {
          // 黑名单：如果用户在黑名单的countryIds中，移除
          final isUserInBlacklist = countryIds.contains(userCityCode);
          if (isUserInBlacklist) {
            symbolsToRemove.add(symbol);
          }
        }
      }

      return {'symbolsToRemove': symbolsToRemove};
    } catch (e) {
      return {'symbolsToRemove': <String>{}};
    }
  }

  ///从总的symbol池子中筛选出去掉黑白名单的，然后整理
  List<MSXSpotMarketConfig> _filterSymbolsBySpotLimit(
    List<MSXSpotMarketConfig> symbols,
    Map<String, Set<String>> spotLimitData,
  ) {
    final symbolsToRemove = spotLimitData['symbolsToRemove'] ?? <String>{};

    return symbols.where((symbol) {
      final symbolName = symbol.symbol;
      if (symbolName == null) return true;

      // 如果在需要移除的列表中，就移除；否则保留
      return !symbolsToRemove.contains(symbolName);
    }).toList();
  }

  // countryIds 字符串转为[]
  List<int> _parseCountryIds(String countryIdsStr) {
    try {
      return countryIdsStr
          .split(',')
          .map((str) => str.trim())
          .where((str) => str.isNotEmpty)
          .map(int.parse)
          .toList();
    } catch (e) {
      return [];
    }
  }

  bool _detectCacheDataIsAvailable() {
    if (_cacheSymbolDatas.isEmpty) {
      if (_isLoading == false) {
        updateMarketConfig(); // 使用筛选后的
      }
      return false;
    } else {
      if (DateTime.now().difference(_lastUpdateTime).inSeconds > 30) {
        if (_isLoading == false) {
          updateMarketConfig(); // 使用筛选后的
        }
      }
      return true;
    }
  }

  /// 获取市场配置
  /// 展示组件只读已经加载的产品配置，build 中不触发网络刷新。
  MSXSpotMarketConfig? peekSpotMarketConfig({required String symbol}) {
    return _cacheSymbolDatas[symbol];
  }

  MSXSpotMarketConfig? getSpotMarketConfig({required String symbol}) {
    _detectCacheDataIsAvailable();
    return _cacheSymbolDatas[symbol];
  }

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

  ///接口获取暂时先不用了
  // Future<List<MSXSpotMarketConfig>> getSpotMarketConfigFromApi() async {
  //   final result = await MSXHomeRepository().symbol();
  //   _isLoading = false;
  //
  //   MSXSpotMarketConfigVersion? version =
  //       result != null ? MSXSpotMarketConfigVersion.fromJson(result) : null;
  //   final symbols = version?.symbols;
  //   _lastVersion = version?.version;
  //
  //   if (symbols != null) {
  //     MSXConfigPrefs.setMarketConfig(marketConfig: result);
  //     _disposalData(symbols);
  //   }
  //
  //   _lastUpdateTime = DateTime.now();
  //
  //   return version?.symbols ?? [];
  // }

  /// 获取全部市场配置
  List<MSXSpotMarketConfig> getAllMarketConfig() {
    _detectCacheDataIsAvailable();
    return peekAllMarketConfig();
  }

  /// 仅读取已加载的目录，由调用方决定何时请求配置。
  List<MSXSpotMarketConfig> peekAllMarketConfig() =>
      _cacheSymbolDatas.values.toList();

  //移除坚挺
  void dispose() {
    _listeners.clear();
  }
}
