import 'dart:async';

import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 首页 RWA 榜单回调。现货和合约分开通知，避免一次推送把另一边的列表刷掉。
abstract class MSXRwaHomeMarketListener {
  void didReceiveRwaSpotRankings(MSXRwaHomeSpotRanks ranks);

  void didReceiveRwaFuturesRankings(MSXRwaHomeFuturesRanks ranks);

  void didReceiveRwaSpotFavorites(
    List<MSXSpotQuotaListModel> list,
    bool isOptionalEmpty,
  );

  void didReceiveRwaFuturesFavorites(
    List<MSXFuturesQuotaListBean> list,
    bool isOptionalEmpty,
  );

  /// 第一次加载失败。已经展示过的列表不走这里。
  void didFailRwaSpotRanks();

  void didFailRwaFuturesRanks();

  void didFailRwaSpotFavorites();

  void didFailRwaFuturesFavorites();
}

/// 首页 RWA 行情。接口和 WebSocket 与行情页相同：现货 `assetType=1` + `tickers@rwa`，
/// 合约 `assetType=rwa` + U 本位 `tickers@rwa`。榜单在本地排序，和币币首页一样。
class MSXRwaHomeMarketFollow implements MSXTickersListener {
  MSXRwaHomeMarketFollow({
    required this.listener,
    this.rankLimit = 8,
    this.newestLimit = 6,
    MSXRwaSpotQuotaRepository? spotRepository,
    MSXRwaFuturesQuotaRepository? futuresRepository,
    MSXRwaSpotStarRepository? spotStars,
    MSXRwaFuturesStarRepository? futuresStars,
    MSXTickersRepo? spotTickers,
    MSXTickersRepo? futuresTickers,
  })  : _spotRepository = spotRepository ?? MSXRwaSpotQuotaRepository(),
        _futuresRepository =
            futuresRepository ?? MSXRwaFuturesQuotaRepository(),
        _spotStars = spotStars ?? MSXRwaSpotStarRepository(),
        _futuresStars = futuresStars ?? MSXRwaFuturesStarRepository() {
    _spotTickersRepo = spotTickers ??
        MSXSpotTickersRepos(delegate: this, scope: msxRwaSpotTickersScope);
    _futuresTickersRepo = futuresTickers ??
        MSXFuturesTickersRepo(
          delegate: this,
          type: MSXKlineMarketType.uType,
          scope: msxRwaFuturesTickersScope,
        );
  }

  final MSXRwaHomeMarketListener listener;
  final int rankLimit;
  final int newestLimit;
  final MSXRwaSpotQuotaRepository _spotRepository;
  final MSXRwaFuturesQuotaRepository _futuresRepository;
  final MSXRwaSpotStarRepository _spotStars;
  final MSXRwaFuturesStarRepository _futuresStars;
  late final MSXTickersRepo _spotTickersRepo;
  late final MSXTickersRepo _futuresTickersRepo;

  final Map<String, MSXTickerModel> _spotTickers = {};
  final Map<String, MSXTickerModel> _futuresTickers = {};
  List<MSXSpotQuotaListModel> _spotQuotes = [];
  List<MSXFuturesQuotaListBean> _futuresQuotes = [];
  List<String> _spotFavoriteSymbols = [];
  List<String> _futuresFavoriteSymbols = [];
  int _spotLoadEpoch = 0;
  int _futuresLoadEpoch = 0;
  int _spotFavoriteEpoch = 0;
  int _futuresFavoriteEpoch = 0;
  bool _started = false;
  // 收藏接口返回前，空名单和「用户没有自选」无法区分。两个标记都就绪才刷新自选。
  bool _spotFavoritesReady = false;
  bool _spotCatalogReady = false;
  bool _futuresFavoritesReady = false;
  bool _futuresCatalogReady = false;
  // 已经把自选交给过界面。之后的刷新失败时保留这份列表，不用新请求把界面打回骨架屏。
  bool _spotFavoritesPublished = false;
  bool _futuresFavoritesPublished = false;
  StreamSubscription<MSXCollectEvent>? _collectSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  bool isSpotFavorite(String symbol) {
    return _spotFavoriteSymbols.contains(msxRwaSpotSymbolKey(symbol));
  }

