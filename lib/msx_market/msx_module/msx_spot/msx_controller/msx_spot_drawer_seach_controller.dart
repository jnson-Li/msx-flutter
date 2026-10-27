import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_shared_spot_tickers_map.dart';
import 'package:get/get.dart';

import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart' show MSXTickerModel;
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_pair.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';

class MSXSpotDrawerSeachController extends GetxController {
  final MSXSearchRepository _searchRepository = MSXSearchRepository();
  final MSXSpotMarketConfigRepository _spotMarketConfigRepository =
      MSXSpotMarketConfigRepository();

  MSXSpotQuotaPageController? _pageController;
  // ignore: unused_field
  Worker? _tickersWorker;
  // ignore: unused_field
  Worker? _hScrollWorker;
  final RxBool isUserVerticalScrolling = false.obs;
  // 直接处理WS批次数据，移除缓冲与消费队列

  static const String searchTopUpdate = 'searchTopUpdate';
  static const String searchListUpdate = 'searchListUpdate';

  String getSearchItemUpdateId(String symbol) => 'searchItemUpdate_$symbol';

  final RxString keyword = ''.obs;
  bool get isHotMode => keyword.value.isEmpty;

  final List<MSXSpotQuotaListModel> topHotList = <MSXSpotQuotaListModel>[];
  final List<MSXSpotQuotaListModel> searchResultSpotList = <MSXSpotQuotaListModel>[];
  final List<MSXHomeSearchHistoryItem> historyData =
      <MSXHomeSearchHistoryItem>[];

  bool isTopLoading = true;
  bool isResultLoading = false;

  final MSXQuotaRepo _quotaRepository = MSXQuotaRepo();
  final List<MSXSpotQuotaListModel> _allSpotList = <MSXSpotQuotaListModel>[];
  List<MSXSpotQuotaListModel> _searchSpotList = <MSXSpotQuotaListModel>[];
  bool _allLoaded = false;

  Worker? _debounceWorker;
  StreamSubscription<MSXCollectEvent>? _collectEventSubscription;

  late MSXSharedSpotTickersMap _shared;

