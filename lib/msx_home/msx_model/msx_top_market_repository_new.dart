import 'package:msx/msx_common/msx_read_only_sort.dart';
import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_home/msx_model/msx_favorite_item_order.dart';
import 'package:msx/msx_home/msx_model/msx_latest_work_coalescer.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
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
    List<MSXHomeListWidgetModel>? newestFutures,
  });

  void didReceiveHomeSpotFavorites(
    List<MSXSpotQuotaListModel> spotList,
    bool isSpotEmpty,
  );

  void didReceiveHomeFutureFavorites(
    List<MSXFuturesQuotaListBean> futureList,
    bool isFuturesEmpty,
  );

  /// 币币榜单第一次就失败。已经算出过榜单时不调用，避免把现有列表换成断网空态。
  void didFailHomeSpotRanks();

  void didFailHomeFuturesRanks();

  void didFailHomeSpotFavorites();

  void didFailHomeFutureFavorites();
}

class MSXTopMarketNewRepository implements MSXTickersListener {
  // 首页榜单排查：时序/耗时跟踪
  int? _traceStartMs;
  Timer? _marketConfigRefreshDebounce;
  VoidCallback? _spotMarketConfigListener;

  void _trace(String msg) {
    final start = _traceStartMs;
    final cost = start == null
        ? '-'
        : '${DateTime.now().millisecondsSinceEpoch - start}ms';
    logger.i('[HomeRankingTrace] t+$cost $msg');
  }

  /// 排行榜配置
  MSXHomeTopConfig? _config;

  /// 现货行情数据
  final Map<String, MSXTickerModel> _spotTickers = <String, MSXTickerModel>{};

  /// 币种配置
  final Map<String, MSXCurrencyConfig> _currencyConfigs =
      <String, MSXCurrencyConfig>{};

  /// 现货市场配置
  final Map<String, MSXSpotMarketConfig> _spotMarketConfigs =
      <String, MSXSpotMarketConfig>{};

  /// 杠杆市场配置
  final Map<String, MSXLeverMarketConfig> _marginMarketConfigs =
      <String, MSXLeverMarketConfig>{};

  /// etf市场配置
  final Map<String, MSXETFMarketConfig> _etfMarketConfigs =
      <String, MSXETFMarketConfig>{};

  /// 合约行情数据
  final Map<String, MSXTickerModel> _futuresTickers =
      <String, MSXTickerModel>{};

  /// U本位市场配置
  final Map<String, MSXFuturesSymbolModel> _futuresUMarketConfigs =
      <String, MSXFuturesSymbolModel>{};

  /// 币本位市场配置
  final Map<String, MSXFuturesSymbolModel> _futuresCMarketConfigs =
      <String, MSXFuturesSymbolModel>{};

  late MSXSpotTickersRepos _spotTickersRepository;
  late MSXFuturesTickersRepo _futuresTickersRepository;
  late MSXQuotaRepo _quotaRepository;
  List<MSXSpotQuotaListModel> spotOptionListData = [];
  bool isSpotOptionalEmpty = true;

  /// 自选列表刷新代数。置顶会先改本地顺序，过期的整表回拉和行情推送不得把币打回原位。
  int _spotFavoriteEpoch = 0;

  late MSXFuturesQuotaRepo _futuresQuotaRepository;
  bool isFutureOptionalEmpty = true;
  List<MSXFuturesQuotaListBean> futureOptionListData = [];
  int _futureFavoriteEpoch = 0;

  List<MSXHomeListWidgetModel>? _up;
  List<MSXHomeListWidgetModel>? _down;
  List<MSXHomeListWidgetModel>? _hot;
  List<MSXHomeListWidgetModel>? _newest;
  List<MSXHomeListWidgetModel>? _hotFutures;
  List<MSXHomeListWidgetModel>? _upFutures;
  List<MSXHomeListWidgetModel>? _downFutures;
  List<MSXHomeListWidgetModel>? _newestFutures;

