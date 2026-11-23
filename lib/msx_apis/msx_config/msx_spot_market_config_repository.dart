import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_limit_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'dart:async';
import 'msx_market_config_load_gate.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
import 'package:msx/msx_apis/msx_config/msx_config_prefs.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';

class MSXSpotMarketConfigRepository {
  MSXSpotMarketConfigRepository._internal(
    this.product, {
    Future<MSXSpotMarketConfigVersion> Function(String? version)? rwaLoader,
    DateTime Function()? clock,
    MSXRwaDirectoryStore? store,
    String Function()? scope,
  })  : _rwaLoader = rwaLoader ?? _fetchRwaDirectory,
        _clock = clock ?? DateTime.now,
        _directoryStore = product == MSXSpotProduct.rwa ? store : null,
        _scopeOverride = scope;

  /// [store] 为空时不落盘，保持纯内存行为（单测和未注入场景）。
  MSXSpotMarketConfigRepository.rwa({
    required Future<MSXSpotMarketConfigVersion> Function(String? version)
        loader,
    DateTime Function()? clock,
    MSXRwaDirectoryStore? store,
    String Function()? scope,
  }) : this._internal(MSXSpotProduct.rwa,
            rwaLoader: loader, clock: clock, store: store, scope: scope);

  final Future<MSXSpotMarketConfigVersion> Function(String? version) _rwaLoader;
  final DateTime Function() _clock;
  DateTime? _rwaDirectoryUpdatedAt;

  /// 目录的隔离范围（线路 host + 语言）。目录名称和版本号都随它变化，
  /// 请求返回时范围已变，说明响应属于旧范围，不能写入内存和落盘。
  /// 未显式传入时沿用落盘存储的范围；没有存储（纯内存）时范围恒定，不做失效判断。
  final String Function()? _scopeOverride;
  String _scope() =>
      _scopeOverride?.call() ?? _directoryStore?.currentScope ?? '';

  /// 当前范围。上层行情快照用它判断自己装配时的范围是否仍然有效，
  /// 与目录自身的失效判断使用同一份范围。
  String get currentScope => _scope();

  /// 当前内存目录所属的范围；范围变化后目录、版本、新鲜度都视为失效。
  String? _cacheScope;

  /// RWA 目录本地快照，仅 RWA 仓库使用。
  final MSXRwaDirectoryStore? _directoryStore;
  bool _directoryRestored = false;

  final MSXSpotProduct product;

