import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXAPPGlobal {
  /// 是否更新中
  static var isUpdating = false;
}

class MSXFuturesTickersCacheManager {
  /// U本位tickers 缓存
  static final Map<String, MSXFuturesTickerModel> _cachedFuturesUTickers =
      <String, MSXFuturesTickerModel>{};

  /// 币本位本位tickers 缓存
  static final Map<String, MSXFuturesTickerModel> _cachedFuturesCTickers =
      <String, MSXFuturesTickerModel>{};

  /// RWA合约与普通U本位使用独立接口和交易对空间，缓存也需要隔离。
  static final Map<String, MSXFuturesTickerModel> _cachedRwaFuturesTickers =
      <String, MSXFuturesTickerModel>{};

  /// U本位标记价格 缓存
  static final Map<String, MSXFuturesPriceModel> _cachedFuturesUMarkPrices =
      <String, MSXFuturesPriceModel>{};

  /// C本位标记价格 缓存
  static final Map<String, MSXFuturesPriceModel> _cachedFuturesCMarkPrices =
      <String, MSXFuturesPriceModel>{};
  static final Map<String, MSXFuturesPriceModel> _cachedRwaFuturesMarkPrices =
      <String, MSXFuturesPriceModel>{};

  Future<List<MSXFuturesTickerModel>?>? getTickersFromCache(
      {required String typeApi}) async {
    if (typeApi == "future-u") {
      return _refreshFuturesUTickers();
    } else if (typeApi == "rwa-futures") {
      return _refreshRwaFuturesTickers();
    } else if (typeApi == "future-c") {
      return _refreshFuturesCTickers();
    } else {
      return null;
    }
  }

  MSXFuturesTickerModel? getTickerFromCache(
      {required String symbol, required String typeApi}) {
    switch (typeApi) {
      case 'future-u':
        return _cachedFuturesUTickers[symbol];
      case 'rwa-futures':
        return _cachedRwaFuturesTickers[symbol];
      case 'future-c':
        return _cachedFuturesCTickers[symbol];
      default:
        return null;
    }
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

  refreshTickers() async {
    await _refreshFuturesUTickers();
    await _refreshRwaFuturesTickers();
    await _refreshFuturesCTickers();
    await _refreshFuturesUMarkPrice();
    await _refreshRwaFuturesMarkPrice();
    await _refreshFuturesCMarkPrice();
  }

  Future<List<MSXFuturesTickerModel>?> _refreshFuturesUTickers() async {
    final uTickers = await MSXFuturesQuotaRepo()
        .obtainFuturesTickers(typeApi: MSXKlineMarketType.uType.futuresTypeApi());
    if (uTickers != null && uTickers.isNotEmpty) {
      for (var config in uTickers) {
        final symbol = config.symbol;
        if (symbol != null) {
          _cachedFuturesUTickers[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedFuturesUTickers.values.toList();
  }

  Future<List<MSXFuturesPriceModel>?> _refreshFuturesUMarkPrice() async {
    final uMarketPrices =
        await MSXFuturesRepository(type: MSXKlineMarketType.uType).allMarkPrice();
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
        await MSXFuturesRepository(type: MSXKlineMarketType.cType).allMarkPrice();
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

  /// 更新 24 小时Ticker 信息
  static tickersUpdate(
      {required MSXKlineMarketType type,
      required List<MSXFuturesTicker> data}) async {
    if (type == MSXKlineMarketType.rwaFutures) {
      Future.microtask(() {
        for (var item in data) {
          if (item.symbol != null) {
            _cachedRwaFuturesTickers[item.symbol!] = MSXFuturesTickerModel(
                rateChange: item.changeRate,
                o: item.open,
                close: item.close,
                high: item.high,
                low: item.low,
                a: item.quantity,
                vol: item.volume);
          }
        }
      });
    } else if (type.futuresMarketKey() == "future-u" && !type.isDemoFutures()) {
      Future.microtask(() {
        for (var item in data) {
          if (item.symbol != null) {
            _cachedFuturesUTickers[item.symbol!] = MSXFuturesTickerModel(
                rateChange: item.changeRate,
                o: item.open,
                close: item.close,
                high: item.high,
                low: item.low,
                a: item.quantity,
                vol: item.volume);
          }
        }
      });
    } else if (type.futuresMarketKey() == "future-c" && !type.isDemoFutures()) {
      Future.microtask(() {
        for (var item in data) {
          if (item.symbol != null) {
            _cachedFuturesCTickers[item.symbol!] = MSXFuturesTickerModel(
                rateChange: item.changeRate,
                o: item.open,
                close: item.close,
                high: item.high,
                low: item.low,
                a: item.quantity,
                vol: item.volume);
          }
        }
      });
    }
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

  Future<List<MSXFuturesTickerModel>?> _refreshFuturesCTickers() async {
    final cTickers = await MSXFuturesQuotaRepo()
        .obtainFuturesTickers(typeApi: MSXKlineMarketType.cType.futuresTypeApi());
    if (cTickers != null && cTickers.isNotEmpty) {
      for (var config in cTickers) {
        final symbol = config.symbol;
        if (symbol != null) {
          _cachedFuturesCTickers[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedFuturesCTickers.values.toList();
  }

  Future<List<MSXFuturesTickerModel>?> _refreshRwaFuturesTickers() async {
    final tickers = await MSXFuturesQuotaRepo().obtainFuturesTickers(
        typeApi: MSXKlineMarketType.rwaFutures.futuresMarketKey());
    if (tickers != null && tickers.isNotEmpty) {
      for (var config in tickers) {
        final symbol = config.symbol;
        if (symbol != null) {
          _cachedRwaFuturesTickers[symbol] = config;
        }
      }
    } else {
      return null;
    }
    return _cachedRwaFuturesTickers.values.toList();
  }

  Future<List<MSXFuturesPriceModel>?> _refreshRwaFuturesMarkPrice() async {
    // 初始化 RWA 标记价缓存时使用独立市场接口，避免误读普通 U 本位价格。
    final prices = await MSXFuturesRepository(
            type: MSXKlineMarketType.rwaFutures)
        .allMarkPrice();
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
