import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:worker_manager/worker_manager.dart';

import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

enum MSXTopType {
  /// 涨幅
  up,

  /// 跌幅
  down,

  /// 热门
  hot,

  /// 新上线
  newest,
}

abstract class MSXTopMarketNewListener {
  void didReceiveTopMarketData({
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
  });

  void didReceiveHomeSpotFavorites(
    List<MSXSpotQuotaListModel> spotList,
    bool isSpotEmpty,
  );

  void didReceiveHomeFutureFavorites(
    List<MSXFuturesQuotaListBean> futureList,
    bool isFuturesEmpty,
  );
}

class MSXTopMarketNewRepository implements MSXTickersListener {
  // 首页榜单排查：时序/耗时跟踪
  int? _traceStartMs;
  Timer? _marketConfigRefreshDebounce;
  VoidCallback? _spotMarketConfigListener;

  void _trace(String msg) {
    final start = _traceStartMs;
    final cost = start == null ? '-' : '${DateTime.now().millisecondsSinceEpoch - start}ms';
    logger.i('[HomeRankingTrace] t+$cost $msg');
  }

  /// 排行榜配置
  MSXHomeTopConfig? _config;

  /// 现货行情数据
  final Map<String, MSXTickerModel> _spotTickers = <String, MSXTickerModel>{};

  /// 币种配置
  final Map<String, MSXCurrencyConfig> _currencyConfigs = <String, MSXCurrencyConfig>{};

  /// 现货市场配置
  final Map<String, MSXSpotMarketConfig> _spotMarketConfigs = <String, MSXSpotMarketConfig>{};

  /// 杠杆市场配置
  final Map<String, MSXLeverMarketConfig> _marginMarketConfigs = <String, MSXLeverMarketConfig>{};

  /// etf市场配置
  final Map<String, MSXETFMarketConfig> _etfMarketConfigs = <String, MSXETFMarketConfig>{};

  /// 合约行情数据
  final Map<String, MSXTickerModel> _futuresTickers = <String, MSXTickerModel>{};

  /// U本位市场配置
  final Map<String, MSXFuturesSymbolModel> _futuresUMarketConfigs = <String, MSXFuturesSymbolModel>{};

  /// 币本位市场配置
  final Map<String, MSXFuturesSymbolModel> _futuresCMarketConfigs = <String, MSXFuturesSymbolModel>{};

  late MSXSpotTickersRepos _spotTickersRepository;
  late MSXFuturesTickersRepo _futuresTickersRepository;
  late MSXQuotaRepo _quotaRepository;
  List<MSXSpotQuotaListModel> spotOptionListData = [];
  bool isSpotOptionalEmpty = true;

  late MSXFuturesQuotaRepo _futuresQuotaRepository;
  bool isFutureOptionalEmpty = true;
  List<MSXFuturesQuotaListBean> futureOptionListData = [];

  List<MSXHomeListWidgetModel>? _up;
  List<MSXHomeListWidgetModel>? _down;
  List<MSXHomeListWidgetModel>? _hot;
  List<MSXHomeListWidgetModel>? _newest;
  List<MSXHomeListWidgetModel>? _hotFutures;
  List<MSXHomeListWidgetModel>? _upFutures;
  List<MSXHomeListWidgetModel>? _downFutures;

  /// 数据量
  final int itemCount;
  
  /// 新币榜数据量
  final int newestItemCount;

  late int time;

  final MSXTopMarketNewListener? delegate;

  MSXTopMarketNewRepository({
    this.itemCount = 10, 
    this.newestItemCount = 6,
    this.delegate
  }) {
    _spotTickersRepository = MSXSpotTickersRepos(delegate: this);
    _quotaRepository = MSXQuotaRepo();
    _futuresQuotaRepository = MSXFuturesQuotaRepo();

    _futuresTickersRepository = MSXFuturesTickersRepo(type: MSXKlineMarketType.uType, delegate: this);
  }

