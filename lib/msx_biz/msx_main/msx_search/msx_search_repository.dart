import 'msx_search_rwa_futures_logos.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'msx_unified_search.dart';
import 'msx_unified_search_item.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_pair.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'msx_rwa_search_items.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_limit_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXHomeSearchHistoryItem {
  MSXKlineMarketType? marketType;
  String? symbol;
  String? leftText;
  String? rightText;
  String? marginNum;
  String? chain;
  String? address;
  String? keyword;

  bool get isKeyword => keyword != null;

  @override
  bool operator ==(Object other) =>
      (other is MSXHomeSearchHistoryItem) &&
          (keyword == other.keyword) &&
          (marketType == other.marketType) &&
          (symbol == other.symbol) &&
          chain == other.chain &&
          address == other.address;

  @override
  int get hashCode => Object.hash(marketType, symbol, chain, address, keyword);

  MSXHomeSearchHistoryItem(this.marketType, this.symbol, this.leftText,
      this.rightText, this.marginNum,
      {this.chain, this.address});

  MSXHomeSearchHistoryItem.keyword(String value) : keyword = value.trim();

  MSXHomeSearchHistoryItem.fromJson(Map<String, dynamic> json) {
    marketType =
        MSXKlineMarketType.fromString(json["marketType"]) ?? MSXKlineMarketType.spot;
    keyword = json["keyword"];
    if (isKeyword) marketType = null;
    symbol = json["symbol"];
    leftText = json["leftText"];
    rightText = json["rightText"];
    marginNum = json["marginNum"];
    chain = json["chain"];
    address = json["address"];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (isKeyword) data['keyword'] = keyword;
    data['marketType'] = marketType?.value;
    data['symbol'] = symbol;
    data['leftText'] = leftText;
    data['rightText'] = rightText;
    data['marginNum'] = marginNum;
    data['chain'] = chain;
    data['address'] = address;
    return data;
  }
}

/// 首页历史只保留非空关键词，兼容旧版本混合保存的交易对记录，最多展示 50 条。
List<MSXHomeSearchHistoryItem> msxSearchKeywordHistory(
    List<MSXHomeSearchHistoryItem> history) => history
    .where((item) => item.isKeyword && item.keyword!.trim().isNotEmpty)
    .take(50)
    .toList();

/// 输入停稳后记录完整关键词，去首尾空格、忽略大小写去重，只保留关键词历史。
List<MSXHomeSearchHistoryItem> msxRememberSearchKeyword(
    List<MSXHomeSearchHistoryItem> history, String input) {
  final keyword = input.trim();
  final keywords = msxSearchKeywordHistory(history);
  if (keyword.isEmpty) return keywords;
  return [
    MSXHomeSearchHistoryItem.keyword(keyword),
    ...keywords.where((item) =>
        item.keyword?.toLowerCase() != keyword.toLowerCase()),
  ].take(50).toList();
}

class MSXHotCoinItem {
  int? type;
  String? marketName;

  MSXHotCoinItem({this.type, this.marketName});

  MSXHotCoinItem.fromJson(Map<String, dynamic> json) {
    type = json['type'];
    marketName = json['marketName'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['type'] = type;
    data['marketName'] = marketName;
    return data;
  }
}

class MSXSearchNewsCoins {
  List<MSXSpot?>? spots;

  MSXSearchNewsCoins({this.spots});

