import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXAPPGlobal {
  /// 是否更新中
  static var isUpdating = false;
}

class MSXFuturesTickersCacheManager {
  MSXFuturesTickersCacheManager({
    MSXFuturesTickerStore? tickerStore,
    Future<List<MSXFuturesPriceModel>> Function(MSXKlineMarketType)? markPriceLoader,
  }) : _tickerStore = tickerStore ?? MSXFuturesTickerStore.instance,
       _markPriceLoader = markPriceLoader ??
           ((market) => MSXFuturesRepository(type: market).allMarkPrice());

  final MSXFuturesTickerStore _tickerStore;
  final Future<List<MSXFuturesPriceModel>> Function(MSXKlineMarketType) _markPriceLoader;
  /// U本位标记价格 缓存
  static final Map<String, MSXFuturesPriceModel> _cachedFuturesUMarkPrices =
      <String, MSXFuturesPriceModel>{};

  /// C本位标记价格 缓存
  static final Map<String, MSXFuturesPriceModel> _cachedFuturesCMarkPrices =
      <String, MSXFuturesPriceModel>{};
  static final Map<String, MSXFuturesPriceModel> _cachedRwaFuturesMarkPrices =
      <String, MSXFuturesPriceModel>{};

  Future<List<MSXFuturesTickerModel>?> getTickersFromCache(
      {required String typeApi}) async {
    final market = MSXFuturesMarketDataRepository.marketForApi(typeApi);
    return _tickerStore.loadLegacy(market);
  }

  MSXFuturesTickerModel? getTickerFromCache(
      {required String symbol, required String typeApi}) {
    final market = MSXFuturesMarketDataRepository.marketForApi(typeApi);
    for (final row in _tickerStore.peek(market)) {
      if (MSXFuturesTickerStore.key(row.symbol) == MSXFuturesTickerStore.key(symbol)) {
        return MSXFuturesTickerStore.legacy(row);
      }
    }
    return null;
  }

  MSXFuturesPriceModel? getMarkPriceFromCache(
      {required String symbol, required String typeApi}) {
    switch (typeApi) {
      case 'future-u':
        return _cachedFuturesUMarkPrices[symbol];
      case 'rwa-futures':
        return _cachedRwaFuturesMarkPrices[symbol];
      case 'future-c':
        return _cachedFuturesCMarkPrices[symbol];
      default:
        return null;
    }
  }

  Future<void> refreshTickers() async {
    // 六个公共行情刷新互不依赖；逐项捕获，单个市场失败不能中断其他刷新。
    final tasks = <String, Future<dynamic> Function()>{
      'u-ticker': _refreshFuturesUTickers,
      'rwa-ticker': _refreshRwaFuturesTickers,
      'c-ticker': _refreshFuturesCTickers,
      'u-mark': _refreshFuturesUMarkPrice,
      'rwa-mark': _refreshRwaFuturesMarkPrice,
      'c-mark': _refreshFuturesCMarkPrice,
    };
    for (final task in tasks.entries) {
      try {
        await task.value();
      } catch (error) {
        logger.e('合约行情刷新失败 market=${task.key} type=${error.runtimeType}');
      }
    }
  }

  Future<void> _refreshFuturesUTickers() async {
    await _tickerStore.load(MSXKlineMarketType.uType, refresh: true);
  }

  Future<List<MSXFuturesPriceModel>?> _refreshFuturesUMarkPrice() async {
    final uMarketPrices =
        await _markPriceLoader(MSXKlineMarketType.uType);
    if (uMarketPrices.isNotEmpty) {
      for (var config in uMarketPrices) {
        final symbol = config.s;
        if (symbol.isNotEmpty) {
          _cachedFuturesUMarkPrices[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedFuturesUMarkPrices.values.toList();
  }

  Future<List<MSXFuturesPriceModel>?> _refreshFuturesCMarkPrice() async {
    final uMarketPrices =
        await _markPriceLoader(MSXKlineMarketType.cType);
    if (uMarketPrices.isNotEmpty) {
      for (var config in uMarketPrices) {
        final symbol = config.s;
        if (symbol.isNotEmpty) {
          _cachedFuturesCMarkPrices[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedFuturesCMarkPrices.values.toList();
  }

  /// HTTP 和 WS 共用同一份合约行情，模拟盘继续与实盘隔离。
  static void tickersUpdate(
      {required MSXKlineMarketType type,
      required List<MSXFuturesTicker> data}) {
    MSXFuturesTickerStore.instance.update(type, data);
  }

  /// 更新 标记价格 信息
  static markPricesUpdate(
      {required MSXKlineMarketType type,
      required MSXFuturesMarkIndexPrice data}) async {
    final symbol = data.symbol;
    if (type == MSXKlineMarketType.rwaFutures) {
      Future.microtask(() {
        if (symbol != null && symbol.isNotEmpty) {
          _cachedRwaFuturesMarkPrices[symbol] =
              MSXFuturesPriceModel.fromPrice(data);
        }
      });
    } else if (type.futuresMarketKey() == "future-u" && !type.isDemoFutures()) {
      Future.microtask(() {
        if (symbol != null && symbol.isNotEmpty) {
          _cachedFuturesUMarkPrices[symbol] = MSXFuturesPriceModel.fromPrice(data);
        }
      });
    } else if (type.futuresMarketKey() == "future-c" && !type.isDemoFutures()) {
      Future.microtask(() {
        if (symbol != null && symbol.isNotEmpty) {
          _cachedFuturesCMarkPrices[symbol] = MSXFuturesPriceModel.fromPrice(data);
        }
      });
    }
  }

  Future<void> _refreshFuturesCTickers() async {
    await _tickerStore.load(MSXKlineMarketType.cType, refresh: true);
  }

  Future<void> _refreshRwaFuturesTickers() async {
    await _tickerStore.load(MSXKlineMarketType.rwaFutures, refresh: true);
  }

  Future<List<MSXFuturesPriceModel>?> _refreshRwaFuturesMarkPrice() async {
    // 初始化 RWA 标记价缓存时使用独立市场接口，避免误读普通 U 本位价格。
    final prices = await _markPriceLoader(MSXKlineMarketType.rwaFutures);
    if (prices.isNotEmpty) {
      for (var price in prices) {
        if (price.s.isNotEmpty) {
          _cachedRwaFuturesMarkPrices[price.s] = price;
        }
      }
    } else {
      return null;
    }
    return _cachedRwaFuturesMarkPrices.values.toList();
  }
}

class MSXSpotTickerCacheManager {
  static final Map<String, MSXSpotTicker24h> _cachedSpotTickers =
      <String, MSXSpotTicker24h>{};

  Future<List<MSXSpotTicker24h>?>? get24HTickerFromCache() async {
    if (_cachedSpotTickers.isNotEmpty) {
      return _cachedSpotTickers.values.toList();
    } else {
      return refresh24HTickers();
    }
  }

  Future<List<MSXSpotTicker24h>?> refresh24HTickers() async {
    final tickers = await MSXSpotRepository().ticker24h();
    if (tickers != null && tickers.isNotEmpty) {
      for (var config in tickers) {
        final symbol = config.symbol;
        if (symbol != null) {
          _cachedSpotTickers[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedSpotTickers.values.toList();
  }

  /// 更新 24 小时Ticker 信息
  static tickersUpdate(List<MSXSpotTicker24h> data) async {
    return Future.microtask(() {
      for (var item in data) {
        if (item.symbol != null) {
          _cachedSpotTickers[item.symbol!] = item;
        }
      }
    });
  }
}
