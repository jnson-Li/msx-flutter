import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_limit_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'dart:async';
import 'msx_market_config_load_gate.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';

class MSXSpotMarketConfigRepository {
  MSXSpotMarketConfigRepository._internal(this.product);

  final MSXSpotProduct product;

  static final MSXSpotMarketConfigRepository _singleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.spot);

  static final MSXSpotMarketConfigRepository _rwaSingleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.rwa);

  factory MSXSpotMarketConfigRepository() => _singleton;

  factory MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct product) =>
      product == MSXSpotProduct.rwa ? _rwaSingleton : _singleton;

  static bool shouldReplaceRwaSymbols({required int count,
      String? requestedVersion, String? returnedVersion}) =>
      count > 0 || requestedVersion == null ||
      requestedVersion != returnedVersion;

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
    if (_cacheSymbolDatas.isNotEmpty) {
      return;
    }
    // LoadGate 会复用在途请求，冷启动并发调用不会重复发起 symbol 接口；
    // 这次加载失败时不在此重试，由 _getShowMarketConfig 的强制拉取兜底。
    await updateMarketConfigWithFilter(useCache: true);
  }

  ///带黑白名单筛选的筛选方法
  Future<void> updateMarketConfigWithFilter({bool useCache = true}) {
    return _loadGate.run(() => _loadMarketConfigWithFilter(useCache: useCache));
  }

  Future<void> _loadMarketConfigWithFilter({required bool useCache}) async {
    _isLoading = true;

    try {
      if (product == MSXSpotProduct.rwa) {
        // RWA 交易对单独缓存；服务端按 assetType 分栏，不套用币币黑白名单。
        final requestedVersion = useCache ? _lastVersion : null;
        final value = await MSXHomeRepository().symbol(
            version: requestedVersion, assetType: msxRwaSpotAssetType);
        final version = value == null ? null : MSXSpotMarketConfigVersion.fromJson(value);
        final symbols = version?.symbols;
        _lastVersion = version?.version;
        if (symbols != null && shouldReplaceRwaSymbols(
            count: symbols.length, requestedVersion: requestedVersion,
            returnedVersion: version?.version)) {
          _cacheSymbolDatas
            ..clear()
            ..addEntries(symbols.where((item) => item.symbol != null)
                .map((item) => MapEntry(item.symbol!, item)));
          _notifyListeners();
        }
        _lastUpdateTime = DateTime.now();
        return;
      }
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
    return _cacheSymbolDatas.values.toList();
  }

  //移除坚挺
  void dispose() {
    _listeners.clear();
  }
}
