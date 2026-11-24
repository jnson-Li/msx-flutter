import 'dart:async';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:get/get.dart';

/// 自选里的 RWA 合约。没有收藏时展示推荐，有收藏时按收藏顺序展示。
class MSXFavRwaFuturesController extends GetxController
    implements MSXTickersListener {
  static const String listUpdate = 'favRwaFuturesListUpdate';

  MSXFavRwaFuturesController({
    MSXRwaFuturesQuotaRepository? quotaRepository,
    MSXRwaFuturesStarRepository? starRepository,
    MSXTickersRepo? tickersRepository,
  })  : _quotaRepository = quotaRepository ?? MSXRwaFuturesQuotaRepository(),
        _stars = starRepository ?? MSXRwaFuturesStarRepository(),
        _injectedTickers = tickersRepository;

  final MSXRwaFuturesQuotaRepository _quotaRepository;
  final MSXRwaFuturesStarRepository _stars;

  /// 测试注入的行情订阅；为空时使用真实 `tickers@rwa` 订阅。
  final MSXTickersRepo? _injectedTickers;
  late final MSXTickersRepo _tickersRepository = _injectedTickers ??
      MSXFuturesTickersRepo(
        delegate: this,
        type: MSXKlineMarketType.uType,
        scope: msxRwaFuturesTickersScope,
      );
  int _wsRequestSeq = 0;
  int _refreshSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;
  bool _wsSubscribed = false;
  StreamSubscription<MSXCollectEvent>? _collectSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  List<MSXFuturesQuotaListBean> listData = <MSXFuturesQuotaListBean>[];
  List<String> addToOptionalSymbolList = <String>[];
  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;
  bool isWaiting = true;
  bool isOptionalEmpty = false;

  /// 刷新失败且没有旧列表。界面结束骨架后显示断网空态。
  bool loadFailed = false;
  String convertCoinUnit = '\$';

  @override
  void onInit() {
    super.onInit();
    convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();
    _collectSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == MSXRwaFuturesStarRepository.eventPage) {
        refreshData();
      }
    });
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((_) {
      refreshData();
    });
    refreshData();
  }

  @override
  void onClose() {
    // 作废仍在途中的刷新，销毁后不再写入状态。
    _refreshSeq++;
    stopWsFollow();
    _collectSubscription?.cancel();
    _loginSubscription?.cancel();
    super.onClose();
  }

  void startWsFollow() {
    _requestWsFollow(true);
  }

  void stopWsFollow() {
    _requestWsFollow(false);
  }

  /// 串行切换 tickers@rwa，后一次请求覆盖前一次。
  Future<void> _requestWsFollow(bool enable) {
    _wsDesired = enable;
    final currentSeq = ++_wsRequestSeq;
    _wsOpChain = _wsOpChain.then((_) async {
      if (currentSeq != _wsRequestSeq) {
        return;
      }
      try {
        if (_wsDesired && !_wsSubscribed) {
          _tickersRepository.startTickerFollow();
          _wsSubscribed = true;
        } else if (!_wsDesired && _wsSubscribed) {
          _tickersRepository.stopTickerFollow();
          _wsSubscribed = false;
        }
      } catch (error, stackTrace) {
        logger.e('RWA合约自选订阅切换失败', error: error, stackTrace: stackTrace);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    if (data.isEmpty ||
        listData.isEmpty ||
        isOptionalEmpty ||
        isClosed ||
        type != MSXKlineMarketType.uType) {
      return;
    }
    var changed = false;
    for (final item in listData) {
      final key = msxRwaFuturesSymbolKey(item.symbol);
      MSXTickerModel? ticker;
      for (final candidate in data) {
        if (msxRwaFuturesSymbolKey(candidate.symbol) == key) {
          ticker = candidate;
          break;
        }
      }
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
            : _quotaRepository.convertQuote(item.quoteCurrency ?? '', close),
      );
      changed = true;
    }
    if (!changed) {
      return;
    }
    if (sortType != MSXQuotaSortTypeEnum.none) {
      listData = sortRwaFuturesQuotaList(listData, sortType);
    }
    update([listUpdate]);
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {}

  /// 刷新来源有四个：初始化、收藏事件、登录事件和下拉刷新，可能并发。
  /// 每次刷新领一个序号，只有最新一次的结果能写入状态，旧请求晚返回时丢弃，
  /// 避免把刚添加的收藏盖回成旧的推荐空态。
  ///
  /// 返回值只描述「本次调用」自己的结果，调用方不要再读控制器上的共享状态判断成败：
  /// 被更新的刷新取代、或控制器已销毁时返回 cancelled，不能当成失败展示。
  Future<MSXRwaFuturesRefreshResult> refreshData() async {
    final seq = ++_refreshSeq;
    try {
      final catalog = await _quotaRepository.getSymbols(
        plateId: msxRwaFuturesAllPlateId,
      );
      final favorites = await _stars.symbols();
      if (seq != _refreshSeq) {
        return MSXRwaFuturesRefreshResult.cancelled;
      }
      // 没有收藏时只推荐默认美股，目录里不存在的合约不会出卡片。
      final view = resolveRwaFavoriteView(
        favoriteSymbols: favorites,
        catalog: catalog,
        symbolOf: (item) => msxRwaFuturesSymbolKey(item.symbol),
        sortType: sortType,
        sort: sortRwaFuturesQuotaList,
        recommendSymbols: MSXConstants.defaultRwaCoinList,
      );
      isOptionalEmpty = view.isOptionalEmpty;
      loadFailed = false;
      listData = view.items;
      if (isOptionalEmpty) {
        for (final item in listData) {
          item.isOptional = false;
        }
        addToOptionalSymbolList = listData
            .map((item) => item.symbol ?? '')
            .where((symbol) => symbol.isNotEmpty)
            .toList();
      } else {
        for (final item in listData) {
          item.isOptional = true;
        }
      }
      return MSXRwaFuturesRefreshResult.success;
    } catch (e, s) {
      logger.e('RWA合约自选刷新失败', error: e, stackTrace: s);
      // 旧请求失败不能覆盖较新请求的结果，也不能把页面标成失败。
      if (seq != _refreshSeq) {
        return MSXRwaFuturesRefreshResult.cancelled;
      }
      if (listData.isEmpty) {
        loadFailed = true;
      }
      return MSXRwaFuturesRefreshResult.failure;
    } finally {
      // 旧请求不结束等待态：最新一次请求完成时才收起骨架。
      if (seq == _refreshSeq) {
        isWaiting = false;
        if (!isClosed) {
          update([listUpdate]);
        }
      }
    }
  }

  /// 把空态里勾选的推荐合约一次性加入自选。
  Future<void> addSelected() async {
    if (addToOptionalSymbolList.isEmpty) {
      return;
    }
    try {
      await _stars.replace(addToOptionalSymbolList);
      eventBus
          .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
    } catch (e, s) {
      logger.e('RWA合约批量收藏失败', error: e, stackTrace: s);
    }
  }

  Future<bool> remove(String symbol) async {
    try {
      await _stars.remove(symbol);
      eventBus
          .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
      return true;
    } catch (e, s) {
      logger.e('RWA合约取消收藏失败 symbol=$symbol', error: e, stackTrace: s);
      return false;
    }
  }

  Future<void> top(String symbol) async {
    try {
      await _stars.top(symbol);
      sortType = MSXQuotaSortTypeEnum.none;
      eventBus
          .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
    } catch (e, s) {
      logger.e('RWA合约自选置顶失败 symbol=$symbol', error: e, stackTrace: s);
    }
  }

  void sortList(MSXQuotaSortTypeEnum type) {
    sortType = type;
    if (isOptionalEmpty || listData.isEmpty) {
      return;
    }
    listData = sortRwaFuturesQuotaList(listData, type);
    update([listUpdate]);
  }
}
