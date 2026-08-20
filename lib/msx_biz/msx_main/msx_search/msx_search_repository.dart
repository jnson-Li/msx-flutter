import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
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

  @override
  bool operator ==(Object other) =>
      (other is MSXHomeSearchHistoryItem) &&
          (marketType == other.marketType) &&
          (symbol == other.symbol) &&
          chain == other.chain &&
          address == other.address;

  MSXHomeSearchHistoryItem(this.marketType, this.symbol, this.leftText,
      this.rightText, this.marginNum,
      {this.chain, this.address});

  MSXHomeSearchHistoryItem.fromJson(Map<String, dynamic> json) {
    marketType =
        MSXKlineMarketType.fromString(json["marketType"]) ?? MSXKlineMarketType.spot;
    symbol = json["symbol"];
    leftText = json["leftText"];
    rightText = json["rightText"];
    marginNum = json["marginNum"];
    chain = json["chain"];
    address = json["address"];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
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

  /// 获取热门搜索币种列表
  Future<List<MSXHotCoinItem>?> getHotCoinItems() async {
    try {
      final result =
      await MSXRequest().get(path: '/ex/app/public/search-market/hot');

      if (result is List) {
        // return result.map((e) => MSXHotCoinItem.fromJson(e)).toList();
        final originalList = result.map((e) => MSXHotCoinItem.fromJson(e)).toList();

        // 对所有币种进行筛选：type=1的才应用黑白名单规则，type!=1的直接保留 type 是1 的是现货
        final filteredList = await _filterHotCoinsBySpotLimit(originalList);

        return filteredList;
      }
    } catch (e) {}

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
    } catch (e) {}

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
  late final MSXFuturesQuotaRepo __futuresFavoriteRepository = MSXFuturesQuotaRepo();

  MSXSearchPageViewModal(this._searchRepository, this._spotApiRepository);

  Future setFavorites({required MSXKlineMarketType marketType,
    required bool isFavorites,
    required String symbol}) async {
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

// 获取热门币种
  Future<List<MSXSearchItemUiData>> fetchHotSearchCoins({
    required List<MSXSpotTicker24h>? tickers,
    required List<MSXSpotMarketConfig>? spotMarketConfigs,
  }) async {
    final hots = await _searchRepository.getHotCoinItems();
    final marketNames = hots?.map((e) => e.marketName ?? '').toList() ?? [];
    return await _tickersAndConfigs(
      marketNames,
      tickers,
      spotMarketConfigs,
      true,
      true,
    );
  }

  Future<List<MSXSearchItemUiData>?> resolveSpotFavoriteData(
      List<MSXSearchItemUiData>? list, List<MSXSpotSymbolStar>? favorite) async {
    if (list == null) {
      return null;
    } else {
      if (favorite != null) {
        for (var e in list) {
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
        null,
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
    for (int i = 0; i < marketDetailInfos.length; i++) {
      final item = marketDetailInfos[i];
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
          i,
          null,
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