  bool _notifiedSpotRankFailure = false;
  bool _notifiedFuturesRankFailure = false;

  /// 离开首页时递增。已经发出的排序回来后不能再刷新界面。
  int _sortEpoch = 0;

  /// 当前是否正在订阅首页榜单。停止后的回包不能再排队排序。
  bool _following = false;

  /// 每次开始或停止订阅都换一代。上一代配置回包不能排序，也不能通知失败。
  int _followGeneration = 0;

  bool _acceptsFollowResult(int generation) {
    return _following && generation == _followGeneration;
  }

  /// 配置回包和行情推送会连着触发排序，进行中的只补跑最新一次。
  final MSXLatestWorkCoalescer _sortCoalescer = MSXLatestWorkCoalescer();
  bool _spotFavoritesDelivered = false;
  bool _futureFavoritesDelivered = false;

  /// 数据量
  final int itemCount;

  /// 新币榜数据量
  final int newestItemCount;

  late int time;

  final MSXTopMarketNewListener? delegate;

  /// 测试注入排行配置请求。为空时仍请求首页配置接口。
  final Future<MSXHomeTopConfig?> Function()? topConfigRequest;

  /// 测试只走排行配置回包，不拉行情、不建立订阅。
  final bool skipLiveFollowLoads;

  MSXTopMarketNewRepository({
    this.itemCount = 10,
    this.newestItemCount = 6,
    this.delegate,
    this.topConfigRequest,
    this.skipLiveFollowLoads = false,
    MSXQuotaRepo? quotaRepository,
    MSXFuturesQuotaRepo? futuresQuotaRepository,
  }) {
    _spotTickersRepository = MSXSpotTickersRepos(delegate: this);
    _quotaRepository = quotaRepository ?? MSXQuotaRepo();
    _futuresQuotaRepository = futuresQuotaRepository ?? MSXFuturesQuotaRepo();

    _futuresTickersRepository =
        MSXFuturesTickersRepo(type: MSXKlineMarketType.uType, delegate: this);
  }