  void startTopMarketFollow() {
    _traceStartMs = DateTime.now().millisecondsSinceEpoch;
    // marketConfig 返回/更新时，主动触发一次刷新（首次安装时“自选”依赖 marketConfig，可能出现一直 Shimmer）
    _spotMarketConfigListener ??= () {
      _marketConfigRefreshDebounce?.cancel();
      _marketConfigRefreshDebounce = Timer(const Duration(milliseconds: 120), () {
        // 只有在我们已进入 follow 状态（traceStartMs 有值）时才刷新，避免后台频繁触发
        if (_traceStartMs == null) return;
        // 重新拉一次自选（会在 marketConfig 就绪后补齐默认自选/精度等）
        getSpotOptionSymbolList();
        // 触发榜单重算（如果 _spotMarketConfigs 已更新，会更快出数据）
        _sortData();
      });
    };
    MSXSpotMarketConfigRepository().addListener(_spotMarketConfigListener!);

    _getTopConfig();
    _getMarketConfig();
    _getData();

    time = DateTime.now().millisecondsSinceEpoch;
    MSXSpotRepository().time().then((value) {
      time = value ?? DateTime.now().millisecondsSinceEpoch;
    });
  }

  void stopTopMarketFollow() {
    _marketConfigRefreshDebounce?.cancel();
    _marketConfigRefreshDebounce = null;
    if (_spotMarketConfigListener != null) {
      MSXSpotMarketConfigRepository().removeListener(_spotMarketConfigListener!);
      _spotMarketConfigListener = null;
    }
    _stopData();
  }

