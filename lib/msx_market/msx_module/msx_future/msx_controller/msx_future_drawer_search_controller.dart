import 'dart:async';
import 'dart:convert';
import 'package:dartx/dartx.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_shared_future_tickers_map.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


enum MSXDrawerSearchContentType { empty, history, list }

class MSXFutureDrawerSearchController extends GetxController {
  /// UI刷新标记
  static const String contentTypeChange = 'contentTypeChange';
  static const String searchListUpdate = 'searchListUpdate';
  String getSearchItemUpdateId(String symbol) => 'searchItemUpdate_$symbol';

  /// 初始化参数
  final String? fromPageName;
  final MSXKlineMarketType coinType;

  MSXFutureDrawerSearchController({
    required this.fromPageName,
    required this.coinType,
    MSXFuturesQuotaRepo? quotaRepository,
  }) : _quotaRepository = quotaRepository ?? MSXFuturesQuotaRepo();

  /// 页面展示内容
  /// empty：没有搜索结果、没有搜索历史
  /// history：没有搜索结果、有搜索历史
  /// list：有搜索结果
  MSXDrawerSearchContentType pageContentType = MSXDrawerSearchContentType.empty;

  /// 页面滚动监听
  MSXFutureQuotaPageController? _pageController;
  // ignore: unused_field
  Worker? _tickersWorker;
  // ignore: unused_field
  Worker? _hScrollWorker;
  final RxBool isUserVerticalScrolling = false.obs;

  /// 搜索关键字
  final RxString keyword = ''.obs;
  Worker? _debounceWorker;
  void setKeyword(String text) {
    keyword.value = text;
  }

  /// 搜索标记及结果数据
  bool isResultLoading = false;
  final List<MSXFuturesQuotaListBean> filterData = [];

  /// 搜索的历史数据
  late List<MSXFuturesSymbolModel> historyData = [];
  String get _searchHistoryKey {
    return coinType.isUBased ? kFuturesDrawerSearchHistoryDataUBased : kFuturesDrawerSearchHistoryDataCBased;
  }

  /// 数据源
  final List<MSXFuturesQuotaListBean> _allList = [];
  bool _allLoaded = false;

  /// ws内存数据共享
  late MSXSharedFutureTickersMap _shared;

  /// 数据请求
  final MSXFuturesQuotaRepo _quotaRepository;
  final _marketConfigRepository = MSXFuturesMarketConfigRepository();
  // final _localDataStore = LocalDataStore();

  StreamSubscription<MSXCollectEvent>? _collectEventSubscription;

  @override
  void onInit() {
    super.onInit();
    _shared = Get.isRegistered<MSXSharedFutureTickersMap>()
        ? Get.find<MSXSharedFutureTickersMap>()
        : Get.put(MSXSharedFutureTickersMap(), permanent: true);

    _setupPageControllerListener();

    _debounceWorker = debounce<String>(keyword, (val) {
      _doSearch(val);
    }, time: const Duration(milliseconds: 250));

    Future(() async {
      await Future.wait([
        _loadAllList(),
        _fetchHistoryData(),
      ]);
      // 建立WS监听（全量），并立即补一次种子数据
      startWatchingSymbols(eventName: 'onInit');
      _reseedFromCurrentTickers(reason: 'init');
    });

    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'futureList' || event.page == 'drawer') {
        final ids = <String>[searchListUpdate];
        ids.addAll(filterData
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

  /// 加载搜索历史数据（搜索历史数据存本地）
  Future<void> _fetchHistoryData() async {


    final value = MSXMMKVUtil.getStringList(_searchHistoryKey);
    final List<MSXFuturesSymbolModel> data = [];
    if (value is List<String>) {
      for (var element in value) {
        List<Object?> decodedList = jsonDecode(element);
        final infoItem = MSXFuturesSymbolModel.decode(decodedList);
        var isDisplay = _marketConfigRepository.getFuturesMarketConfig(
            symbol: infoItem.symbol,
            isUFutures: coinType.isUBased
        )?.isDisplay ?? true;
        if (isDisplay) {
          data.add(infoItem);
        }
      }
    }
    if (data.length > 9) {
      historyData = data.sublist(0, 9);
    } else {
      historyData = data;
    }
    _updatePageContentType();

  }

  /// 删除历史数据
  void deleteHistoryData() {
    historyData.clear();
    // _localDataStore.remove(_searchHistoryKey);
    MSXMMKVUtil.remove(_searchHistoryKey);
    _updatePageContentType();
  }

  /// 增加搜索历史数据
  void insertHistoryData(MSXFuturesSymbolModel symbolModel) {
    int index = historyData.indexWhere((element) {
      return element.symbol == symbolModel.symbol;
    });
    if (index == -1) {
      historyData.insert(0, symbolModel);
    } else {
      historyData[index] = symbolModel;
    }

    if (historyData.length > 9) {
      final list = historyData.sublist(0, 9);
      historyData = list;
    }
    List<String> data = [];
    for (var element in historyData) {
      final encode = element.encode();
      final jsonString = jsonEncode(encode);
      data.add(jsonString);
    }

    MSXMMKVUtil.setStringList(_searchHistoryKey, data);
  }

  /// 搜索行收藏。成功后同步当前结果，并通知板块列表刷新星标。
  Future<void> toggleFavorite({
    required BuildContext context,
    required MSXFuturesQuotaListBean bean,
  }) async {
    final symbol = bean.symbol ?? '';
    if (symbol.isEmpty) {
      return;
    }
    final adding = bean.isOptional != true;
    final successText = adding
        ? context.l10n().collect_success
        : context.l10n().cancel_collect_success;

    Future<void> apply() async {
      try {
        await _quotaRepository.setOptional(
          symbol,
          type: adding ? 0 : 1,
          marketType: coinType,
          contractType: bean.contractType,
          cnName: bean.cnName,
          enName: bean.enName,
        );
      } catch (error, stackTrace) {
        futureError(
          '[Search] 搜索结果收藏失败 symbol=$symbol',
          error: error,
          stackTrace: stackTrace,
        );
        return;
      }
      if (isClosed) {
        return;
      }
      _markOptional(symbol, adding);
      XCMToast.success(successText);
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      eventBus.fire(MSXCollectEvent(page: 'drawer'));
      update([
        searchListUpdate,
        getSearchItemUpdateId(symbol),
      ]);
    }

    // 已登录先确认合约已开通；未登录仍写本地自选，和板块列表一致。
    if (MSXUserInfoManager().isLogin()) {
      doNextIfFuturesOpened(
        context,
        copyTradeType: MSXCopyTradeType.futures,
        doNext: () {
          apply();
        },
      );
      return;
    }
    await apply();
  }

  void _markOptional(String symbol, bool value) {
    for (final item in _allList) {
      if (item.symbol == symbol) {
        item.isOptional = value;
      }
    }
    for (final item in filterData) {
      if (item.symbol == symbol) {
        item.isOptional = value;
      }
    }
  }

  /// 搜索
  Future<void> _doSearch(String text) async {
    isResultLoading = text.isNotEmpty;
    update([searchListUpdate]);
    MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
      'page_name': fromPageName ?? '',
      'search_keyword': text,
    });
    if (text.isNotEmpty) {
      if (!_allLoaded) {
        await _loadAllList();
      }
      final filtered = _filterAllByKeyword(text);
      filterData
        ..clear()
        ..addAll(filtered);
      _reseedFromCurrentTickers(reason: 'search');
    } else {
      filterData.clear();
    }
    _updatePageContentType();
  }

