import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 单个 RWA 现货板块的列表。行情来自 Repository，排序在本地完成，价格由现货 WS 回写。
class MSXRwaSpotQuotaListController extends GetxController {
  static const String listUpdate = 'rwaSpotQuotaListUpdate';

  MSXRwaSpotQuotaListController({
    required this.tabBean,
    required this.index,
    this.pageTag,
    MSXRwaSpotQuotaRepository? repository,
    MSXRwaSpotStarRepository? starRepository,
  })  : _repository = repository ?? MSXRwaSpotQuotaRepository(),
        _stars = starRepository ?? MSXRwaSpotStarRepository();

  final MSXQuotaItemModel tabBean;
  final int index;
  final String? pageTag;
  final MSXRwaSpotQuotaRepository _repository;
  final MSXRwaSpotStarRepository _stars;
  StreamSubscription<MSXCollectEvent>? _collectSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  Worker? _tickerWorker;
  Worker? _tabIndexWorker;
  Worker? _revisionWorker;
  bool _ignoreRevision = false;

  final List<MSXSpotQuotaListModel> listData = <MSXSpotQuotaListModel>[];

  final RefreshController refreshController = RefreshController();

  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  bool isLoading = true;

  bool isRefreshing = false;

  /// 刷新失败且没有旧列表。成功后清掉，空列表显示暂无数据。
  bool loadFailed = false;

  /// 三级板块。没有子板块时列表直接使用当前 Tab。
  List<MSXQuotaItemModel> subplates = <MSXQuotaItemModel>[];

  int subplateIndex = 0;

  String plateId = '';

  Map<String, String> _openPrices = <String, String>{};

  /// 折合价前面的法币符号，和现货列表使用同一套本地设置。
  String convertCoinUnit = '\$';