  /// 排行榜配置
  void _getTopConfig() {
    MSXHomeRepository().topConfig().then((value) {
      _config = value;
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 市场配置
  void _getMarketConfig() {
    // 币种配置
    MSXCurrencyConfigRepository().getCurrencyConfigFromApi().then((value) {
      for (var element in value) {
        final coin = element.currency;
        if (coin != null) {
          _currencyConfigs[coin] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    // 现货市场配置
    MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi().then((value) {
      final displayList = value.filter((element) => element.displayLevel == MSXSpotMarketDisplayLevel.full).toList();
      for (var element in displayList) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _spotMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    // 杠杆市场配置
    MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi().then((value) {
      final availables = value.mapNotNull((e) => e).toList();
      for (var element in availables) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _marginMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    /// etf市场配置
    MSXEtfMarketConfigRepository().getEtfMarketConfigFromApi().then((value) {
      for (var element in value) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _etfMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    // U本位市场配置
    MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: true).then((value) {
      final available = value.mapNotNull((e) => e).toList();
      for (var element in available) {
        final symbol = element.symbol.toLowerCase();
        _futuresUMarketConfigs[symbol] = element;
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    // 币本位市场配置
    // MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: false).then((value) {
    //   final available = value.mapNotNull((e) => e).toList();
    //   for (var element in available) {
    //     final symbol = element.symbol.toLowerCase();
    //     _futuresCMarketConfigs[symbol] = element;
    //   }
    //   _sortData();
    // }).onError((error, stackTrace) {
    //   logger.e(error.toString());
    // });
  }

  void _getData() {
    MSXSpotRepository().tickers24hFromCache().then((value) {
      if (value != null) {
        final list = value.map((e) => e.toTickerModel()).toList();
        for (var element in list) {
          final symbol = element.symbol?.toLowerCase();
          if (symbol != null) {
            _spotTickers[symbol] = element;
          }
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });

    MSXFuturesQuotaRepo().obtainFuturesTickersFromCache(typeApi: 'future-u').then((value) {
      if (value != null) {
        final list = value.map((e) => e.toTickerModel()).toList();
        for (var element in list) {
          final symbol = element.symbol?.toLowerCase();
          if (symbol != null) {
            _futuresTickers[symbol] = element;
          }
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
    // MSXFuturesQuotaRepo()
    //     .obtainFuturesTickersFromCache(typeApi: 'future-c')
    //     .then((value) {
    //   if (value != null) {
    //     final list = value.map((e) => e.toTickerModel()).toList();
    //     for (var element in list) {
    //       final symbol = element.symbol?.toLowerCase();
    //       if (symbol != null) {
    //         _futuresTickers[symbol] = element;
    //       }
    //     }
    //   }
    //   _sortData();
    // }).onError((error, stackTrace) {
    //   logger.e(error.toString());
    // });
    getSpotOptionSymbolList();
    getFutureOptionSymbolList();

    _spotTickersRepository.startTickerFollow();
    _futuresTickersRepository.startTickerFollow();
  }

  void _stopData() {
    _spotTickersRepository.stopTickerFollow();
    _futuresTickersRepository.stopTickerFollow();
  }

  void _sortData() async {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();

    final config = _config;
    final spotTickers = _spotTickers.values.toList();
    final futuresTickers = _futuresTickers.values.toList();
    if (config != null && _spotMarketConfigs.isNotEmpty) {
      final message = MSXTopMarketComputeMessage(
        config: config,
        spotTickers: spotTickers,
        currencyConfigs: _currencyConfigs,
        spotMarketConfigs: _spotMarketConfigs,
        marginMarketConfigs: _marginMarketConfigs,
        etfMarketConfigs: _etfMarketConfigs,
        futuresTickers: futuresTickers,
        futuresUMarketConfigs: _futuresUMarketConfigs,
        maxLength: itemCount,
        newestMaxLength: newestItemCount,
        mGroupingSeparator: groupingSeparator,
        mDecimalSeparator: decimalSeparator,
        currentTime: time ?? DateTime.now().millisecondsSinceEpoch,
      );
      final resp = await workerManager.execute(() => _computeTopMarket(message));
      // final resp = await compute(_computeTopMarket, message);
      _up = resp.up;
      _down = resp.down;
      _hot = resp.hot;
      _newest = resp.newest;
      _hotFutures = resp.hotFutures;
      _upFutures = resp.upFutures;
      _downFutures = resp.downFutures;
    }

    delegate?.didReceiveTopMarketData(
      up: _up,
      down: _down,
      hot: _hot,
      newest: _newest,
      hotFutures: _hotFutures,
      upFutures: _upFutures,
      downFutures: _downFutures,
    );
  }

  /// 批量添加自选
  void multiAddFavorite(List<String> symbolList, bool isFuture) {
    if (isFuture) {
      _futuresQuotaRepository.add2FuturesOptional(symbolList).then((value) async {
        await getFutureOptionSymbolList();
        MSXLoading.dismiss();
      });
    } else {
      _quotaRepository.add2SpotOptional(symbolList).then((value) async {
        await getSpotOptionSymbolList();
        MSXLoading.dismiss();
      });
    }
  }

  static Future<MSXTopMarketNewComputeResp> _computeTopMarket(MSXTopMarketComputeMessage message) async {
    final availableTickers = message.spotTickers.filter((element) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        final config = message.spotMarketConfigs[symbol];
        if (config != null && config.displayLevel == MSXSpotMarketDisplayLevel.full) {
          return true;
        }
      }
      return false;
    }).toList();
    final up = await _filterWith(
      MSXTopType.up,
      item: message.config.up,
      tickers: availableTickers,
      maxLength: message.maxLength,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      spotMarketConfigs: message.spotMarketConfigs,
      marginMarketConfigs: message.marginMarketConfigs,
      etfMarketConfigs: message.etfMarketConfigs,
      currencyConfigs: message.currencyConfigs,
      currentTime: message.currentTime,
    );
    final down = await _filterWith(
      MSXTopType.down,
      item: message.config.down,
      tickers: availableTickers,
      maxLength: message.maxLength,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      spotMarketConfigs: message.spotMarketConfigs,
      marginMarketConfigs: message.marginMarketConfigs,
      etfMarketConfigs: message.etfMarketConfigs,
      currencyConfigs: message.currencyConfigs,
      currentTime: message.currentTime,
    );
    final hot = await _filterWith(
      MSXTopType.hot,
      item: message.config.hot,
      tickers: availableTickers,
      maxLength: message.maxLength,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      spotMarketConfigs: message.spotMarketConfigs,
      marginMarketConfigs: message.marginMarketConfigs,
      etfMarketConfigs: message.etfMarketConfigs,
      currencyConfigs: message.currencyConfigs,
      currentTime: message.currentTime,
    );

    final newest = await _filterWith(
      MSXTopType.newest,
      item: message.config.newest,
      tickers: availableTickers,
      maxLength: message.newestMaxLength,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      currencyConfigs: message.currencyConfigs,
      spotMarketConfigs: message.spotMarketConfigs,
      marginMarketConfigs: message.marginMarketConfigs,
      etfMarketConfigs: message.etfMarketConfigs,
      currentTime: message.currentTime,
    );

    final hotFutures = _filterHotFutures(
      tickers: message.futuresTickers,
      maxLength: message.maxLength,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
      currencyConfigs: message.currencyConfigs,
    );

    final upFutures = await _filterContractWith(
      MSXTopType.up,
      tickers: message.futuresTickers,
      maxLength: message.maxLength,
      currencyConfigs: message.currencyConfigs,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
    );
    final downFutures = await _filterContractWith(
      MSXTopType.down,
      tickers: message.futuresTickers,
      maxLength: message.maxLength,
      currencyConfigs: message.currencyConfigs,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
    );

    return MSXTopMarketNewComputeResp(
      up: up,
      down: down,
      hot: hot,
      newest: newest,
      hotFutures: hotFutures,
      upFutures: upFutures,
      downFutures: downFutures,
    );
  }

  static Future<List<MSXHomeListWidgetModel>> _filterWith(
    MSXTopType type, {
    MSXHomeTopConfigItem? item,
    required List<MSXTickerModel> tickers,
    required int maxLength,
    required String mDecimalSeparator,
    required String mGroupingSeparator,
    Map<String, MSXCurrencyConfig> currencyConfigs = const <String, MSXCurrencyConfig>{},
    Map<String, MSXSpotMarketConfig> spotMarketConfigs = const <String, MSXSpotMarketConfig>{},
    Map<String, MSXLeverMarketConfig> marginMarketConfigs = const <String, MSXLeverMarketConfig>{},
    Map<String, MSXETFMarketConfig> etfMarketConfigs = const <String, MSXETFMarketConfig>{},
    required int currentTime,
  }) async {
    var topSymbols = <String>[];
    var filterData = <MSXTickerModel>[];
    if (item != null) {
      final top = item.topSymbols;
      topSymbols = top ?? <String>[];
      final quotes = item.excludeQuoteCurrencies;
      final bases = item.excludeBaseCurrencies;
      final symbols = item.excludeSymbols;
      final vol = item.excludeVolumeLt;
      filterData = tickers.filter((element) {
        final config = spotMarketConfigs[element.symbol?.toLowerCase()];
        switch (type) {
          case MSXTopType.up:
          case MSXTopType.down:
          case MSXTopType.hot:
            if (config?.state != MSXSpotMarketState.online) {
              return false;
            }
            break;
          case MSXTopType.newest:
            break;
        }
        // 置顶交易对
        if (top != null && top.contains(element.symbol)) {
          return true;
        }
        if (config != null) {
          // 过滤报价币种
          if (quotes != null && quotes.contains(config.quoteCurrency)) {
            return false;
          }
          // 过滤标的币种
          if (bases != null && bases.contains(config.baseCurrency)) {
            return false;
          }
        }
        // 过滤交易对
        if (symbols != null && symbols.contains(element.symbol)) {
          return false;
        }
        // 过滤成交额小于阈值
        if (vol != null) {
          final volume = element.volume;
          if (volume != null) {
            if (vol.toDouble() > volume.toDouble()) {
              return false;
            }
          } else {
            return false;
          }
        }
        return true;
      }).toList();
    } else {
      filterData.addAll(tickers);
    }
    switch (type) {
      case MSXTopType.up:
        filterData = filterData.sortedByDescending((element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.down:
        filterData = filterData.sortedBy((element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.hot:
        filterData = filterData.sortedByDescending((element) => element.volume?.toDouble() ?? 0);
        break;
      case MSXTopType.newest:
        // 集合竞价：state != online 且 isListing == 1
        final listingData = spotMarketConfigs.values.filter((element) {
          if (element.state != MSXSpotMarketState.online && element.isListing == 1) {
            return true;
          }
          return false;
        }).sortedByDescending((element) {
          return element.listingEndTime ?? 0;
        }).map((e) => MSXTickerModel(symbol: e.symbol));
        // 即将上线
        final upcomingData = spotMarketConfigs.values.filter((element) {
          final nextStateTime = element.nextStateTime;
          if (element.state != MSXSpotMarketState.online &&
              element.nextState == MSXSpotMarketState.online &&
              nextStateTime != null) {
            if (nextStateTime <= currentTime) {
              return false;
            }
            return true;
          }
          return false;
        }).sortedBy((element) {
          return element.nextStateTime ?? 0;
        }).map((e) => MSXTickerModel(symbol: e.symbol));

        final tickersMap = <String, MSXTickerModel>{};
        for (var ticker in filterData) {
          final symbol = ticker.symbol?.toLowerCase();
          if (symbol != null) {
            tickersMap[symbol] = ticker;
          }
        }
        // 可能上线的市场(即将上线的市场改变状态为上线的时候，可能不存在于行情推送中，需要单独列出来)
        final maybeOnlineData = spotMarketConfigs.values.filter((element) {
          final nextStateTime = element.nextStateTime;
          if (element.state != MSXSpotMarketState.online &&
              element.nextState == MSXSpotMarketState.online &&
              nextStateTime != null &&
              nextStateTime <= currentTime) {
            return true;
          }
          return false;
        }).sortedBy((element) {
          return element.nextStateTime ?? 0;
        }).map((e) {
          final ticker = tickersMap[e.symbol?.toLowerCase()];
          return ticker ?? MSXTickerModel(symbol: e.symbol);
        });

        // 最新上线
        final newestData = filterData.filter((element) {
          final config = spotMarketConfigs[element.symbol?.toLowerCase()];
          if (config?.state == MSXSpotMarketState.online) {
            return true;
          }
          return false;
        }).sortedByDescending((element) {
          final config = spotMarketConfigs[element.symbol?.toLowerCase()];
          return config?.stateTime ?? 0;
        });

        filterData = [...listingData, ...upcomingData, ...maybeOnlineData, ...newestData];
        break;
    }

    var keySymbols = <String, MSXTickerModel>{};
    for (var element in filterData) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        keySymbols[symbol] = element;
      }
    }

    var topTickers = <MSXTickerModel>[];
    for (var symbol in topSymbols) {
      final ticker = keySymbols[symbol];
      if (ticker != null) {
        topTickers.add(ticker);
      }
    }
    switch (type) {
      case MSXTopType.up:
      case MSXTopType.down:
        var etfTickers = topTickers.filter((e) => etfMarketConfigs[e.symbol] != null).toList();
        final etfData = filterData.filter((e) => etfMarketConfigs[e.symbol] != null).toList();
        etfTickers = _filterTopTickers(
            maxLength: maxLength, topSymbols: topSymbols, topTickers: etfTickers, allTickers: etfData);

        var spotTickers = topTickers.filter((e) => etfMarketConfigs[e.symbol] == null).toList();
        final spotData = filterData.filter((e) => etfMarketConfigs[e.symbol] == null).toList();
        spotTickers = _filterTopTickers(
            maxLength: maxLength, topSymbols: topSymbols, topTickers: spotTickers, allTickers: spotData);

        topTickers = etfTickers + spotTickers;
        break;
      case MSXTopType.hot:
      case MSXTopType.newest:
        topTickers = _filterTopTickers(
            maxLength: maxLength, topSymbols: topSymbols, topTickers: topTickers, allTickers: filterData);
        break;
    }
    final result = topTickers.mapNotNull((ticker) {
      final config = spotMarketConfigs[ticker.symbol];
      if (config != null) {
        final coinConfig = currencyConfigs[config.baseCurrency];
        final marginConfig = marginMarketConfigs[ticker.symbol];
        final etfConfig = etfMarketConfigs[ticker.symbol];
        final isUpcoming = config.state != MSXSpotMarketState.online &&
            config.nextState == MSXSpotMarketState.online &&
            config.nextStateTime != null &&
            config.nextStateTime! > currentTime &&
            config.isListing != 1;
        final isListing = config.state != MSXSpotMarketState.online && config.isListing == 1;
        
        
        return MSXHomeListWidgetModel(
            symbol: ticker.symbol,
            logo: coinConfig?.logo,
            baseCurrency: config.baseCurrency,
            quoteCurrency: config.quoteCurrency,
            price: ticker.close,
            rate: ticker.changeRate,
            leverage: marginConfig?.maxLeverage,
            openDate: (config.state != MSXSpotMarketState.online &&
                    config.nextState == MSXSpotMarketState.online &&
                    config.nextStateTime != null &&
                    config.nextStateTime! <= currentTime)
                ? config.nextStateTime
                : config.stateTime,
            isUpcoming: isUpcoming,
            upcomingDate: config.nextStateTime,
            etfLeverage: etfConfig?.maxLeverage,
            etfDirection: etfConfig?.direction,
            pricePrecision: config.pricePrecision,
            isListing: isListing,
            listingStartTime: config.listingStartTime,
            listingEndTime: config.listingEndTime);
      } else {
        return null;
      }
    }).toList();
    
    
    return result;
  }

  static Future<List<MSXHomeListWidgetModel>> _filterContractWith(
    MSXTopType type, {
    required List<MSXTickerModel> tickers,
    required int maxLength,
    required String mDecimalSeparator,
    required String mGroupingSeparator,
    Map<String, MSXCurrencyConfig> currencyConfigs = const <String, MSXCurrencyConfig>{},
    Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs = const <String, MSXFuturesSymbolModel>{},
  }) async {
    var availableData = <MSXTickerModel>[];

    for (var element in tickers) {
      final config = futuresUMarketConfigs[element.symbol?.toLowerCase()];
      if (config != null && config.contractType == 'PERPETUAL' && config.isDisplay == true) {
        availableData.add(element);
      }
    }

    switch (type) {
      case MSXTopType.up:
        availableData = availableData.sortedByDescending((element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.down:
        availableData = availableData.sortedBy((element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.hot:
        // TODO: Handle this case.
        break;
      case MSXTopType.newest:
        // TODO: Handle this case.
        break;
    }
    availableData = availableData.take(maxLength).toList();

    return availableData.mapNotNull((ticker) {
      final config = futuresUMarketConfigs[ticker.symbol];
      final coinConfig = currencyConfigs[config?.baseCoin];
      if (config != null) {
        return MSXHomeListWidgetModel(
          symbol: ticker.symbol,
          baseCurrency: config.baseCoin,
          quoteCurrency: config.quoteCoin,
          logo: coinConfig?.logo,
          price: ticker.close,
          rate: ticker.changeRate,
          openDate: config.onboardDate,
          pricePrecision: config.pricePrecision,
        );
      } else {
        return null;
      }
    }).toList();
  }

  Future<void> getSpotOptionSymbolList() async {
    final value = await _quotaRepository.obtainTabSymbolList(
        quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value), bizType: MSXBizType.spot, isPopup: false);
    isSpotOptionalEmpty = value.first ?? false;
    spotOptionListData = value.second.take(isSpotOptionalEmpty ? 6 : 8).toList();

    final value2 = await _quotaRepository.getTabSymbolTickers(
      tabList: spotOptionListData,
    );
    final value3 = await _quotaRepository.sortSpotQuotaList(value2, MSXQuotaSortTypeEnum.none, true);
    spotOptionListData = value3;

    delegate?.didReceiveHomeSpotFavorites(spotOptionListData, isSpotOptionalEmpty);
  }

  /// 获取交易对信息列表数据
  Future<void> getFutureOptionSymbolList() async {
    final value = await _futuresQuotaRepository.obtainTypeSymbolList(
      quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.all.value),
      uFutures: true,
      isOptional: true,
      currentIndex: 1,
    );

    isFutureOptionalEmpty = value.first ?? false;
    futureOptionListData = value.second.take(isFutureOptionalEmpty ? 6 : 8).toList();

    //后获取ticker，是否在收藏列表中
    final value2 = await _futuresQuotaRepository.obtainTabSymbolTickers(
      tabList: futureOptionListData,
      typeApi: MSXKlineMarketType.uType.futuresTypeApi(),
      isOptional: true,
    );
    futureOptionListData = value2;

    delegate?.didReceiveHomeFutureFavorites(futureOptionListData, isFutureOptionalEmpty);
  }

  /// 筛选排行市场
  static List<MSXTickerModel> _filterTopTickers({
    required int maxLength,
    required List<String> topSymbols,
    required List<MSXTickerModel> topTickers,
    required List<MSXTickerModel> allTickers,
  }) {
    var list = topTickers;
    if (list.length < maxLength) {
      final filterTops = allTickers.take(maxLength);
      for (var element in filterTops) {
        if (list.length < maxLength) {
          if (topSymbols.contains(element.symbol)) {
            continue;
          } else {
            list.add(element);
          }
        } else {
          break;
        }
      }
    } else {
      list = list.take(maxLength).toList();
    }
    return list;
  }

  static List<MSXHomeListWidgetModel> _filterHotFutures(
      {required List<MSXTickerModel> tickers,
      required int maxLength,
      required String mDecimalSeparator,
      required String mGroupingSeparator,
      Map<String, MSXCurrencyConfig> currencyConfigs = const <String, MSXCurrencyConfig>{},
      Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs = const <String, MSXFuturesSymbolModel>{}}) {
    var hotTickers = <MSXTickerModel>[];
    for (var element in tickers) {
      final config = futuresUMarketConfigs[element.symbol?.toLowerCase()];
      if (config != null &&
          config.contractType == 'PERPETUAL' &&
          config.isDisplay == true &&
          (config.labels.contains('HOT'))) {
        if (hotTickers.length < maxLength) {
          hotTickers.add(element);
        } else {
          break;
        }
      }
    }
    if (hotTickers.length < maxLength) {
      for (var element in tickers) {
        final config = futuresUMarketConfigs[element.symbol?.toLowerCase()];
        if (config != null &&
            config.contractType == 'PERPETUAL' &&
            config.isDisplay == true &&
            !(config.labels.contains('HOT'))) {
          if (hotTickers.length < maxLength) {
            hotTickers.add(element);
          } else {
            break;
          }
        }
      }
    }
    return hotTickers.mapNotNull((ticker) {
      final config = futuresUMarketConfigs[ticker.symbol];
      final coinConfig = currencyConfigs[config?.baseCoin];
      if (config != null) {
        return MSXHomeListWidgetModel(
          symbol: ticker.symbol,
          baseCurrency: config.baseCoin,
          quoteCurrency: config.quoteCoin,
          logo: coinConfig?.logo,
          price: ticker.close,
          rate: ticker.changeRate,
          openDate: config.onboardDate,
          pricePrecision: config.pricePrecision,
        );
      } else {
        return null;
      }
    }).toList();
  }

  // MARK: - MSXTickersListener

  @override
  void didReceiveFuturesTickersData(List<MSXTickerModel> data, MSXKlineMarketType type) {
    for (var element in data) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        _futuresTickers[symbol] = element;
      }
    }
    _sortData();

    if (futureOptionListData.isNotEmpty) {
      _futuresQuotaRepository.dealWsTickersDatas(data, futureOptionListData).then((value) {
        delegate?.didReceiveHomeFutureFavorites(value ?? [], isFutureOptionalEmpty);
      });
    }
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    for (var element in data) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        _spotTickers[symbol] = element;
      }
    }
    _sortData();

    if (spotOptionListData.isNotEmpty) {
      _quotaRepository.dealWsTickersDatas(data, spotOptionListData).then((value) {
        delegate?.didReceiveHomeSpotFavorites(value ?? [], isSpotOptionalEmpty);
      });
    }
  }
}

extension MSXFuturesTickerExt on MSXFuturesTickerModel {
  MSXTickerModel toTickerModel() {
    return MSXTickerModel(
        symbol: symbol, changeRate: rateChange, open: o, low: low, high: high, close: close, quantity: a, volume: vol);
  }
}

/// 榜单子线程计算消息模型
class MSXTopMarketComputeMessage {
  MSXHomeTopConfig config;
  List<MSXTickerModel> spotTickers;
  Map<String, MSXCurrencyConfig> currencyConfigs;
  Map<String, MSXSpotMarketConfig> spotMarketConfigs;
  Map<String, MSXLeverMarketConfig> marginMarketConfigs;
  Map<String, MSXETFMarketConfig> etfMarketConfigs;
  List<MSXTickerModel> futuresTickers;
  Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs;
  int maxLength;
  int newestMaxLength;
  String mDecimalSeparator, mGroupingSeparator;
  int currentTime;

  MSXTopMarketComputeMessage({
    required this.config,
    required this.spotTickers,
    required this.currencyConfigs,
    required this.spotMarketConfigs,
    required this.marginMarketConfigs,
    required this.etfMarketConfigs,
    required this.futuresTickers,
    required this.futuresUMarketConfigs,
    required this.maxLength,
    required this.newestMaxLength,
    required this.mGroupingSeparator,
    required this.mDecimalSeparator,
    required this.currentTime,
  });
}

class MSXTopMarketNewComputeResp {
  List<MSXHomeListWidgetModel>? up;
  List<MSXHomeListWidgetModel>? down;
  List<MSXHomeListWidgetModel>? hot;
  List<MSXHomeListWidgetModel>? newest;
  List<MSXHomeListWidgetModel>? hotFutures;
  List<MSXHomeListWidgetModel>? upFutures;
  List<MSXHomeListWidgetModel>? downFutures;

  MSXTopMarketNewComputeResp(
      {this.up, this.down, this.hot, this.newest, this.hotFutures, this.upFutures, this.downFutures});
}