  /// 字符串匹配结果
  List<MSXFuturesQuotaListBean> _filterAllByKeyword(String text) {
    final kw = text.toLowerCase();
    final matched = _allList.where((e) {
      final symbol = (e.symbol ?? '')
          .replaceAll("_", "")
          .toLowerCase();
      return symbol.contains(kw);
    }).toList();
    return matched;
  }

  /// 统一更新页面显示页面内容
  void _updatePageContentType() {
    pageContentType = MSXDrawerSearchContentType.empty;
    if (filterData.isNotEmpty) {
      pageContentType = MSXDrawerSearchContentType.list;
      MSXEventsTrackUtil.track(MSXSearchEvent.searchResult.name, properties: {
        'page_name': fromPageName ?? '',
        'search_keyword': keyword.value,
      });
    } else if (historyData.isNotEmpty) {
      pageContentType = MSXDrawerSearchContentType.history;
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': fromPageName ?? '',
        'search_keyword': keyword.value,
      });
    } else {
      pageContentType = MSXDrawerSearchContentType.empty;
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': fromPageName ?? '',
        'search_keyword': keyword.value,
      });
    }
    update([contentTypeChange]);
  }


  Future<void> _loadAllList() async {
    if (_allLoaded) return;
    try {
      final tabBean =
      MSXQuotaItemModel(name: 'All', id: MSXQuotaItemIdEnum.all.value);
      final pair = await _quotaRepository.obtainTypeSymbolList(
        quotaBean: tabBean,
        uFutures: coinType.isUBased,
        isOptional: false,
        currentIndex: 0,
      );
      final baseList = pair.second;

      final tickerData = await _quotaRepository.obtainTabSymbolTickers(
        tabList: baseList.toList(),
        typeApi: coinType.futuresMarketKey(),
        isOptional: false,
      );

      _allList
        ..clear()
        ..addAll(tickerData);
      _allLoaded = true;
    } catch (e, s) {
      futureError('[Search] _loadAllFutureList failed', error: e, stackTrace: s);
    }
  }

  void _setupPageControllerListener() {
    try {
      // 仅绑定抽屉页面实例，避免误连主页面导致状态串扰
      if (Get.isRegistered<MSXFutureQuotaPageController>(tag: 'drawer')) {
        _pageController = Get.find<MSXFutureQuotaPageController>(tag: 'drawer');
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

  void _reseedFromCurrentTickers({String? reason}) {
    if (_pageController == null) return;
    final Map<String, MSXTickerModel> seed =
    Map<String, MSXTickerModel>.from(_shared.tickersDataMapShared);
    if (seed.isNotEmpty) {
      _handleTickersDataMap(seed);
    }
  }

  Future<void> _handleTickersDataMap(Map<String, MSXTickerModel> dataMap) async {
    if (dataMap.isEmpty) return;
    final List<String> changedSymbols = [];
    if (filterData.isEmpty) return;
    for (int i = 0; i < filterData.length; i++) {
      final element = filterData[i];
      final s = element.symbol ?? '';
      final newBean = dataMap[s];
      if (newBean != null) {
        final int precision = _marketConfigRepository
            .getFuturesMarketConfig(symbol: s, isUFutures: coinType.isUBased)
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
    if (changedSymbols.isNotEmpty) {
      // 逐项刷新，保证条目即时更新
      final ids = filterData
          .map((e) => e.symbol ?? '')
          .where((s) => s.isNotEmpty && changedSymbols.contains(s))
          .map(getSearchItemUpdateId)
          .toList();
      if (ids.isNotEmpty) update(ids);
      // 同步触发容器级别更新，确保列表头/布局也能刷新（热门/搜索分别处理）
      update([searchListUpdate]);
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
}