  @override
  void onInit() {
    super.onInit();
    subplates = List<MSXQuotaItemModel>.from(tabBean.subplates ?? const []);
    plateId = subplates.isNotEmpty
        ? (subplates.first.id ?? tabBean.id ?? '')
        : (tabBean.id ?? '');
    convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();
    _collectSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == MSXRwaSpotStarRepository.eventPage) {
        refreshData(force: true);
      }
    });
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((_) {
      refreshData(force: true);
    });
    _watchMarket();
    refreshData();
  }

  @override
  void onClose() {
    _collectSubscription?.cancel();
    _loginSubscription?.cancel();
    _tickerWorker?.dispose();
    _tabIndexWorker?.dispose();
    _revisionWorker?.dispose();
    refreshController.dispose();
    super.onClose();
  }

  /// 重新读取当前板块行情，并沿用表头已经选中的排序。
  Future<void> refreshData(
      {bool force = false, bool notifyPeers = false}) async {
    return await MSXSentryHomePerformance.observePageData('market_rwa_spot',
        () => _sentryRefreshData(force: force, notifyPeers: notifyPeers),
        pages: {'/main/market'});
  }

  Future<void> _sentryRefreshData(
      {bool force = false, bool notifyPeers = false}) async {
    if (isRefreshing && !force) {
      return;
    }
    isRefreshing = true;
    try {
      final symbols = await _loadSymbols(force: force);
      final favorites = await _stars.symbols();
      _openPrices = _repository.openPrices;
      // 自选已经按收藏顺序或表头排序排好，再走默认权重会打乱收藏顺序。
      final sorted = tabBean.id == MSXQuotaItemIdEnum.optional.value
          ? symbols
          : sortRwaSpotQuotaList(symbols, sortType);
      _markOptional(sorted, favorites);
      loadFailed = false;
      listData
        ..clear()
        ..addAll(sorted);
      _applyCurrentTickers(rebuild: false);
      if (!isClosed) {
        refreshController.refreshCompleted();
      }
      if (notifyPeers) {
        _notifyPeers();
      }
    } catch (e, s) {
      logger.e('RWA现货行情列表刷新失败 plate=$plateId', error: e, stackTrace: s);
      if (listData.isEmpty) {
        loadFailed = true;
      }
      if (!isClosed) {
        refreshController.refreshFailed();
      }
    } finally {
      isRefreshing = false;
      isLoading = false;
      if (!isClosed) {
        update([listUpdate]);
      }
    }
  }

  /// 切换三级板块后按子板块 id 重新过滤，不再使用父板块的全部交易对。
  Future<void> selectSubplate(int index) async {
    if (index < 0 || index >= subplates.length || index == subplateIndex) {
      return;
    }
    subplateIndex = index;
    plateId = subplates[index].id ?? plateId;
    await refreshData(force: true);
  }

  /// 自选 Tab 只取本市场已收藏的交易对；其他 Tab 按板块取数。
  Future<List<MSXSpotQuotaListModel>> _loadSymbols(
      {required bool force}) async {
    if (tabBean.id != MSXQuotaItemIdEnum.optional.value) {
      return _repository.getSymbols(plateId: plateId, force: force);
    }
    final catalog = await _repository.getSymbols(
      plateId: MSXRwaSpotPlateId.all,
      force: force,
    );
    final favorites = filterCurrentTypeOptional(
      favoriteSymbols: await _stars.symbols(),
      catalog: catalog,
      symbolOf: (item) => msxRwaSpotSymbolKey(item.symbol),
    );
    if (sortType == MSXQuotaSortTypeEnum.none) {
      return favorites;
    }
    return sortRwaSpotQuotaList(favorites, sortType);
  }

  /// 添加或取消收藏。type 为 0 表示加入，1 表示移除，和现货列表一致。
  Future<void> changeOptional(String symbol, {required int type}) async {
    if (symbol.isEmpty) {
      return;
    }
    if (type == 0) {
      await _stars.add(symbol);
    } else {
      await _stars.remove(symbol);
    }
    eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
  }

  void _markOptional(
    List<MSXSpotQuotaListModel> items,
    List<String> favorites,
  ) {
    final marks = favorites.toSet();
    for (final item in items) {
      item.isOptional = marks.contains(msxRwaSpotSymbolKey(item.symbol));
    }
  }

  /// 表头切换排序后立刻重排当前列表，不再请求数据。
  void sortData(MSXQuotaSortTypeEnum type) {
    if (sortType == type || listData.isEmpty) {
      sortType = type;
      return;
    }
    sortType = type;
    final sorted = sortRwaSpotQuotaList(listData, type);
    listData
      ..clear()
      ..addAll(sorted);
    update([listUpdate]);
  }

  void _watchMarket() {
    final tag = pageTag;
    if (tag == null ||
        !Get.isRegistered<MSXRwaSpotQuotaPageController>(tag: tag)) {
      return;
    }
    final page = Get.find<MSXRwaSpotQuotaPageController>(tag: tag);
    // 行情推送很频繁，而所有板块列表都常驻内存。只有当前可见的板块才写价格、重排并重建，
    // 其余板块等切到它时再补一次，避免每次推送全部板块（数百行）一起重建造成掉帧。
    _tickerWorker = ever(page.tickers, (_) {
      if (page.currentTabIndex.value != index) {
        return;
      }
      _applyCurrentTickers();
    });
    _tabIndexWorker = ever(page.currentTabIndex, (int current) {
      if (current == index) {
        _applyCurrentTickers();
      }
    });
    _revisionWorker = ever(page.marketRevision, (_) {
      if (_ignoreRevision) {
        return;
      }
      refreshData();
    });
  }

  void _notifyPeers() {
    final tag = pageTag;
    if (tag == null ||
        !Get.isRegistered<MSXRwaSpotQuotaPageController>(tag: tag)) {
      return;
    }
    _ignoreRevision = true;
    Get.find<MSXRwaSpotQuotaPageController>(tag: tag).marketRevision.value++;
    _ignoreRevision = false;
  }

  /// 用当前 tickers 覆盖本板块的价格、涨跌幅和成交额。取消排序时保持原顺序。
  void _applyCurrentTickers({bool rebuild = true}) {
    if (isClosed || listData.isEmpty) {
      return;
    }
    final tag = pageTag;
    if (tag == null ||
        !Get.isRegistered<MSXRwaSpotQuotaPageController>(tag: tag)) {
      return;
    }
    final tickers = Get.find<MSXRwaSpotQuotaPageController>(tag: tag).tickers;
    if (tickers.isEmpty) {
      return;
    }
    var changed = false;
    for (final item in listData) {
      final ticker = tickers[msxRwaSpotSymbolKey(item.symbol)];
      if (ticker == null) {
        continue;
      }
      msxRwaSpotWriteQuote(
        item,
        close: ticker.close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        openPrice: _openPrices[msxRwaSpotSymbolKey(item.symbol)],
        convert: _repository.convertQuote(
          item.quoteCurrency ?? '',
          ticker.close ?? '0',
        ),
      );
      changed = true;
    }
    if (!changed) {
      return;
    }
    if (sortType != MSXQuotaSortTypeEnum.none) {
      final sorted = sortRwaSpotQuotaList(listData, sortType);
      listData
        ..clear()
        ..addAll(sorted);
    }
    if (rebuild && !isClosed) {
      update([listUpdate]);
    }
  }
}