  @override
  void onInit() {
    super.onInit();
    _shared = Get.isRegistered<MSXSharedSpotTickersMap>()
        ? Get.find<MSXSharedSpotTickersMap>()
        : Get.put(MSXSharedSpotTickersMap(), permanent: true);
    _setupPageControllerListener();
    _debounceWorker = debounce<String>(keyword, (val) {
      _doSearch(val);
    }, time: const Duration(milliseconds: 250));
    Future(() async {
      final t0 = DateTime.now().millisecondsSinceEpoch;
      await _fetchData();
      spotApiLog(
          '[Search] _fetchData done in ${DateTime.now().millisecondsSinceEpoch - t0}ms');
      final t1 = DateTime.now().millisecondsSinceEpoch;
      await Future.wait([
        _loadAllSpotList(),
        _fetchHistoryData(),
      ]);
      spotApiLog(
          '[Search] history+favorite done in ${DateTime.now().millisecondsSinceEpoch - t1}ms');
      _applyFavoritesToHotList();
      _applyLogosToHotList();
      update([searchTopUpdate]);
      // 建立WS监听（全量），并立即补一次种子数据
      startWatchingSymbols(eventName: 'onInit');
      _reseedFromCurrentTickers(reason: 'init');
    });

    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'spotList' || event.page == 'drawer') {
        _applyFavoritesToHotList();
        final ids = <String>[searchTopUpdate, searchListUpdate];
        ids.addAll(
            topHotList.map((e) => getSearchItemUpdateId(e.symbol ?? '')));
        ids.addAll(searchResultSpotList
            .map((e) => getSearchItemUpdateId(e.symbol ?? '')));
        update(ids);
      }
    });
  }

  @override
  void onClose() {
    stopWatchingSymbols(eventName: 'onClose');
    _hScrollWorker?.dispose();
    _debounceWorker?.dispose();
    _collectEventSubscription?.cancel();
    _pageController = null;
    super.onClose();
  }

  void setKeyword(String text) {
    keyword.value = text;
  }

  void _setupPageControllerListener() {
    try {
      // 仅绑定抽屉页面实例，避免误连主页面导致状态串扰
      if (Get.isRegistered<MSXSpotQuotaPageController>(tag: 'drawer')) {
        _pageController = Get.find<MSXSpotQuotaPageController>(tag: 'drawer');
        _hScrollWorker = ever<bool>(
          _pageController!.isUserHorizontalScrolling,
          (bool isScrolling) {
            _onScrollStateChanged(axis: 'horizontal', isScrolling: isScrolling);
          },
        );
        startWatchingSymbols(eventName: 'bindDrawerPageController');
      } else {
        _pageController = null;
      }
    } catch (_) {}
  }

  Future<void> _fetchData() async {
    isTopLoading = true;
    final st = DateTime.now().millisecondsSinceEpoch;
    update([searchTopUpdate]);
    try {
      // 热门仅构建 symbol 列表，价格由 WS 填充
      final mTopHotList = await _fetchHotSearchCoins();
      topHotList
        ..clear()
        ..addAll(mTopHotList);
      _applyFavoritesToHotList();
      update([searchTopUpdate]);
    } finally {
      isTopLoading = false;
      update([searchTopUpdate]);
      spotApiLog(
          '[Search] _fetchData total ${DateTime.now().millisecondsSinceEpoch - st}ms');
    }
  }

  Future<void> _fetchHistoryData() async {
    try {
      final st = DateTime.now().millisecondsSinceEpoch;
      final history = await _searchRepository.getSearchBizHistory(MSXBizType.spot);
      final spotMarketCfg =
          await _spotMarketConfigRepository.getSpotMarketConfigFromApi();
      List<MSXHomeSearchHistoryItem> whileHistory = [];
      if (history != null && history.isNotEmpty) {
        for (var elementHistory in history) {
          var symbolBean = spotMarketCfg.firstOrNullWhere(
              (element) => element.symbol == elementHistory.symbol);
          if ((symbolBean?.state?.value == 'ONLINE' ||
                  symbolBean?.state?.value == 'OFFLINE') &&
              symbolBean?.displayLevel?.value == 'FULL') {
            whileHistory.add(elementHistory);
          }
        }
      }
      historyData
        ..clear()
        ..addAll(whileHistory);
      update([searchTopUpdate]);
      spotApiLog(
          '[Search] _fetchHistoryData ${DateTime.now().millisecondsSinceEpoch - st}ms');
    } catch (e) {
      historyData.clear();
      update([searchTopUpdate]);
    }
  }

  void clearHistory() {
    historyData.clear();
    _searchRepository.clearSearchBizHistory(MSXBizType.spot);
    update([searchTopUpdate]);
  }

  Future<void> _refreshLists() async {
    _applyFavoritesToHotList();
    update([searchTopUpdate, searchListUpdate]);
  }

  Future<void> _doSearch(String text) async {
    isResultLoading = text.isNotEmpty;
    update([searchListUpdate]);
    final st = DateTime.now().millisecondsSinceEpoch;
    MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
      'page_name': 'drawer',
      'search_keyword': text,
    });
    try {
      if (text.isNotEmpty) {
        if (!_allLoaded) {
          await _loadAllSpotList();
        }
        final filtered = _filterAllByKeyword(text);
        searchResultSpotList
          ..clear()
          ..addAll(filtered);
        _reseedFromCurrentTickers(reason: 'search');
      } else {
        _handleSwitchToHotMode();
      }

      MSXEventsTrackUtil.track(
          (searchResultSpotList.isNotEmpty || text.isEmpty)
              ? MSXSearchEvent.searchResult.name
              : MSXSearchEvent.noSearchResult.name,
          properties: {
            'page_name': 'drawer',
            'search_keyword': text,
          });
    } catch (e) {
      logger.e(e);
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': 'drawer',
        'search_keyword': text,
      });
    } finally {
      if (text.isNotEmpty) {
        isResultLoading = false;
        update([searchListUpdate]);
      }
      spotApiLog(
          '[Search] _doSearch("$text") total ${DateTime.now().millisecondsSinceEpoch - st}ms');
    }
  }

  void _handleSwitchToHotMode() {
    _reseedFromCurrentTickers(reason: 'searchCleared');
    _applyFavoritesToHotList();
    final ids = <String>[searchTopUpdate];
    ids.addAll(topHotList.map((e) => getSearchItemUpdateId(e.symbol ?? '')));
    update(ids);
  }

  Future<void> _loadAllSpotList() async {
    if (_allLoaded) return;
    final st = DateTime.now().millisecondsSinceEpoch;
    try {
      final tabBean =
          MSXQuotaItemModel(name: 'All', id: MSXQuotaItemIdEnum.all.value);
      final pair = await _quotaRepository.obtainTabSymbolList(
          quotaBean: tabBean, bizType: MSXBizType.spot, isPopup: true);
      final baseList = pair.second;
      _allSpotList
        ..clear()
        ..addAll(baseList);
      _allLoaded = true;
      _searchSpotList = await _quotaRepository.obtainSymbolListForSearch();
      spotApiLog(
          '[Search] _loadAllSpotList count=${_allSpotList.length} cost ${DateTime.now().millisecondsSinceEpoch - st}ms');
      // 修正热门区自选状态（避免 All 列表未就绪时的默认 false）
      if (topHotList.isNotEmpty) {
        _applyFavoritesToHotList();
        update([searchTopUpdate]);
      }
    } catch (e, s) {
      spotError('[Search] _loadAllSpotList failed', error: e, stackTrace: s);
    }
  }

  List<MSXSpotQuotaListModel> _filterAllByKeyword(String text) {
    final kw = text.toLowerCase();
    List<MSXSpotQuotaListModel> allList = [];
    allList.addAll(_allSpotList);
    allList.addAll(_searchSpotList);
    final matched = allList.where((e) {
      final symbol = (e.symbol ?? '').toLowerCase();
      final base = (e.baseCurrencyDisplayName ?? '').toLowerCase();
      final quote = (e.quoteCurrencyDisplayName ?? '').toLowerCase();
      return symbol.contains(kw) || base.contains(kw) || quote.contains(kw);
    }).toList();
    return matched;
  }

  /// 切换搜索结果收藏。全量缓存和搜索结果可能不是同一对象，星标要一起改。
  Future<bool> onFavoriteChangedBySymbol(String symbol, bool t) async {
    if (symbol.isEmpty) {
      return false;
    }
    try {
      await _setFavorites(
          marketType: MSXKlineMarketType.spot, isFavorites: t, symbol: symbol);
    } catch (error, stackTrace) {
      spotError('[Search] 搜索结果收藏失败 symbol=$symbol',
          error: error, stackTrace: stackTrace);
      return false;
    }
    eventBus.fire(MSXCollectEvent(page: 'spotList'));
    _markSymbolOptional(symbol, t);
    await _refreshLists();
    update([getSearchItemUpdateId(symbol)]);
    return true;
  }

  void _markSymbolOptional(String symbol, bool value) {
    for (final item in _allSpotList) {
      if (item.symbol == symbol) {
        item.isOptional = value;
      }
    }
    for (final item in _searchSpotList) {
      if (item.symbol == symbol) {
        item.isOptional = value;
      }
    }
    for (final item in searchResultSpotList) {
      if (item.symbol == symbol) {
        item.isOptional = value;
      }
    }
  }

  Future<List<MSXSpotQuotaListModel>> _fetchHotSearchCoins() async {
    final hots = await _searchRepository.getHotCoinItems();
    final symbols = hots
            ?.map((e) => e.marketName ?? '')
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];
    final List<MSXSpotQuotaListModel> list = [];
    for (int i = 0; i < symbols.length; i++) {
      final sym = symbols[i];
      final cfg = _spotMarketConfigRepository.getSpotMarketConfig(symbol: sym);
      final base = cfg?.baseCurrency;
      final quote = cfg?.quoteCurrency;
      // 现货、杠杆、合约等类型都一样：对不上当前市场配置就不展示，避免标题变成 `/`。
      if (!msxSearchPairIsDisplayable(base: base, quote: quote)) {
        continue;
      }
      final baseDisplay = MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: base ?? '')
              ?.displayName ??
          base?.toUpperCase();
      final quoteDisplay = MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: quote ?? '')
              ?.displayName ??
          quote?.toUpperCase();
      list.add(MSXSpotQuotaListModel(
        symbol: sym,
        baseCurrency: base,
        quoteCurrency: quote,
        baseCurrencyDisplayName: baseDisplay,
        quoteCurrencyDisplayName: quoteDisplay,
        close: '--',
        cr: null,
        vol: null,
        isOnLine: null,
        isOptional: false,
        logo: null,
      ));
    }
    return list;
  }

  void _applyFavoritesToHotList() {
    for (int i = 0; i < topHotList.length; i++) {
      final e = topHotList[i];
      final bean = _allSpotList.firstWhereOrNull((b) => b.symbol == e.symbol);
      if (bean != null) {
        topHotList[i] = MSXSpotQuotaListModel(
          symbol: e.symbol,
          quoteCurrency: e.quoteCurrency,
          baseCurrency: e.baseCurrency,
          close: e.close,
          closeIntentString: e.closeIntentString,
          ratio: e.ratio,
          convert: e.convert,
          cr: e.cr,
          vol: e.vol,
          realClose: e.realClose,
          realCr: e.realCr,
          weight: e.weight,
          isOnLine: e.isOnLine,
          isOptional: bean.isOptional,
          state: e.state,
          displayLevel: e.displayLevel,
          type: e.type,
          baseCurrencyDisplayName: e.baseCurrencyDisplayName,
          quoteCurrencyDisplayName: e.quoteCurrencyDisplayName,
          nextState: e.nextState,
          stateTime: e.stateTime,
          nextStateTime: e.nextStateTime,
          logo: e.logo,
        );
      }
    }
  }

  void _applyLogosToHotList() {
    for (int i = 0; i < topHotList.length; i++) {
      final e = topHotList[i];
      final bean = _allSpotList.firstWhereOrNull((b) => b.symbol == e.symbol);
      if (bean?.logo != null && bean!.logo!.isNotEmpty) {
        topHotList[i] = MSXSpotQuotaListModel(
          symbol: e.symbol,
          quoteCurrency: e.quoteCurrency,
          baseCurrency: e.baseCurrency,
          close: e.close,
          closeIntentString: e.closeIntentString,
          ratio: e.ratio,
          convert: e.convert,
          cr: e.cr,
          vol: e.vol,
          realClose: e.realClose,
          realCr: e.realCr,
          weight: e.weight,
          isOnLine: e.isOnLine,
          isOptional: e.isOptional,
          state: e.state,
          displayLevel: e.displayLevel,
          type: e.type,
          baseCurrencyDisplayName: e.baseCurrencyDisplayName,
          quoteCurrencyDisplayName: e.quoteCurrencyDisplayName,
          nextState: e.nextState,
          stateTime: e.stateTime,
          nextStateTime: e.nextStateTime,
          logo: bean.logo,
        );
      }
    }
  }

  // 关键词拼接搜索已被“本地过滤 All 列表”替代

  Future _setFavorites({
    required MSXKlineMarketType marketType,
    required bool isFavorites,
    required String symbol,
  }) async {
    if (marketType == MSXKlineMarketType.margin ||
        marketType == MSXKlineMarketType.spot) {
      return MSXQuotaRepo().changeOptional(symbol, type: isFavorites ? 0 : 1);
    } else {
      // 当前抽屉只处理现货/杠杆收藏
      return Future.value();
    }
  }

  Map<String, dynamic> onSpotItemTap(
      MSXSearchItemUiData item, MSXBizType bizType) {
    _searchRepository.traceClick(symbol: item.symbol).then((value) {});
    final isEtf =
        MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: item.symbol) !=
            null;
    MSXSpotTradePrefs.setSpotTradeSymbol(item.symbol,
        bizType: bizType, isEtf: isEtf);
    _saveItemToHistory(item);
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': 'drawer',
        'is_self_choose': item.isFavorites,
        'tradepair_name': item.symbol,
        'is_search_click': true,
        'search_keyword': keyword.value,
      },
    );
    return MSXSymbolCallbackModel()
        .get(bizType: bizType, isEtf: isEtf, symbol: item.symbol);
  }

  void _saveItemToHistory(MSXSearchItemUiData item) {
    final sampleItem = historyData.firstWhereOrNull((element) =>
        element.symbol == item.symbol && element.marketType == item.marketType);
    if (sampleItem != null) {
      historyData.remove(sampleItem);
    }
    historyData.insert(
        0,
        MSXHomeSearchHistoryItem(item.marketType, item.symbol,
            item.marketName, item.desc, item.marginNum));
    if (historyData.length > 8) {
      final sliced = historyData.getRange(0, 8).toList();
      historyData
        ..clear()
        ..addAll(sliced);
    }
    _searchRepository.saveSearchBizHistory(historyData.toList(), MSXBizType.spot);
    update([searchTopUpdate]);
  }

  Future<void> _handleTickersDataMap(Map<String, MSXTickerModel> dataMap) async {
    if (dataMap.isEmpty) return;
    spotWsLog('[Search] WS batch size: ${dataMap.length}');
    final bool useHot = isHotMode;
    final List<String> changedSymbols = [];
    if (useHot) {
      if (topHotList.isEmpty) return;
      for (int i = 0; i < topHotList.length; i++) {
        final element = topHotList[i];
        final symbol = element.symbol;
        if (symbol == null || symbol.isEmpty) continue;
        final newBean = dataMap[symbol];
        if (newBean != null) {
          final int precision = _spotMarketConfigRepository
                  .getSpotMarketConfig(symbol: symbol)
                  ?.pricePrecision ??
              0;
          final String formattedPrice =
              newBean.close?.toDecimalString(scale: precision) ??
                  element.close ??
                  '--';
          // 将涨跌幅格式化为百分比字符串（保持与现有现货Item一致 "-1.23%" 或 "+1.23%"）
          final double? rate = newBean.changeRate?.toDouble();
          final String? crStr = rate == null
              ? element.cr
              : (rate == 0
                  ? '0%'
                  : (rate > 0
                      ? '+${(rate * 100).toStringAsFixed(2)}%'
                      : '${(rate * 100).toStringAsFixed(2)}%'));
          topHotList[i] = MSXSpotQuotaListModel(
            symbol: element.symbol,
            quoteCurrency: element.quoteCurrency,
            baseCurrency: element.baseCurrency,
            close: formattedPrice,
            closeIntentString: element.closeIntentString,
            ratio: element.ratio,
            convert: element.convert,
            cr: crStr,
            vol: newBean.volume ?? element.vol,
            realClose: element.realClose,
            realCr: element.realCr,
            weight: element.weight,
            isOnLine: element.isOnLine,
            isOptional: element.isOptional,
            state: element.state,
            displayLevel: element.displayLevel,
            type: element.type,
            baseCurrencyDisplayName: element.baseCurrencyDisplayName,
            quoteCurrencyDisplayName: element.quoteCurrencyDisplayName,
            nextState: element.nextState,
            stateTime: element.stateTime,
            nextStateTime: element.nextStateTime,
            logo: element.logo,
          );
          changedSymbols.add(symbol);
        }
      }
    } else {
      if (searchResultSpotList.isEmpty) return;
      for (int i = 0; i < searchResultSpotList.length; i++) {
        final element = searchResultSpotList[i];
        final s = element.symbol ?? '';
        final newBean = dataMap[s];
        if (newBean != null) {
          final int precision = _spotMarketConfigRepository
                  .getSpotMarketConfig(symbol: s)
                  ?.pricePrecision ??
              0;
          element.close =
              newBean.close?.toDecimalString(scale: precision) ?? element.close;
          final r = newBean.changeRate?.toDouble();
          element.cr = r == null
              ? element.cr
              : (r == 0
                  ? '0%'
                  : (r > 0
                      ? '+${(r * 100).toStringAsFixed(2)}%'
                      : '${(r * 100).toStringAsFixed(2)}%'));
          element.vol = newBean.volume ?? element.vol;
          changedSymbols.add(s);
        }
      }
    }
    if (changedSymbols.isNotEmpty) {
      // 逐项刷新，保证条目即时更新
      if (useHot) {
        final ids = topHotList
            .map((e) => e.symbol ?? '')
            .where((s) => s.isNotEmpty && changedSymbols.contains(s))
            .map(getSearchItemUpdateId)
            .toList();
        if (ids.isNotEmpty) update(ids);
      } else {
        final ids = searchResultSpotList
            .map((e) => e.symbol ?? '')
            .where((s) => s.isNotEmpty && changedSymbols.contains(s))
            .map(getSearchItemUpdateId)
            .toList();
        if (ids.isNotEmpty) update(ids);
      }
      // 同步触发容器级别更新，确保列表头/布局也能刷新（热门/搜索分别处理）
      if (useHot) {
        update([searchTopUpdate]);
      } else {
        update([searchListUpdate]);
      }
      if (MSXSpotDebug.enable && MSXSpotDebug.ws) {
        spotWsLog('[Search] updated ${changedSymbols.length} items');
      }
    }
  }

  // 缓冲消费逻辑已移除，抽屉直接处理最新批次数据以降低延迟

  void _reseedFromCurrentTickers({String? reason}) {
    if (_pageController == null) return;
    final Map<String, MSXTickerModel> seed =
        Map<String, MSXTickerModel>.from(_shared.tickersDataMapShared);
    if (seed.isNotEmpty) {
      _handleTickersDataMap(seed);
    }
  }

  // 对齐列表控制器：提供显式的 start/stop 监听能力
  void startWatchingSymbols({String? eventName}) {
    if (_pageController == null) return;

    _tickersWorker?.dispose();
    _tickersWorker = ever<Map<String, MSXTickerModel>>(
      _shared.tickersDataMapShared,
      (Map<String, MSXTickerModel> current) {
        if (_pageController?.isUserHorizontalScrolling.value == true ||
            isUserVerticalScrolling.value == true) {
          return;
        }
        if (current.isEmpty) return;
        _handleTickersDataMap(current);
      },
    );

    if (_pageController?.isUserHorizontalScrolling.value != true &&
        isUserVerticalScrolling.value != true) {
      _reseedFromCurrentTickers(reason: 'startWatchingSymbols');
    }
  }

  void stopWatchingSymbols({String? eventName}) {
    if (_tickersWorker != null) {
      _tickersWorker!.dispose();
      _tickersWorker = null;
    }
  }

  void _onScrollStateChanged(
      {required String axis, required bool isScrolling}) {
    if (!isScrolling) {
      Future.delayed(const Duration(milliseconds: 150), () {
        final bool notH =
            _pageController?.isUserHorizontalScrolling.value != true;
        final bool notV = isUserVerticalScrolling.value != true;
        if (notH && notV) {
          _reseedFromCurrentTickers(reason: '${axis}ScrollEnd');
        }
      });
    }
  }
}