  MSXSearchNewsCoins.fromJson(Map<String, dynamic> json) {
    if (json['spots'] != null) {
      spots = <MSXSpot>[];
      json['spots'].forEach((v) {
        spots!.add(MSXSpot.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['spots'] = spots?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXSpot {
  String? marketName;

  MSXSpot({this.marketName});

  MSXSpot.fromJson(Map<String, dynamic> json) {
    marketName = json['marketName'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['marketName'] = marketName;
    return data;
  }
}

class MSXSearchRepository {
  // final _localDataStore = LocalDataStore();
  final _localSearchHistoryKey = "HOME_SEARCH_HISTORY_KEY";
  final _localSearchSpotHistoryKey = "HOME_SEARCH_SPOT_HISTORY_KEY";
  final _localSearchLeverHistoryKey = "HOME_SEARCH_LEVER_HISTORY_KEY";

  ///现货上报 1.现货 4.杠杆 8.全币种合约 10.币本位合约 11.U本位合约
  Future<dynamic> traceClick({String? symbol}) async {
    final result = await MSXRequest()
        .post(path: '/ex/app/public/search-market/trace-click', data: {
      'type': 1, //暂时写死现货1
      'marketName': symbol
    });
    return result;
  }

  /// 获取热门搜索币种列表。RWA 传 [assetType]=1，不传只返回币币市场。
  Future<List<MSXHotCoinItem>?> getHotCoinItems({int? assetType}) async {
    try {
      final result = await MSXRequest().get(
        path: '/ex/app/public/search-market/hot',
        queryParameters: assetType == null ? null : {'assetType': assetType},
      );

      if (result is List) {
        final originalList = result.map((e) => MSXHotCoinItem.fromJson(e)).toList();
        // RWA 热门不套用币币黑白名单；币币热门保持原来的 type=1 筛选。
        if (assetType != null) {
          return originalList;
        }
        return await _filterHotCoinsBySpotLimit(originalList);
      }
    } catch (error) {
      debugPrint('Search discovery failed: ${error.runtimeType}');
    }

    return null;
  }



  /// 应用黑白名单筛选到热门币种
  /// 应用黑白名单筛选到热门币种
  Future<List<MSXHotCoinItem>> _filterHotCoinsBySpotLimit(List<MSXHotCoinItem> hotCoins) async {
    try {
      // 获取黑白名单筛选数据
      final spotLimitData = await _getFilteredSpotLimitData();
      final symbolsToRemove = spotLimitData['symbolsToRemove'] ?? <String>{};

      // 应用筛选规则
      return hotCoins.where((coin) {
        final marketName = coin.marketName;
        if (marketName == null) return true;

        // 如果 type != 1，直接保留
        if (coin.type != 1) {
          return true;
        }

        // 如果 type == 1(现货的)，才应用黑白名单筛选
        // 如果在需要移除的列表中，就移除；否则保留
        return !symbolsToRemove.contains(marketName);
      }).toList();

    } catch (e) {
      return hotCoins; // 如果筛选失败，返回原始数据
    }
  }

  /// 黑白名单筛选（复用SpotMarketConfigRepository的逻辑）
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
      if (userCityCodeStr == null || userCityCodeStr.isEmpty || spotLimitList == null) {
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

        if (symbol == null || allowedDisallowed == null || countryIdsStr == null) {
          continue;
        }

        final countryIds = _parseCountryIds(countryIdsStr);

        if (allowedDisallowed == 'ALLOWED') {
          // 白名单：如果用户不在白名单的countryIds中，移除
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

  /// countryIds 字符串转为[]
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

  /// 获取热门新币币种列表
  Future<MSXSearchNewsCoins?> getNewCoinItems() async {
    try {
      final result = await MSXRequest().get(
          path: '/ex/app/public/newest-market', queryParameters: {"type": 1});
      return result != null ? MSXSearchNewsCoins.fromJson(result) : null;
    } catch (error) {
      debugPrint('Search discovery failed: ${error.runtimeType}');
    }

    return null;
  }

  bool saveSearchHistory(List<MSXHomeSearchHistoryItem> history) {

    return MSXMMKVUtil.setStringList(
        _localSearchHistoryKey, history.map((e) => json.encode(e)).toList());
  }

  Future<List<MSXHomeSearchHistoryItem>?> getSearchHistory() async {

    final strings = MSXMMKVUtil.getStringList(_localSearchHistoryKey);
    return strings
        ?.map((e) => MSXHomeSearchHistoryItem.fromJson(json.decode(e)))
        .toList();
  }

  bool clearSearchHistory() {

    return MSXMMKVUtil.remove(_localSearchHistoryKey);
  }

  ///---
  bool saveSearchBizHistory(List<MSXHomeSearchHistoryItem> history,
      MSXBizType bizType) {



    return MSXMMKVUtil.setStringList(
        bizType == MSXBizType.spot
            ? _localSearchSpotHistoryKey
            : _localSearchLeverHistoryKey,
        history.map((e) => json.encode(e)).toList());
  }

  Future<List<MSXHomeSearchHistoryItem>?> getSearchBizHistory(
      MSXBizType bizType) async {

    final strings = MSXMMKVUtil.getStringList(bizType == MSXBizType.spot
        ? _localSearchSpotHistoryKey
        : _localSearchLeverHistoryKey);

    return strings
        ?.map((e) => MSXHomeSearchHistoryItem.fromJson(json.decode(e)))
        .toList();
  }

  bool clearSearchBizHistory(MSXBizType bizType) {

    return MSXMMKVUtil.remove(bizType == MSXBizType.spot
        ? _localSearchSpotHistoryKey
        : _localSearchLeverHistoryKey);
  }
}

class MSXSearchPageViewModal {
  final MSXSearchRepository _searchRepository;
  final MSXSpotApiRepository _spotApiRepository;
  late final MSXQuotaRepo _spotFavoriteRepository = MSXQuotaRepo();
  List<MSXSearchItemUiData>? _rwaHotItems;
  Map<String, String> _livePrices = {};
  Map<String, double> _liveChanges = {};

  Map<String, String> get livePrices => _livePrices;
  Map<String, double> get liveChanges => _liveChanges;
  late final MSXFuturesQuotaRepo __futuresFavoriteRepository = MSXFuturesQuotaRepo();

  MSXSearchPageViewModal(this._searchRepository, this._spotApiRepository, {
    MSXUnifiedSearchRepository? unifiedSearchRepository,
    MSXRwaSpotStarRepository? rwaStars,
    MSXRwaFuturesStarRepository? rwaFuturesStars,
    Future<dynamic> Function()? loadRwaCurrencies,
    MSXSearchRwaFuturesLogos? rwaFuturesLogos,
  }) : _rwaFuturesLogos = rwaFuturesLogos ?? MSXSearchRwaFuturesLogos(),
       _unifiedSearchRepository = unifiedSearchRepository ?? MSXUnifiedSearchRepository(),
       _rwaStars = rwaStars ?? MSXRwaSpotStarRepository(),
       _rwaFuturesStars = rwaFuturesStars ?? MSXRwaFuturesStarRepository(),
       _loadRwaCurrencies = loadRwaCurrencies ?? (() =>
           MSXHomeRepository().currencies(assetType: msxRwaSpotAssetType));

  final MSXUnifiedSearchRepository _unifiedSearchRepository;
  final MSXRwaSpotStarRepository _rwaStars;
  final MSXRwaFuturesStarRepository _rwaFuturesStars;
  final Future<dynamic> Function() _loadRwaCurrencies;
  final MSXSearchRwaFuturesLogos _rwaFuturesLogos;
  int _rwaFavoriteVersion = 0;

  Future setFavorites({required MSXKlineMarketType marketType,
    required bool isFavorites,
    required String symbol}) async {
    // RWA 合约与 K 线详情共用专用收藏：登录走相同接口，未登录读写同一份 RWA 本地列表。
    if (marketType == MSXKlineMarketType.rwaFutures) {
      if (isFavorites) {
        await _rwaFuturesStars.add(symbol);
      } else {
        await _rwaFuturesStars.remove(symbol);
      }
      return;
    }
    if (marketType == MSXKlineMarketType.stock) {
      final stars = _rwaStars;
      if (isFavorites) {
        await stars.add(symbol);
      } else {
        await stars.remove(symbol);
      }
      _rwaFavoriteVersion++;
      // 收藏成功同步页面缓存，避免切换分类后用旧收藏状态覆盖刚才的操作。
      final catalog = _searchCatalog;
      if (catalog != null) {
        final cached = await catalog;
        if (isFavorites) {
          cached.favorites.add(symbol);
        } else {
          cached.favorites.remove(symbol);
        }
      }
      return;
    }
    if (marketType == MSXKlineMarketType.margin ||
        marketType == MSXKlineMarketType.spot) {
      return _spotFavoriteRepository.changeOptional(symbol,
          type: isFavorites ? 0 : 1);
    } else {
      final marketTypeKline = MSXKlineMarketType.fromString(marketType.value);
      return __futuresFavoriteRepository.setOptional(symbol,
          type: isFavorites ? 0 : 1, marketType: marketTypeKline!);
    }
  }

  /// 首页热门均为 RWA 现货，每次进入重新读对应的收藏，不能使用普通现货收藏或旧目录快照。
  Future<List<MSXSearchItemUiData>> fetchUnifiedHotSearchCoins() async {
    final rows = await _unifiedSearchRepository.hot();
    if (rows.isEmpty) return [];
    // 若读取期间发生收藏操作，重新读取收藏，避免旧快照覆盖刚完成的星标操作。
    int version;
    List<MSXSearchItemUiData> items;
    do {
      version = _rwaFavoriteVersion;
      final favorites = (await _rwaStars.symbols()).toSet();
      items = await msxUnifiedHotItems(rows,
        resolve: (category, rows) => unifiedItems(category, rows, favorites: favorites,
          useRwaCurrencyCache: true));
    } while (version != _rwaFavoriteVersion);
    return msxApplySearchTickerPrices(items, _livePrices, _liveChanges);
  }

// 获取热门币种
  Future<List<MSXSearchItemUiData>> fetchHotSearchCoins({
    required List<MSXSpotTicker24h>? tickers,
    required List<MSXSpotMarketConfig>? spotMarketConfigs,
  }) async {
    final hots = await _searchRepository.getHotCoinItems();
    final marketNames = hots?.map((e) => e.marketName ?? '').toList() ?? [];
    final spotItems = await _tickersAndConfigs(
      marketNames,
      tickers,
      spotMarketConfigs,
      true,
      true,
    );
    _rwaHotItems ??= await _loadRwaHotItems();
    return [
      ...spotItems,
      ...msxApplySearchTickerPrices(_rwaHotItems!, _livePrices, _liveChanges),
    ];
  }

  /// 记住推送里的价格，下一次热门列表沿用，避免每次推送都重拉 RWA 热门接口。
  void rememberTickerPrices(List<MSXTickerModel> tickers) {
    final prices = Map<String, String>.from(_livePrices);
    final changes = Map<String, double>.from(_liveChanges);
    for (final ticker in tickers) {
      final key = (ticker.symbol ?? '').replaceAll('-', '_').toLowerCase();
      final close = ticker.close;
      if (key.isEmpty || close == null || close.isEmpty) {
        continue;
      }
      prices[key] = close;
      final change = double.tryParse(ticker.changeRate ?? '');
      if (change != null) {
        changes[key] = change;
      }
    }
    _livePrices = prices;
    _liveChanges = changes;
  }

  Future<List<MSXSearchItemUiData>> fetchRwaByKeywords(String keyword) async {
    final catalog = await _rwaCatalog();
    return msxBuildRwaSearchItems(
      configs: catalog.configs,
      tickers: catalog.tickers,
      visible: _searchVisible,
      keyword: keyword,
      logos: catalog.logos,
      names: catalog.names,
      favorites: catalog.favorites,
      livePrices: _livePrices,
      liveChanges: _liveChanges,
    );
  }

  Future<List<MSXSearchItemUiData>> _loadRwaHotItems() async {
    try {
      final hots = await _searchRepository.getHotCoinItems(
        assetType: msxRwaSpotAssetType,
      );
      final catalog = await _rwaCatalog();
      return msxBuildRwaSearchItems(
        configs: catalog.configs,
        tickers: catalog.tickers,
        visible: (config) => MSXQuotaRepo().meetWithConfig(config),
        orderedSymbols: [
          for (final item in hots ?? const <MSXHotCoinItem>[])
            if ((item.marketName ?? '').isNotEmpty) item.marketName!,
        ],
        logos: catalog.logos,
        names: catalog.names,
        favorites: catalog.favorites,
        hot: true,
      );
    } catch (error) {
      debugPrint('RWA hot search failed: ${error.runtimeType}');
      return [];
    }
  }

  Future<Map<String, MSXCurrencyConfig>>? _rwaCurrenciesCache;

  /// 热门与 RWA 搜索共用 assetType=1 币种缓存；失败清空 Future，后续可重试。
  Future<Map<String, MSXCurrencyConfig>> _rwaCurrencies() =>
      _rwaCurrenciesCache ??= _loadRwaCurrencies()
          .then(msxRwaCurrencyMap)
          .catchError((Object error) {
        _rwaCurrenciesCache = null;
        throw error;
      });

  /// 热门和关键词结果共用页面内币种目录，切分类不重复加载名称与图标。
  Future<_RwaSearchCatalog> _rwaCatalog() => _searchCatalog ??=
      _loadRwaCatalog().catchError((Object error) {
        _searchCatalog = null;
        throw error;
      });

  Future<_RwaSearchCatalog> _loadRwaCatalog() async {
    final market = MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct.rwa);
    await market.ensureMarketConfigReady();
    final tickerRows = await MSXSpotRepository().ticker24hMaps(
      assetType: msxRwaSpotAssetType,
    );
    final currencies = await _rwaCurrencies();
    final favorites = await _rwaStars.symbols();
    return _RwaSearchCatalog(
      configs: market.getAllMarketConfig(),
      tickers: [
        for (final row in tickerRows)
          if (MSXRwaSpotTicker.fromJson(row) != null) MSXRwaSpotTicker.fromJson(row)!,
      ],
      logos: {
        for (final entry in currencies.entries)
          if ((entry.value.logo ?? '').isNotEmpty) entry.key: entry.value.logo!,
      },
      names: {
        // RWA 现货副标题只取 assetType=1 币种缓存的全称，不使用 displayName。
        for (final entry in currencies.entries)
          if ((entry.value.fullName ?? '').trim().isNotEmpty)
            entry.key: entry.value.fullName!.trim(),
      },
      favorites: {for (final symbol in favorites) symbol},
    );
  }

  Future<_RwaSearchCatalog>? _searchCatalog;

  /// 结果顺序以接口为准，缓存只补展示信息，不再套用本地关键词过滤。
  Future<List<MSXSearchItemUiData>> unifiedItems(
      String category, List<Map<String, dynamic>> rows,
      {required Set<String> favorites, bool useRwaCurrencyCache = false}) async {
    final hotCurrencies = useRwaCurrencyCache && rows.isNotEmpty
        ? await _rwaCurrencies() : null;
    // 热门直接使用接口行情与 RWA 币种配置，无需为收藏额外依赖全量行情目录。
    final isRwa = category == 'spot_rwa';
    final rwa = isRwa && !useRwaCurrencyCache && rows.isNotEmpty
        ? await _rwaCatalog() : null;
    final result = <MSXSearchItemUiData>[];
    for (final row in rows) {
      final symbol = row['symbol']?.toString().trim() ?? '';
      if (symbol.isEmpty) continue;
      final base = (row['baseCurrency']?.toString() ?? '').toLowerCase();
      // 热门只从指定资产类型补币种信息，缺失时不混用普通币种缓存。
      final currency = useRwaCurrencyCache
          ? (hotCurrencies?[base])
          : MSXCurrencyConfigRepository().getCurrencyConfig(currency: base);
      // future 只要求 symbol 非空；类型字段缺失时补缓存，不再丢弃整条搜索结果。
      final futures = MSXFuturesMarketConfigRepository();
      final preferU = row['underlyingType']?.toString().trim().toUpperCase() != 'COIN_BASED';
      final future = category != 'future' ? null :
          futures.getFuturesMarketConfig(symbol: symbol, isUFutures: preferU) ??
          futures.getFuturesMarketConfig(symbol: symbol, isUFutures: !preferU);
      final futureType = category == 'future' ? msxSearchFutureType(row,
          cachedUnderlyingType: future?.underlyingType,
          cachedContractType: future?.contractType) : null;
      final spot = (rwa?.configs ?? (useRwaCurrencyCache
          ? const <MSXSpotMarketConfig>[]
          : MSXSpotMarketConfigRepository().getAllMarketConfig()))
          .firstOrNullWhere((config) => config.symbol == symbol);
      final type = futureType ?? (isRwa ? MSXKlineMarketType.stock : MSXKlineMarketType.spot);
      result.add(msxUnifiedSearchItem(
        row: row, type: type,
        marketName: future?.marketNameShow() ?? symbol,
        subtitle: category == 'future'
            ? (future?.isDelivery == true ? future?.deliveryName : null)
            : rwa != null ? rwa.names[base] : currency?.fullName,
        // RWA 合约复用行情列表的 spotCoin 映射与全部币种图标来源。
        logo: type == MSXKlineMarketType.rwaFutures
            ? await _rwaFuturesLogos.resolve(
                baseCoin: base.isNotEmpty ? base : future?.baseCoin ?? '',
                symbolSpotCoin: row['spotCoin']?.toString() ?? future?.spotCoin ?? '',
              )
            : rwa != null ? rwa.logos[base] : currency?.logo,
        // 热门保留接口价格的小数位和尾零；搜索结果仍按行情配置选择精度。
        precision: useRwaCurrencyCache
            ? null
            : msxSearchPricePrecision(
                type: type,
                // RWA 合约只使用自身合约精度，不借用同名现货配置。
                configuredPrecision: type == MSXKlineMarketType.rwaFutures
                    ? future?.pricePrecision
                    : future?.pricePrecision ?? spot?.pricePrecision,
              ),
        favorite: (rwa?.favorites ?? favorites).contains(
            isRwa ? msxRwaSpotSymbolKey(symbol) : symbol),
      ));
    }
    if (!useRwaCurrencyCache && result.isNotEmpty) {
      await refreshRwaFavorites(result);
    }
    return result;
  }

  bool _searchVisible(MSXSpotMarketConfig config) {
    return config.state != MSXSpotMarketState.delisted &&
        config.displayLevel != MSXSpotMarketDisplayLevel.none &&
        config.displayLevel != MSXSpotMarketDisplayLevel.direct;
  }

  /// 返回搜索页时按市场读取最新收藏，直接更新当前行，避免行情替换或旧目录快照覆盖状态。
  Future<void> refreshRwaFavorites(List<MSXSearchItemUiData> items, {
    List<MSXSearchItemUiData> Function()? currentItems,
  }) async {
    final spot = items.any((item) => item.marketType == MSXKlineMarketType.stock)
        ? (await _rwaStars.symbols()).toSet() : <String>{};
    final futures = items.any((item) => item.marketType == MSXKlineMarketType.rwaFutures)
        ? (await _rwaFuturesStars.symbols()).toSet() : <String>{};
    // 等待收藏接口期间行情推送可能替换行对象，提交时重新获取当前列表。
    for (final item in currentItems?.call() ?? items) {
      if (item.marketType == MSXKlineMarketType.stock) {
        item.isFavorites = spot.contains(msxRwaSpotSymbolKey(item.symbol));
      } else if (item.marketType == MSXKlineMarketType.rwaFutures) {
        item.isFavorites = futures.contains(msxRwaFuturesSymbolKey(item.symbol));
      }
    }
  }

  Future<List<MSXSearchItemUiData>?> resolveSpotFavoriteData(
      List<MSXSearchItemUiData>? list, List<MSXSpotSymbolStar>? favorite) async {
    if (list == null) {
      return null;
    } else {
      if (favorite != null) {
        for (var e in list) {
          // RWA 收藏由独立 Repository 加载和更新，普通现货刷新不得覆盖其星标。
          if (e.marketType == MSXKlineMarketType.stock ||
              e.marketType == MSXKlineMarketType.rwaFutures) {
            continue;
          }
          e.isFavorites =
              favorite.firstOrNullWhere((fe) => fe.symbol == e.symbol) != null;
        }
      }
      return Future.value(list);
    }
  }

// 获取新币币种
  Future<List<MSXSearchItemUiData>> fetchNewCoins(
      {required List<MSXSpotTicker24h>? tickers,
        required List<MSXSpotMarketConfig>? spotMarketConfigs}) async {
    final topNews = await _searchRepository.getNewCoinItems();
    final marketNames =
        topNews?.spots?.map((e) => e?.marketName ?? '').toList() ?? [];
    return await _tickersAndConfigs(
        marketNames, tickers, spotMarketConfigs, true, false);
  }

// 获取现货币种通过关键词搜索
  Future<List<MSXSearchItemUiData>> fetchSpotByKeywords(String keyWord,
      {required List<MSXSpotTicker24h> tickers,
        required List<MSXSpotMarketConfig> spotMarketConfigs}) async {
    if (keyWord.isBlank) {
      return [];
    }
    spotMarketConfigs = spotMarketConfigs
        .filter((element) =>
    element.isDisplay() &&
        !element.isDelisted() &&
        (element.symbol
            ?.toUpperCase()
            .contains(keyWord.replaceAll('/', '_').toUpperCase()) ==
            true))
        .sortedByDescending((element) => element.displayWeight ?? 0)
        .sortedBy((element) =>
    element.symbol?.toUpperCase().indexOf(keyWord.toUpperCase()) ?? 0)
        .toList();
    final List<MSXSearchItemUiData> data = [];
    for (int i = 0; i < spotMarketConfigs.length; i++) {
      final item = spotMarketConfigs[i];
      final ticker =
      tickers.firstOrNullWhere((element) => element.symbol == item.symbol);
      data.add(MSXSearchItemUiData(
        MSXKlineMarketType.spot,
        item.symbol ?? "",
        item.symbol ?? "",
        ticker?.close?.toDecimalString(
            minDigits: item.pricePrecision ?? 8,
            scale: item.pricePrecision ?? 8) ??
            "--",
        ticker?.changeRate?.toDouble(),
        MSXLeverMarketConfigRepository()
            .getLeverMarketConfig(symbol: item.symbol ?? "")
            ?.maxLeverage
            ?.toString() ??
            '',
        false,
        false,
        false,
        i,
        MSXCurrencyConfigRepository().getCurrencyConfig(
            currency: item.baseCurrency ?? '')?.fullName,
        logoUrl(item.baseCurrency),
        null,
        null,
      ));
    }
    return data;
  }

  // 获取杠杆币种通过关键词搜索
  Future<List<MSXSearchItemUiData>> fetchMarginByKeywords(String keyWord,
      {required List<MSXSpotTicker24h> tickers,
        required List<MSXLeverMarketConfig> marginMarketConfigs,
        required List<MSXSpotMarketConfig> spotMarketConfigs}) async {
    if (keyWord.isBlank) {
      return [];
    }
    marginMarketConfigs = marginMarketConfigs
        .filter((element) =>
    (element.symbol
        ?.replaceAll("_", "")
        .toUpperCase()
        .contains(keyWord.toUpperCase()) ==
        true))
        .sortedBy((element) =>
    element.symbol?.toUpperCase().indexOf(keyWord.toUpperCase()) ?? 0)
        .toList();
    final List<MSXSearchItemUiData> data = [];
    for (int i = 0; i < marginMarketConfigs.length; i++) {
      final item = marginMarketConfigs[i];
      final spotConfigItem = spotMarketConfigs.firstOrNullWhere((element) =>
      !element.isDelisted() &&
          element.isDisplay() &&
          element.symbol == item.symbol);
      if (spotConfigItem != null) {
        final ticker = tickers
            .firstOrNullWhere((element) => element.symbol == item.symbol);
        data.add(MSXSearchItemUiData(
          MSXKlineMarketType.margin,
          item.symbol ?? "",
          item.symbol ?? "",
          ticker?.close?.toDecimalString(
              minDigits: 0, scale: spotConfigItem.pricePrecision ?? 8) ??
              "--",
          ticker?.changeRate?.toDouble(),
          "${item.maxLeverage ?? 0}",
          false,
          false,
          false,
          i,
          null,
          logoUrl(item.buyCurrency),
          null,
          null,
        ));
      }
    }
    return data;
  }

  Future<List<MSXSearchItemUiData>> _tickersAndConfigs(
      List<String> marketNames,
      List<MSXSpotTicker24h>? tickers,
      List<MSXSpotMarketConfig>? spotMarketConfigs,
      bool showIndex,
      bool showHot,) async {
    final marketDetailInfos = await _spotApiRepository.getSpotMarketTickers(
        marketNames,
        tickers: tickers,
        spotMarketConfigs: spotMarketConfigs);
    final List<MSXSearchItemUiData> data = [];
    for (final item in marketDetailInfos) {
      // 热门里现货、杠杆、合约类型都要能解析出标的和报价，否则不展示。
      if (showHot &&
          !msxSearchPairIsDisplayable(
            base: item.marketConfig?.baseCurrency,
            quote: item.marketConfig?.quoteCurrency,
          )) {
        continue;
      }
      data.add(MSXSearchItemUiData(
          MSXKlineMarketType.spot,
          item.marketName,
          item.marketName,
          item.ticker?.close?.toDecimalString(
              minDigits: item.marketConfig?.pricePrecision ?? 8,
              scale: item.marketConfig?.pricePrecision ?? 8) ??
              "--",
          item.ticker?.changeRate?.toDouble(),
          "0",
          false,
          showIndex,
          showHot,
          data.length,
          MSXCurrencyConfigRepository().getCurrencyConfig(
              currency: item.marketConfig?.baseCurrency ?? '')?.fullName,
          logoUrl(item.marketConfig?.baseCurrency),
          null,
          null));
    }
    return data;
  }

// 获取现货币种通过关键词搜索
  Future<List<MSXSearchItemUiData>> fetchFuturesByKeywords(String keyWord, {
    required List<MSXFuturesTickerModel> uTickers,
    required List<MSXFuturesSymbolModel> uMarketConfigs,
  }) async {
    if (keyWord.isBlank) {
      return [];
    }
    final List<MSXSearchItemUiData> data = [];
    uMarketConfigs = uMarketConfigs
        .filter((element) =>
    (element.symbol
        .replaceAll("_", "")
        .toUpperCase()
        .contains(keyWord.toUpperCase()) ==
        true &&
        element.isDisplay == true &&
        (element.isPerpetual || element.isDelivery)))
        .sortedBy((element) =>
        element.symbol.toUpperCase().indexOf(keyWord.toUpperCase()))
        .toList();
    for (int i = 0; i < uMarketConfigs.length; i++) {
      final item = uMarketConfigs[i];
      final ticker =
      uTickers.firstOrNullWhere((element) => element.symbol == item.symbol);
      data.add(MSXSearchItemUiData(
        item.isDelivery ? MSXKlineMarketType.deUType : MSXKlineMarketType.uType,
        item.symbol,
        item.marketNameShow() ?? "",
        ticker?.close?.toDecimalString(
            minDigits: item.pricePrecision, scale: item.pricePrecision) ??
            "--",
        ticker?.rateChange?.toDouble(),
        "0",
        false,
        false,
        false,
        i,
        item.isDelivery ? item.deliveryName : null,
        logoUrl(item.baseCoin),
        null,
        null,
      ));
    }

    return data;
  }

  String logoUrl(String? coin) {
    if (coin.isNotNullOrEmpty) {
      MSXCurrencyConfig? config = MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: coin!);
      return config?.logo ?? "";
    } else {
      return "";
    }
  }
}

class _RwaSearchCatalog {
  const _RwaSearchCatalog({
    required this.configs,
    required this.tickers,
    required this.logos,
    required this.names,
    required this.favorites,
  });

  final List<MSXSpotMarketConfig> configs;
  final List<MSXRwaSpotTicker> tickers;
  final Map<String, String> logos;
  final Map<String, String> names;
  final Set<String> favorites;
}