  void startTopMarketFollow() {
    _following = true;
    _followGeneration++;
    if (skipLiveFollowLoads) {
      _getTopConfig();
      return;
    }
    _traceStartMs = DateTime.now().millisecondsSinceEpoch;
    // marketConfig 返回/更新时，主动触发一次刷新（首次安装时“自选”依赖 marketConfig，可能出现一直 Shimmer）
    _spotMarketConfigListener ??= () {
      _marketConfigRefreshDebounce?.cancel();
      _marketConfigRefreshDebounce =
          Timer(const Duration(milliseconds: 120), () {
        // 只有在我们已进入 follow 状态（traceStartMs 有值）时才刷新，避免后台频繁触发
        if (!_following || _traceStartMs == null) return;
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
    _following = false;
    _followGeneration++;
    _sortEpoch++;
    _sortCoalescer.cancel();
    _marketConfigRefreshDebounce?.cancel();
    _marketConfigRefreshDebounce = null;
    if (_spotMarketConfigListener != null) {
      MSXSpotMarketConfigRepository()
          .removeListener(_spotMarketConfigListener!);
      _spotMarketConfigListener = null;
    }
    if (!skipLiveFollowLoads) {
      _stopData();
    }
  }

  /// 排行榜配置
  void _getTopConfig() {
    final generation = _followGeneration;
    final load = topConfigRequest ?? () => MSXHomeRepository().topConfig();
    load().then((value) {
      if (!_acceptsFollowResult(generation)) return;
      _config = value;
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
      // 排行配置不到，现货和合约榜都排不出来。
      _notifySpotRankFailure();
      _notifyFuturesRankFailure();
    });
  }

  /// 市场配置
  void _getMarketConfig() {
    final generation = _followGeneration;
    // 币种配置
    MSXCurrencyConfigRepository().getCurrencyConfigFromApi().then((value) {
      if (!_acceptsFollowResult(generation)) return;
      for (var element in value) {
        final coin = element.currency;
        if (coin != null) {
          _currencyConfigs[coin] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
    });

    // 现货市场配置
    MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi().then((value) {
      if (!_acceptsFollowResult(generation)) return;
      final displayList = value
          .filter((element) =>
              element.displayLevel == MSXSpotMarketDisplayLevel.full)
          .toList();
      for (var element in displayList) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _spotMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
      // 现货市场配置是两边榜单的入口，失败时都不能继续排。
      _notifySpotRankFailure();
      _notifyFuturesRankFailure();
    });

    // 杠杆市场配置
    MSXLeverMarketConfigRepository()
        .getLeverMarketConfigFromApi()
        .then((value) {
      if (!_acceptsFollowResult(generation)) return;
      final availables = value.mapNotNull((e) => e).toList();
      for (var element in availables) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _marginMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
    });

    /// etf市场配置
    MSXEtfMarketConfigRepository().getEtfMarketConfigFromApi().then((value) {
      if (!_acceptsFollowResult(generation)) return;
      for (var element in value) {
        final symbol = element.symbol?.toLowerCase();
        if (symbol != null) {
          _etfMarketConfigs[symbol] = element;
        }
      }
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
    });

    // U本位市场配置
    MSXFuturesMarketDataRepository.instance
        .load(MSXKlineMarketType.uType)
        .then((value) {
      if (!_acceptsFollowResult(generation)) return;
      final available = value.mapNotNull((e) => e).toList();
      _futuresUMarketConfigs.clear();
      for (var element in available) {
        final symbol = element.symbol.toLowerCase();
        _futuresUMarketConfigs[symbol] = element;
      }
      _sortData();
    }).onError((error, stackTrace) {
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
      _notifyFuturesRankFailure();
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
    _loadSpotTickers();
    _loadFuturesTickers();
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

  void _loadSpotTickers() {
    final generation = _followGeneration;
    MSXSpotRepository().tickers24hFromCache().then((value) {
      if (!_acceptsFollowResult(generation)) return;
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
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
      _notifySpotRankFailure();
    });
  }

  void _loadFuturesTickers() {
    final generation = _followGeneration;
    MSXFuturesQuotaRepo()
        .obtainFuturesTickersFromCache(typeApi: 'future-u')
        .then((value) {
      if (!_acceptsFollowResult(generation)) return;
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
      if (!_acceptsFollowResult(generation)) return;
      logger.e(error.toString());
      _notifyFuturesRankFailure();
    });
  }

  /// 重拉还没成功的币币榜。不重复打开行情订阅。
  void retrySpotRanks() {
    _notifiedSpotRankFailure = false;
    _getTopConfig();
    _getMarketConfig();
    _loadSpotTickers();
  }

  /// 重拉还没成功的币币合约榜。
  void retryFuturesRanks() {
    _notifiedFuturesRankFailure = false;
    _getTopConfig();
    _getMarketConfig();
    _loadFuturesTickers();
  }

  void _notifySpotRankFailure() {
    if (_hot != null || _notifiedSpotRankFailure) {
      return;
    }
    _notifiedSpotRankFailure = true;
    delegate?.didFailHomeSpotRanks();
  }

  void _notifyFuturesRankFailure() {
    if (_hotFutures != null || _notifiedFuturesRankFailure) {
      return;
    }
    _notifiedFuturesRankFailure = true;
    delegate?.didFailHomeFuturesRanks();
  }

  void _stopData() {
    _spotTickersRepository.stopTickerFollow();
    _futuresTickersRepository.stopTickerFollow();
  }

  void _sortData() {
    // 停止订阅后的回包如果在这里取代数，会和离开时递增后的代数相同，排序仍会发布。
    if (!_following) return;
    final epoch = _sortEpoch;
    _sortCoalescer.schedule(() => _sortDataNow(epoch));
  }

  Future<void> _sortDataNow(int epoch) async {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();

    final config = _config;
    final spotTickers = _spotTickers.values.toList();
    final futuresTickers = _futuresTickers.values.toList();
    // 在计算前记下输入是否到齐。计算过程中新行情到达，也不能把这次的空结果当成暂无数据。
    final spotSourceReady = _spotTickers.isNotEmpty;
    final futuresSourceReady =
        _futuresUMarketConfigs.isNotEmpty && _futuresTickers.isNotEmpty;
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
      final resp =
          await workerManager.execute(() => _computeTopMarket(message));
      // 离开首页后这次结果作废，避免返回动画期间把榜单整页刷出来。
      if (epoch != _sortEpoch || !_following) return;
      // final resp = await compute(_computeTopMarket, message);
      // 行情或合约配置还没到时，空榜留在加载中。输入到齐后的空列表才是暂无数据。
      _up = msxHomeRankingSnapshot(
        current: _up,
        next: resp.up,
        sourceReady: spotSourceReady,
      );
      _down = msxHomeRankingSnapshot(
        current: _down,
        next: resp.down,
        sourceReady: spotSourceReady,
      );
      _hot = msxHomeRankingSnapshot(
        current: _hot,
        next: resp.hot,
        sourceReady: spotSourceReady,
      );
      _newest = msxHomeRankingSnapshot(
        current: _newest,
        next: resp.newest,
        sourceReady: spotSourceReady,
      );
      _hotFutures = msxHomeRankingSnapshot(
        current: _hotFutures,
        next: resp.hotFutures,
        sourceReady: futuresSourceReady,
      );
      _upFutures = msxHomeRankingSnapshot(
        current: _upFutures,
        next: resp.upFutures,
        sourceReady: futuresSourceReady,
      );
      _downFutures = msxHomeRankingSnapshot(
        current: _downFutures,
        next: resp.downFutures,
        sourceReady: futuresSourceReady,
      );
      _newestFutures = msxHomeRankingSnapshot(
        current: _newestFutures,
        next: resp.newestFutures,
        sourceReady: futuresSourceReady,
      );
    }

    if (epoch != _sortEpoch || !_following) return;
    delegate?.didReceiveTopMarketData(
      up: _up,
      down: _down,
      hot: _hot,
      newest: _newest,
      hotFutures: _hotFutures,
      upFutures: _upFutures,
      downFutures: _downFutures,
      newestFutures: _newestFutures,
    );
  }

  bool isSpotFavorite(String symbol) {
    return _quotaRepository.userOptionalList?.any((e) => e.symbol == symbol) ==
        true;
  }

  bool isFutureFavorite(String symbol) {
    return _futuresQuotaRepository.userOptionalList
            ?.any((e) => e.symbol == symbol) ==
        true;
  }

  Future<void> changeSpotFavorite(String symbol, {required bool add}) async {
    await _quotaRepository.changeOptional(symbol, type: add ? 0 : 1);
    await getSpotOptionSymbolList();
  }

  Future<void> changeFutureFavorite(
    String symbol, {
    required bool add,
    String? contractType,
    String? cnName,
    String? enName,
  }) async {
    await _futuresQuotaRepository.setOptional(
      symbol,
      type: add ? 0 : 1,
      marketType: MSXKlineMarketType.uType,
      contractType: contractType,
      cnName: cnName,
      enName: enName,
    );
    await getFutureOptionSymbolList();
  }

  Future<void> pinSpotFavorite(String symbol) async {
    // 先改首页可见列表并通知界面。行情自选置顶后立刻重排；这里若等置顶接口和整表回拉，上移会晚一截。
    final previousDisplay =
        List<MSXSpotQuotaListModel>.from(spotOptionListData);
    final moved = moveFavoriteItemToTop(
      spotOptionListData,
      (item) => item.symbol == symbol,
    );
    if (moved) {
      _spotFavoriteEpoch++;
      delegate?.didReceiveHomeSpotFavorites(
        spotOptionListData,
        isSpotOptionalEmpty,
      );
    }

    List<MSXSpotSymbolStar>? spotLastList;
    List<MSXSpotSymbolStar>? previousOptional;
    var optionalMutated = false;
    if (MSXUserInfoManager().isLogin()) {
      previousOptional = _quotaRepository.userOptionalList;
      final list = List<MSXSpotSymbolStar>.from(previousOptional ?? []);
      final bean = list.firstOrNullWhere((e) => e.symbol == symbol);
      if (bean != null) {
        list.remove(bean);
        list.insert(0, bean);
        _quotaRepository.userOptionalList = list;
        optionalMutated = true;
      }
      spotLastList = list;
    }
    try {
      await _quotaRepository.setSingleDataTop(
          symbol, spotLastList: spotLastList);
    } catch (error, stackTrace) {
      // 置顶请求失败时恢复点击前的顺序，避免界面停在未生效的位置。
      if (moved) {
        spotOptionListData = previousDisplay;
        _spotFavoriteEpoch++;
        delegate?.didReceiveHomeSpotFavorites(
          spotOptionListData,
          isSpotOptionalEmpty,
        );
      }
      if (optionalMutated) {
        _quotaRepository.userOptionalList = previousOptional;
      }
      logger.e('[HomeFavorite] pin spot failed, symbol=$symbol',
          error: error, stackTrace: stackTrace);
      rethrow;
    }
    await getSpotOptionSymbolList();
  }

  Future<void> pinFutureFavorite(String symbol) async {
    // 与现货相同：先把合约自选移到首位，再后台提交顺序并回拉，避免整表请求挡住上移。
    final previousDisplay =
        List<MSXFuturesQuotaListBean>.from(futureOptionListData);
    final moved = moveFavoriteItemToTop(
      futureOptionListData,
      (item) => item.symbol == symbol,
    );
    if (moved) {
      _futureFavoriteEpoch++;
      delegate?.didReceiveHomeFutureFavorites(
        futureOptionListData,
        isFutureOptionalEmpty,
      );
    }

    List<String>? futuresLastList;
    List<MSXSpotSymbolStar>? previousOptional;
    var optionalMutated = false;
    if (MSXUserInfoManager().isLogin()) {
      previousOptional = _futuresQuotaRepository.userOptionalList;
      final list = List<MSXSpotSymbolStar>.from(previousOptional ?? []);
      final bean = list.firstOrNullWhere((e) => e.symbol == symbol);
      if (bean != null) {
        list.remove(bean);
        list.insert(0, bean);
        _futuresQuotaRepository.userOptionalList = list;
        optionalMutated = true;
      }
      futuresLastList = list
          .map((e) => e.symbol ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
      futuresLastList.remove(symbol);
      futuresLastList.insert(0, symbol);
    }
    try {
      await _futuresQuotaRepository.setSingleDataTopping(
        symbol,
        futuresLastList: futuresLastList,
      );
    } catch (error, stackTrace) {
      if (moved) {
        futureOptionListData = previousDisplay;
        _futureFavoriteEpoch++;
        delegate?.didReceiveHomeFutureFavorites(
          futureOptionListData,
          isFutureOptionalEmpty,
        );
      }
      if (optionalMutated) {
        _futuresQuotaRepository.userOptionalList = previousOptional;
      }
      logger.e('[HomeFavorite] pin future failed, symbol=$symbol',
          error: error, stackTrace: stackTrace);
      rethrow;
    }
    await getFutureOptionSymbolList();
  }

  /// 批量添加自选
  void multiAddFavorite(List<String> symbolList, bool isFuture) {
    if (isFuture) {
      _futuresQuotaRepository
          .add2FuturesOptional(symbolList)
          .then((value) async {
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

  static Future<MSXTopMarketNewComputeResp> _computeTopMarket(
      MSXTopMarketComputeMessage message) async {
    final availableTickers = message.spotTickers.filter((element) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        final config = message.spotMarketConfigs[symbol];
        if (config != null &&
            config.displayLevel == MSXSpotMarketDisplayLevel.full) {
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

    final upFutures = await filterContractWith(
      MSXTopType.up,
      tickers: message.futuresTickers,
      maxLength: message.maxLength,
      currencyConfigs: message.currencyConfigs,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
    );
    final downFutures = await filterContractWith(
      MSXTopType.down,
      tickers: message.futuresTickers,
      maxLength: message.maxLength,
      currencyConfigs: message.currencyConfigs,
      mDecimalSeparator: message.mDecimalSeparator,
      mGroupingSeparator: message.mGroupingSeparator,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
    );
    final newestFutures = _filterNewestFutures(
      tickers: message.futuresTickers,
      maxLength: message.newestMaxLength,
      currencyConfigs: message.currencyConfigs,
      futuresUMarketConfigs: message.futuresUMarketConfigs,
      currentTime: message.currentTime,
    );

    return MSXTopMarketNewComputeResp(
      up: up,
      down: down,
      hot: hot,
      newest: newest,
      hotFutures: hotFutures,
      upFutures: upFutures,
      downFutures: downFutures,
      newestFutures: newestFutures,
    );
  }

  /// 币币合约新币：展示中的永续，上线时间规则与行情最新板块相同，最多取 [maxLength] 条。
  static List<MSXHomeListWidgetModel> _filterNewestFutures({
    required List<MSXTickerModel> tickers,
    required int maxLength,
    required int currentTime,
    Map<String, MSXCurrencyConfig> currencyConfigs =
        const <String, MSXCurrencyConfig>{},
    Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs =
        const <String, MSXFuturesSymbolModel>{},
  }) {
    final tickerMap = <String, MSXTickerModel>{};
    for (final ticker in tickers) {
      final symbol = ticker.symbol?.toLowerCase();
      if (symbol != null) {
        tickerMap[symbol] = ticker;
      }
    }
    final configs = futuresUMarketConfigs.values.where((config) {
      return config.contractType == 'PERPETUAL' &&
          config.isDisplay == true &&
          msxHomeFuturesOnboardInNewestWindow(
            onboardDate: config.onboardDate,
            now: currentTime,
          );
    }).toList()
      ..sort((a, b) => b.onboardDate.compareTo(a.onboardDate));
    return configs.take(maxLength).map((config) {
      final symbol = config.symbol.toLowerCase();
      final ticker = tickerMap[symbol];
      final coinConfig = currencyConfigs[config.baseCoin];
      return MSXHomeListWidgetModel(
        symbol: config.symbol,
        baseCurrency: config.baseCoin,
        quoteCurrency: config.quoteCoin,
        logo: coinConfig?.logo,
        price: ticker?.close,
        rate: ticker?.changeRate,
        volume: ticker?.volume,
        openDate: config.onboardDate,
        pricePrecision: config.pricePrecision,
      );
    }).toList();
  }

  static Future<List<MSXHomeListWidgetModel>> _filterWith(
    MSXTopType type, {
    MSXHomeTopConfigItem? item,
    required List<MSXTickerModel> tickers,
    required int maxLength,
    required String mDecimalSeparator,
    required String mGroupingSeparator,
    Map<String, MSXCurrencyConfig> currencyConfigs =
        const <String, MSXCurrencyConfig>{},
    Map<String, MSXSpotMarketConfig> spotMarketConfigs =
        const <String, MSXSpotMarketConfig>{},
    Map<String, MSXLeverMarketConfig> marginMarketConfigs =
        const <String, MSXLeverMarketConfig>{},
    Map<String, MSXETFMarketConfig> etfMarketConfigs =
        const <String, MSXETFMarketConfig>{},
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
        filterData = filterData.sortedByDescending(
            (element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.down:
        filterData = filterData
            .sortedBy((element) => element.changeRate?.toDouble() ?? 0);
        break;
      case MSXTopType.hot:
        filterData = filterData
            .sortedByDescending((element) => element.volume?.toDouble() ?? 0);
        break;
      case MSXTopType.newest:
        // 集合竞价：state != online 且 isListing == 1
        final listingData = spotMarketConfigs.values.filter((element) {
          if (element.state != MSXSpotMarketState.online &&
              element.isListing == 1) {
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

        filterData = [
          ...listingData,
          ...upcomingData,
          ...maybeOnlineData,
          ...newestData
        ];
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
        var etfTickers = topTickers
            .filter((e) => etfMarketConfigs[e.symbol] != null)
            .toList();
        final etfData = filterData
            .filter((e) => etfMarketConfigs[e.symbol] != null)
            .toList();
        etfTickers = _filterTopTickers(
            maxLength: maxLength,
            topSymbols: topSymbols,
            topTickers: etfTickers,
            allTickers: etfData);

        var spotTickers = topTickers
            .filter((e) => etfMarketConfigs[e.symbol] == null)
            .toList();
        final spotData = filterData
            .filter((e) => etfMarketConfigs[e.symbol] == null)
            .toList();
        spotTickers = _filterTopTickers(
            maxLength: maxLength,
            topSymbols: topSymbols,
            topTickers: spotTickers,
            allTickers: spotData);

        topTickers = etfTickers + spotTickers;
        break;
      case MSXTopType.hot:
      case MSXTopType.newest:
        topTickers = _filterTopTickers(
            maxLength: maxLength,
            topSymbols: topSymbols,
            topTickers: topTickers,
            allTickers: filterData);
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
        final isListing =
            config.state != MSXSpotMarketState.online && config.isListing == 1;

        return MSXHomeListWidgetModel(
            symbol: ticker.symbol,
            logo: coinConfig?.logo,
            baseCurrency: config.baseCurrency,
            quoteCurrency: config.quoteCurrency,
            price: ticker.close,
            rate: ticker.changeRate,
            volume: ticker.volume,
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

  /// 合约榜单允许近似比较涨跌幅，仅改变展示顺序，保留接口原始数值。
  @visibleForTesting
  static Future<List<MSXHomeListWidgetModel>> filterContractWith(
    MSXTopType type, {
    required List<MSXTickerModel> tickers,
    required int maxLength,
    required String mDecimalSeparator,
    required String mGroupingSeparator,
    Map<String, MSXCurrencyConfig> currencyConfigs =
        const <String, MSXCurrencyConfig>{},
    Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs =
        const <String, MSXFuturesSymbolModel>{},
  }) async {
    var availableData = <MSXTickerModel>[];

    for (var element in tickers) {
      final config = futuresUMarketConfigs[element.symbol?.toLowerCase()];
      if (config != null &&
          config.contractType == 'PERPETUAL' &&
          config.isDisplay == true) {
        availableData.add(element);
      }
    }

    switch (type) {
      case MSXTopType.up:
        availableData = availableData.sortedByDescending(
            (element) => msxReadOnlySortValue(element.changeRate));
        break;
      case MSXTopType.down:
        availableData = availableData
            .sortedBy((element) => msxReadOnlySortValue(element.changeRate));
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
          volume: ticker.volume,
          openDate: config.onboardDate,
          pricePrecision: config.pricePrecision,
        );
      } else {
        return null;
      }
    }).toList();
  }

  Future<void> getSpotOptionSymbolList() async {
    final requestEpoch = ++_spotFavoriteEpoch;
    try {
      final value = await _quotaRepository.obtainTabSymbolList(
          quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value),
          bizType: MSXBizType.spot,
          isPopup: false);
      // 置顶已先改本地顺序时，丢弃这次回拉，避免旧结果把币打回原位。
      if (requestEpoch != _spotFavoriteEpoch) {
        return;
      }
      isSpotOptionalEmpty = value.first ?? false;
      spotOptionListData =
          value.second.take(isSpotOptionalEmpty ? 6 : 8).toList();

      final value2 = await _quotaRepository.getTabSymbolTickers(
        tabList: spotOptionListData,
      );
      if (requestEpoch != _spotFavoriteEpoch) {
        return;
      }
      final value3 = await _quotaRepository.sortSpotQuotaList(
          value2, MSXQuotaSortTypeEnum.none, true);
      if (requestEpoch != _spotFavoriteEpoch) {
        return;
      }
      spotOptionListData = value3;
      _spotFavoritesDelivered = true;

      delegate?.didReceiveHomeSpotFavorites(
          spotOptionListData, isSpotOptionalEmpty);
    } catch (error, stackTrace) {
      logger.e('[HomeFavorite] spot list failed',
          error: error, stackTrace: stackTrace);
      if (requestEpoch != _spotFavoriteEpoch || _spotFavoritesDelivered) {
        return;
      }
      delegate?.didFailHomeSpotFavorites();
    }
  }

  /// 获取交易对信息列表数据
  Future<void> getFutureOptionSymbolList() async {
    final requestEpoch = ++_futureFavoriteEpoch;
    try {
      final value = await _futuresQuotaRepository.obtainTypeSymbolList(
        quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.all.value),
        uFutures: true,
        isOptional: true,
        currentIndex: 1,
      );
      if (requestEpoch != _futureFavoriteEpoch) {
        return;
      }

      isFutureOptionalEmpty = value.first ?? false;
      futureOptionListData =
          value.second.take(isFutureOptionalEmpty ? 6 : 8).toList();

      //后获取ticker，是否在收藏列表中
      final value2 = await _futuresQuotaRepository.obtainTabSymbolTickers(
        tabList: futureOptionListData,
        typeApi: MSXKlineMarketType.uType.futuresTypeApi(),
        isOptional: true,
      );
      if (requestEpoch != _futureFavoriteEpoch) {
        return;
      }
      futureOptionListData = value2;
      _futureFavoritesDelivered = true;

      delegate?.didReceiveHomeFutureFavorites(
          futureOptionListData, isFutureOptionalEmpty);
    } catch (error, stackTrace) {
      logger.e('[HomeFavorite] futures list failed',
          error: error, stackTrace: stackTrace);
      if (requestEpoch != _futureFavoriteEpoch || _futureFavoritesDelivered) {
        return;
      }
      delegate?.didFailHomeFutureFavorites();
    }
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
      Map<String, MSXCurrencyConfig> currencyConfigs =
          const <String, MSXCurrencyConfig>{},
      Map<String, MSXFuturesSymbolModel> futuresUMarketConfigs =
          const <String, MSXFuturesSymbolModel>{}}) {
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
          volume: ticker.volume,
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
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    for (var element in data) {
      final symbol = element.symbol?.toLowerCase();
      if (symbol != null) {
        _futuresTickers[symbol] = element;
      }
    }
    _sortData();

    if (futureOptionListData.isNotEmpty) {
      final epoch = _futureFavoriteEpoch;
      _futuresQuotaRepository
          .dealWsTickersDatas(data, futureOptionListData)
          .then((value) {
        if (epoch != _futureFavoriteEpoch) {
          return;
        }
        delegate?.didReceiveHomeFutureFavorites(
            value ?? [], isFutureOptionalEmpty);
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
      final epoch = _spotFavoriteEpoch;
      _quotaRepository
          .dealWsTickersDatas(data, spotOptionListData)
          .then((value) {
        if (epoch != _spotFavoriteEpoch) {
          return;
        }
        delegate?.didReceiveHomeSpotFavorites(value ?? [], isSpotOptionalEmpty);
      });
    }
  }
}

extension MSXFuturesTickerExt on MSXFuturesTickerModel {
  MSXTickerModel toTickerModel() {
    return MSXTickerModel(
        symbol: symbol,
        changeRate: rateChange,
        open: o,
        low: low,
        high: high,
        close: close,
        quantity: a,
        volume: vol);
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
  List<MSXHomeListWidgetModel>? newestFutures;

  MSXTopMarketNewComputeResp(
      {this.up,
      this.down,
      this.hot,
      this.newest,
      this.hotFutures,
      this.upFutures,
      this.downFutures,
      this.newestFutures});
}