  bool isFuturesFavorite(String symbol) {
    return _futuresFavoriteSymbols.contains(msxRwaFuturesSymbolKey(symbol));
  }

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    // 目录在后台校验后变化时重读榜单和自选，避免旧目录一直停在首页。
    _spotRepository.addDirectoryChangedListener(_onSpotDirectoryChanged);
    _collectSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == MSXRwaSpotStarRepository.eventPage) {
        reloadSpotFavorites();
      } else if (event.page == MSXRwaFuturesStarRepository.eventPage) {
        reloadFuturesFavorites();
      }
    });
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((_) {
      reloadSpotFavorites();
      reloadFuturesFavorites();
    });
    _spotTickersRepo.startTickerFollow();
    _futuresTickersRepo.startTickerFollow();
    reloadSpotQuotes();
    reloadFuturesQuotes();
    reloadSpotFavorites();
    reloadFuturesFavorites();
  }

  void stop() {
    if (!_started) {
      return;
    }
    _started = false;
    _spotRepository.removeDirectoryChangedListener(_onSpotDirectoryChanged);
    _spotLoadEpoch++;
    _futuresLoadEpoch++;
    _spotFavoriteEpoch++;
    _futuresFavoriteEpoch++;
    _spotFavoritesReady = false;
    _spotCatalogReady = false;
    _futuresFavoritesReady = false;
    _futuresCatalogReady = false;
    _spotFavoritesPublished = false;
    _futuresFavoritesPublished = false;
    _collectSubscription?.cancel();
    _loginSubscription?.cancel();
    _collectSubscription = null;
    _loginSubscription = null;
    _spotTickersRepo.stopTickerFollow();
    _futuresTickersRepo.stopTickerFollow();
  }

  Future<void> reloadSpotQuotes() {
    final epoch = ++_spotLoadEpoch;
    return _loadSpotQuotes(epoch);
  }

  /// 现货目录在后台校验后变化。只重拉现货榜单和自选，合约不受影响。
  void _onSpotDirectoryChanged() {
    if (!_started) {
      return;
    }
    reloadSpotQuotes();
    reloadSpotFavorites();
  }

  Future<void> reloadFuturesQuotes() {
    final epoch = ++_futuresLoadEpoch;
    return _loadFuturesQuotes(epoch);
  }

  Future<void> reloadSpotFavorites() {
    final epoch = ++_spotFavoriteEpoch;
    // 自选还没展示过时，新请求一发出就作废上一份名单。
    // 否则上一份在目录未完成时被标成就绪，这次请求失败后，目录返回仍会把旧名单发出去。
    if (!_spotFavoritesPublished) {
      _spotFavoritesReady = false;
      _spotFavoriteSymbols = [];
    }
    return _loadSpotFavorites(epoch);
  }

  Future<void> reloadFuturesFavorites() {
    final epoch = ++_futuresFavoriteEpoch;
    // 与现货相同：还没展示过的名单在新请求开始时作废，已展示的列表留给失败后的行情继续刷新。
    if (!_futuresFavoritesPublished) {
      _futuresFavoritesReady = false;
      _futuresFavoriteSymbols = [];
    }
    return _loadFuturesFavorites(epoch);
  }

  Future<void> addSpotFavorites(List<String> symbols) async {
    if (symbols.isEmpty) {
      return;
    }
    await _spotStars.replace(symbols);
    eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
  }

  Future<void> addFuturesFavorites(List<String> symbols) async {
    if (symbols.isEmpty) {
      return;
    }
    await _futuresStars.replace(symbols);
    eventBus.fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
  }

  Future<void> changeSpotFavorite(String symbol, {required bool add}) async {
    if (add) {
      await _spotStars.add(symbol);
    } else {
      await _spotStars.remove(symbol);
    }
    eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
  }

  Future<void> changeFuturesFavorite(String symbol, {required bool add}) async {
    if (add) {
      await _futuresStars.add(symbol);
    } else {
      await _futuresStars.remove(symbol);
    }
    eventBus.fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
  }

  Future<void> pinSpotFavorite(String symbol) async {
    await _spotStars.top(symbol);
    eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
  }

  Future<void> pinFuturesFavorite(String symbol) async {
    await _futuresStars.top(symbol);
    eventBus.fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    if (!_started || data.isEmpty) {
      return;
    }
    for (final ticker in data) {
      final key = msxRwaSpotSymbolKey(ticker.symbol);
      if (key.isEmpty) {
        continue;
      }
      _spotTickers[key] = ticker;
    }
    _paintSpotQuotes();
    _publishSpot();
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    if (!_started || data.isEmpty || type != MSXKlineMarketType.uType) {
      return;
    }
    for (final ticker in data) {
      final key = msxRwaFuturesSymbolKey(ticker.symbol);
      if (key.isEmpty) {
        continue;
      }
      _futuresTickers[key] = ticker;
    }
    _paintFuturesQuotes();
    _publishFutures();
  }

  Future<void> _loadSpotQuotes(int epoch) async {
    try {
      final quotes = await _spotRepository.getSymbols(
        plateId: MSXRwaSpotPlateId.all,
      );
      if (epoch != _spotLoadEpoch || !_started) {
        return;
      }
      _spotQuotes = quotes;
      _spotCatalogReady = true;
      _paintSpotQuotes();
      _publishSpot();
    } catch (error, stackTrace) {
      // 还没展示过榜单时通知界面结束骨架。已经有榜时保持原列表。
      logger.e('RWA现货首页行情加载失败', error: error, stackTrace: stackTrace);
      if (!_spotCatalogReady) {
        listener.didFailRwaSpotRanks();
      }
    }
  }

  Future<void> _loadFuturesQuotes(int epoch) async {
    try {
      final quotes = await _futuresRepository.getSymbols(
        plateId: msxRwaFuturesAllPlateId,
      );
      if (epoch != _futuresLoadEpoch || !_started) {
        return;
      }
      _futuresQuotes = quotes;
      _futuresCatalogReady = true;
      _paintFuturesQuotes();
      _publishFutures();
    } catch (error, stackTrace) {
      logger.e('RWA合约首页行情加载失败', error: error, stackTrace: stackTrace);
      if (!_futuresCatalogReady) {
        listener.didFailRwaFuturesRanks();
      }
    }
  }

  Future<void> _loadSpotFavorites(int epoch) async {
    try {
      final symbols = await _spotStars.symbols();
      if (epoch != _spotFavoriteEpoch || !_started) {
        return;
      }
      _spotFavoriteSymbols = symbols;
      _spotFavoritesReady = true;
      if (!_spotCatalogReady) {
        final quotes = await _spotRepository.getSymbols(
          plateId: MSXRwaSpotPlateId.all,
        );
        if (epoch != _spotFavoriteEpoch || !_started) {
          return;
        }
        _spotQuotes = quotes;
        _spotCatalogReady = true;
        _paintSpotQuotes();
        _publishSpotRanks();
      }
      _publishSpotFavorites();
    } catch (error, stackTrace) {
      logger.e('RWA现货首页自选加载失败', error: error, stackTrace: stackTrace);
      if (epoch != _spotFavoriteEpoch || !_started) {
        return;
      }
      // 收藏名单已拿到但目录失败（首次安装网络未就绪时常见）也要通知失败，
      // 否则界面没有失败态和重试入口，会一直停在骨架屏。已展示过的列表保持不动。
      if (!_spotFavoritesPublished) {
        listener.didFailRwaSpotFavorites();
      }
    }
  }

  Future<void> _loadFuturesFavorites(int epoch) async {
    try {
      final symbols = await _futuresStars.symbols();
      if (epoch != _futuresFavoriteEpoch || !_started) {
        return;
      }
      _futuresFavoriteSymbols = symbols;
      _futuresFavoritesReady = true;
      if (!_futuresCatalogReady) {
        final quotes = await _futuresRepository.getSymbols(
          plateId: msxRwaFuturesAllPlateId,
        );
        if (epoch != _futuresFavoriteEpoch || !_started) {
          return;
        }
        _futuresQuotes = quotes;
        _futuresCatalogReady = true;
        _paintFuturesQuotes();
        _publishFuturesRanks();
      }
      _publishFuturesFavorites();
    } catch (error, stackTrace) {
      logger.e('RWA合约首页自选加载失败', error: error, stackTrace: stackTrace);
      if (epoch != _futuresFavoriteEpoch || !_started) {
        return;
      }
      // 与现货相同：名单就绪但目录失败时也要结束骨架，交给界面展示重试。
      if (!_futuresFavoritesPublished) {
        listener.didFailRwaFuturesFavorites();
      }
    }
  }

  /// 用已经收到的 `tickers@rwa` 覆盖现货行。开盘价沿用行情仓库，和行情页涨跌幅一致。
  void _paintSpotQuotes() {
    final openPrices = _spotRepository.openPrices;
    for (final item in _spotQuotes) {
      final key = msxRwaSpotSymbolKey(item.symbol);
      final ticker = _spotTickers[key];
      if (ticker == null) {
        continue;
      }
      msxRwaSpotWriteQuote(
        item,
        close: ticker.close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        openPrice: openPrices[key],
        convert: _spotRepository.convertQuote(
          item.quoteCurrency ?? '',
          ticker.close ?? '0',
        ),
      );
    }
  }

  /// 用已经收到的合约 `tickers@rwa` 覆盖价格、涨跌幅和成交额。
  void _paintFuturesQuotes() {
    for (final item in _futuresQuotes) {
      final key = msxRwaFuturesSymbolKey(item.symbol);
      final ticker = _futuresTickers[key];
      if (ticker == null) {
        continue;
      }
      final close = ticker.close;
      msxRwaFuturesWriteQuote(
        item,
        close: close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        convert: close == null || close.isEmpty
            ? null
            : _futuresRepository.convertQuote(item.quoteCurrency ?? '', close),
      );
    }
  }

  void _publishSpot() {
    _publishSpotRanks();
    _publishSpotFavorites();
  }

  void _publishFutures() {
    _publishFuturesRanks();
    _publishFuturesFavorites();
  }

  void _publishSpotRanks() {
    // 行情推送可能先到。目录还是空名单时，排出来的空榜不是「没有币」，不能刷成暂无数据。
    if (!_spotCatalogReady) {
      return;
    }
    listener.didReceiveRwaSpotRankings(
      msxRwaHomeRankSpotMarkets(
        rows: _spotQuotes,
        maxLength: rankLimit,
        newestMaxLength: newestLimit,
        now: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  void _publishFuturesRanks() {
    if (!_futuresCatalogReady) {
      return;
    }
    listener.didReceiveRwaFuturesRankings(
      msxRwaHomeRankFuturesMarkets(
        rows: _futuresQuotes,
        maxLength: rankLimit,
        newestMaxLength: newestLimit,
        now: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  void _publishSpotFavorites() {
    // 行情推送可能先到。收藏和目录都未完成时，空名单不是「没有自选」。
    if (!_spotFavoritesReady || !_spotCatalogReady) {
      return;
    }
    final slice = msxRwaHomeFavoriteSlice<MSXSpotQuotaListModel>(
      favoriteSymbols: _spotFavoriteSymbols,
      catalog: _spotQuotes,
      symbolOf: (item) => msxRwaSpotSymbolKey(item.symbol),
      recommendable: msxRwaHomeSpotRecommendable,
    );
    listener.didReceiveRwaSpotFavorites(slice.items, slice.isOptionalEmpty);
    _spotFavoritesPublished = true;
  }

  void _publishFuturesFavorites() {
    if (!_futuresFavoritesReady || !_futuresCatalogReady) {
      return;
    }
    final slice = msxRwaHomeFavoriteSlice<MSXFuturesQuotaListBean>(
      favoriteSymbols: _futuresFavoriteSymbols,
      catalog: _futuresQuotes,
      symbolOf: (item) => msxRwaFuturesSymbolKey(item.symbol),
      recommendable: msxRwaHomeFuturesRecommendable,
    );
    listener.didReceiveRwaFuturesFavorites(slice.items, slice.isOptionalEmpty);
    _futuresFavoritesPublished = true;
  }
}