  static final MSXSpotMarketConfigRepository _singleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.spot);

  static final MSXSpotMarketConfigRepository _rwaSingleton =
      MSXSpotMarketConfigRepository._internal(MSXSpotProduct.rwa,
          store: MSXRwaDirectoryStore());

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
      _restoreRwaDirectory();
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
    if (MSXEnvironmentSwitchGate.blocked) return;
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
    return MSXSpotMarketConfigVersion.fromJson(
        Map<String, dynamic>.from(result));
  }

  /// 首页行情与交易页复用目录。有效缓存优先返回，过期和强制刷新共享在途请求。
  Future<List<MSXSpotMarketConfig>> loadRwaDirectory(
      {bool refresh = false}) async {
    if (product != MSXSpotProduct.rwa) throw StateError('需要 RWA 现货配置仓库');
    // 先确认内存目录仍属于当前范围；范围变了（切线路或语言）则清空，
    // 否则旧语言的版本号会让服务端误判为"版本一致"，继续沿用旧语言目录。
    _invalidateOnScopeChange();
    // 冷启动先恢复本地目录和版本，请求才能带版本校验，而不是每次拉全量。
    _restoreRwaDirectory();
    final updatedAt = _rwaDirectoryUpdatedAt;
    if (!refresh &&
        updatedAt != null &&
        _clock().difference(updatedAt).inSeconds < 30) {
      return peekAllMarketConfig();
    }

    // 请求返回时范围已变则丢弃这份响应，并为新范围重试；循环保证重试期间
    // 再次切换范围也能被处理。门只合并同一时刻的在途请求，丢弃后在门外重试，
    // 不会拿到刚被丢弃的那次在途结果，也不会等待自己。
    var forceFull = refresh;
    // 环境切换已关闭本进程的连接。主动刷新和在途请求后的重试都只使用缓存。
    for (var attempt = 0;
        attempt < _maxScopeRetries && !MSXEnvironmentSwitchGate.blocked;
        attempt++) {
      var discarded = false;
      var baselineLost = false;
      var ran = false;
      // 进入门之前在途请求是否是带版本的校验。强刷要的是不带版本的全量目录，
      // 只能共享"同样不带版本"的在途请求；在途的若是带版本校验，它返回"版本一致"
      // 并不能代替全量，必须等它结束后自己再发一次。
      final inflightWasVersioned = _inflightVersioned;
      await _loadGate.run(() async {
        ran = true;
        try {
          discarded = !await _loadRwaDirectoryOnce(refresh: forceFull);
        } on _BaselineLostException {
          baselineLost = true;
        }
      });
      if (forceFull && !ran && inflightWasVersioned) continue;
      if (baselineLost) {
        // 仅版本响应到达时基线已被清掉：不带版本再拉一次完整目录。
        forceFull = true;
        continue;
      }
      if (!discarded) break;
      // 范围已变：新范围没有版本，refresh 语义对新范围同样成立（拉全量）。
      _invalidateOnScopeChange();
      _restoreRwaDirectory();
    }
    return peekAllMarketConfig();
  }

  /// 范围变化后最多为新范围重试的次数，避免范围反复变化时无限循环。
  /// 强刷等待带版本的在途校验后重新进入，也计入同一个上限。
  static const _maxScopeRetries = 4;

  /// 当前在途的目录请求是否带版本（后台校验）。只在请求执行期间为 true。
  bool _inflightVersioned = false;

  /// 发起一次目录请求。返回 false 表示响应属于旧范围，已被丢弃。
  ///
  /// 抛出 [_BaselineLostException] 表示"版本一致"的响应到达时本地目录已被清空，
  /// 此时没有可沿用的目录，调用方需要不带版本重新拉取完整目录。
  Future<bool> _loadRwaDirectoryOnce({required bool refresh}) async {
    _isLoading = true;
    try {
      // 同版本响应可省略目录。失败保留旧目录和有效期，下一次仍可重试。
      final requestedVersion = refresh ? null : _lastVersion;
      _inflightVersioned = requestedVersion != null;
      // 请求发出时的范围。返回后若范围已变，这份响应属于旧范围，直接丢弃。
      final requestScope = _scope();
      final response = await _rwaLoader(requestedVersion);
      if (requestScope != _scope()) {
        _invalidateOnScopeChange();
        return false;
      }
      final symbols = response.symbols;
      final unchanged = requestedVersion != null &&
          requestedVersion == response.version &&
          (symbols == null || symbols.isEmpty);
      // "版本一致"只有在本地目录基线仍存在时才成立：请求期间基线可能被清掉，
      // 此时若直接标为新鲜，就会把空目录当成有效结果。
      if (unchanged && _cacheSymbolDatas.isEmpty) {
        throw const _BaselineLostException();
      }
      if (!unchanged && symbols == null) {
        throw StateError('RWA 现货币对目录缺失');
      }
      // 区分三种响应：同版本省略目录（合法，沿用本地）、带条目的完整目录（替换）、
      // 其余（新版本却没有任何可用条目）视为异常。异常响应不能清掉有效缓存：
      // 先校验再动内存、版本、新鲜度和磁盘，失败时一律保持原状并向调用方报错。
      final Map<String, MSXSpotMarketConfig>? replacement;
      if (unchanged) {
        replacement = null;
      } else {
        replacement = {
          for (final item in symbols!)
            if (item.symbol != null) item.symbol!: item,
        };
        if (replacement.isEmpty) {
          throw StateError('RWA 现货币对目录没有可用条目');
        }
      }
      if (replacement != null) {
        _cacheSymbolDatas
          ..clear()
          ..addAll(replacement);
        // 只有拿到完整目录才落盘；同版本的空响应不覆盖本地快照。
        _directoryStore?.save(response);
      }
      _cacheScope = requestScope;
      _lastVersion = response.version;
      _rwaDirectoryUpdatedAt = _clock();
      _lastUpdateTime = DateTime.now();
      if (!unchanged) _notifyListeners();
      return true;
    } finally {
      _inflightVersioned = false;
      _isLoading = false;
    }
  }

  /// 仅测试：模拟请求期间基线被清掉。
  @visibleForTesting
  void debugClearDirectoryForTest() {
    _cacheSymbolDatas.clear();
    _lastVersion = null;
  }

  /// 范围（线路或语言）变化后，丢弃属于旧范围的内存目录、版本和新鲜度，
  /// 并允许重新从落盘快照恢复（快照自身也按范围隔离，旧范围的不会命中）。
  void _invalidateOnScopeChange() {
    final current = _scope();
    final cached = _cacheScope;
    if (cached == null) {
      _cacheScope = current;
      return;
    }
    if (cached == current) return;
    _cacheScope = current;
    _cacheSymbolDatas.clear();
    _lastVersion = null;
    _rwaDirectoryUpdatedAt = null;
    _directoryRestored = false;
  }

  /// 把落盘目录读进内存，只在内存为空时执行一次。
  ///
  /// 读到后 [_lastVersion] 同步设置，后续请求会带上它。恢复出的目录不设置
  /// [_rwaDirectoryUpdatedAt]，所以仍会立刻后台校验，不会把旧快照当作新鲜数据。
  void _restoreRwaDirectory() {
    final store = _directoryStore;
    if (store == null) return;
    // 所有同步读取入口（peek*）都会经过这里：先按当前范围失效，
    // 否则切换语言后、下一次 load 之前，调用方会读到旧语言的内存目录。
    _invalidateOnScopeChange();
    if (_directoryRestored) return;
    _directoryRestored = true;
    if (_cacheSymbolDatas.isNotEmpty) return;
    final snapshot = store.load();
    final symbols = snapshot?.symbols;
    if (snapshot == null || symbols == null) return;
    for (final item in symbols) {
      final symbol = item.symbol;
      if (symbol != null) _cacheSymbolDatas[symbol] = item;
    }
    _lastVersion = snapshot.version;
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
    // 停用后读取只检查已有缓存，避免为惰性刷新调度任务。
    if (MSXEnvironmentSwitchGate.blocked) return _cacheSymbolDatas.isNotEmpty;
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
    // 仅从本地快照恢复一次，不发网络请求，build 中调用是安全的。
    _restoreRwaDirectory();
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
  /// RWA 会先从本地快照恢复一次，不发网络请求。
  List<MSXSpotMarketConfig> peekAllMarketConfig() {
    _restoreRwaDirectory();
    return _cacheSymbolDatas.values.toList();
  }

  //移除坚挺
  void dispose() {
    _listeners.clear();
  }
}

/// 仅版本响应到达时本地基线已经丢失，需要不带版本重新拉取完整目录。
class _BaselineLostException implements Exception {
  const _BaselineLostException();
}
