import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:get/get.dart';

/// 单个 RWA 合约二级板块的列表。行情来自 Repository，排序在本地完成，价格由合约 WS 回写。
class MSXRwaFuturesQuotaListController extends GetxController {
  static const String listUpdate = 'rwaFuturesQuotaListUpdate';

  MSXRwaFuturesQuotaListController({
    required this.tabBean,
    required this.index,
    this.pageTag,
    this.preferCachedCatalog = false,
    MSXRwaFuturesQuotaRepository? repository,
    MSXRwaFuturesStarRepository? starRepository,
  })  : _repository = repository ?? MSXRwaFuturesQuotaRepository(),
        _stars = starRepository ?? MSXRwaFuturesStarRepository();

  final MSXQuotaItemModel tabBean;
  final int index;
  final String? pageTag;
  final bool preferCachedCatalog;
  final MSXRwaFuturesQuotaRepository _repository;
  final MSXRwaFuturesStarRepository _stars;
  StreamSubscription<MSXCollectEvent>? _collectSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  Worker? _tickerWorker;
  Worker? _tabIndexWorker;
  Worker? _revisionWorker;
  bool _ignoreRevision = false;

  final List<MSXQuotaItemModel> subplates = <MSXQuotaItemModel>[];

  MSXQuotaItemModel? currentSubplate;

  final List<MSXFuturesQuotaListBean> listData = <MSXFuturesQuotaListBean>[];

  int _refreshGeneration = 0;

  MSXQuotaSortTypeEnum sortType = MSXQuotaSortTypeEnum.none;

  bool isLoading = true;

  bool isRefreshing = false;

  /// 刷新失败且没有旧列表。成功后清掉，空列表显示暂无数据。
  bool loadFailed = false;

  /// 折合价前面的法币符号，和合约列表使用同一套本地设置。
  String convertCoinUnit = '\$';

  @override
  void onInit() {
    super.onInit();
    subplates.addAll(tabBean.subplates ?? const <MSXQuotaItemModel>[]);
    currentSubplate = subplates.isEmpty ? null : subplates.first;
    convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();
    _collectSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == MSXRwaFuturesStarRepository.eventPage) {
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
    _refreshGeneration++; // 已关闭列表的异步结果不得发布或访问刷新资源。
    super.onClose();
  }

  /// 重新读取当前板块行情，只有最新且仍存活的列表请求可以发布结果。
  /// 区分成功、失败与取消；业务 Controller 不持有 Widget 的刷新资源。
  Future<MSXRwaFuturesRefreshResult> refreshData({
    bool force = false,
    bool notifyPeers = false,
  }) async {
    return await MSXSentryHomePerformance.observePageData('market_rwa_futures',
        () => _sentryRefreshData(force: force, notifyPeers: notifyPeers),
        pages: {'/main/market'});
  }

  Future<MSXRwaFuturesRefreshResult> _sentryRefreshData({
    bool force = false,
    bool notifyPeers = false,
  }) async {
    if (isClosed || (isRefreshing && !force)) {
      return MSXRwaFuturesRefreshResult.cancelled;
    }
    final generation = ++_refreshGeneration;
    isRefreshing = true;
    try {
      final symbols = await _loadSymbols(force: force);
      if (isClosed || generation != _refreshGeneration) {
        return MSXRwaFuturesRefreshResult.cancelled;
      }
      // 公共列表不等待私有收藏接口；自选仍等收藏目录，保持用户数据边界。
      final optional = tabBean.id == MSXQuotaItemIdEnum.optional.value;
      final favorites = optional
          ? symbols.map((row) => row.symbol ?? '').toList()
          : const <String>[];
      // 自选已经按收藏顺序或表头排序排好，再走默认序号会打乱收藏顺序。
      final sorted = tabBean.id == MSXQuotaItemIdEnum.optional.value
          ? symbols
          : sortRwaFuturesQuotaList(symbols, sortType);
      _markOptional(sorted, favorites);
      loadFailed = false;
      listData
        ..clear()
        ..addAll(sorted);
      _applyCurrentTickers(rebuild: false);
      if (!optional) unawaited(_loadFavoriteFlags(generation));
      if (notifyPeers) {
        _notifyPeers();
      }
      return MSXRwaFuturesRefreshResult.success;
    } catch (e, s) {
      if (isClosed || generation != _refreshGeneration) {
        return MSXRwaFuturesRefreshResult.cancelled;
      }
      logger.e('RWA合约行情列表刷新失败 plate=$_plateId', error: e, stackTrace: s);
      if (listData.isEmpty) {
        loadFailed = true;
      }
      return MSXRwaFuturesRefreshResult.failure;
    } finally {
      // 新请求已接管状态或列表已关闭时，旧请求不能结束新请求的加载状态。
      if (!isClosed && generation == _refreshGeneration) {
        isRefreshing = false;
        isLoading = false;
        update([listUpdate]);
      }
    }
  }

  /// 收藏只补行内状态；旧请求、退出登录后的旧结果和关闭的列表均不能回写。
  Future<void> _loadFavoriteFlags(int generation) async {
    try {
      final favorites = await _stars.symbols();
      if (isClosed || generation != _refreshGeneration) return;
      _markOptional(listData, favorites);
      update([listUpdate]);
    } catch (error, stack) {
      logger.e('RWA合约收藏状态加载失败', error: error, stackTrace: stack);
    }
  }

  /// 自选 Tab 只取本市场已收藏的合约；其他 Tab 按当前板块取数。
  Future<List<MSXFuturesQuotaListBean>> _loadSymbols({
    required bool force,
  }) async {
    if (tabBean.id != MSXQuotaItemIdEnum.optional.value) {
      if (preferCachedCatalog && !force) {
        final cached = _repository.peekSymbols(plateId: _plateId);
        if (cached != null) return cached;
      }
      return _repository.getSymbols(plateId: _plateId, force: force);
    }
    final cached = preferCachedCatalog && !force
        ? _repository.peekSymbols(plateId: msxRwaFuturesAllPlateId) : null;
    final catalog = cached ?? await _repository.getSymbols(
      plateId: msxRwaFuturesAllPlateId,
      force: force,
    );
    final favorites = filterCurrentTypeOptional(
      favoriteSymbols: await _stars.symbols(),
      catalog: catalog,
      symbolOf: (item) => msxRwaFuturesSymbolKey(item.symbol),
    );
    if (sortType == MSXQuotaSortTypeEnum.none) {
      return favorites;
    }
    return sortRwaFuturesQuotaList(favorites, sortType);
  }

  /// 切换三级板块后按新板块重新取数。
  Future<void> selectSubplate(MSXQuotaItemModel plate) async {
    if (currentSubplate?.id == plate.id) {
      return;
    }
    currentSubplate = plate;
    await refreshData(force: true);
  }

  /// 添加或取消收藏。type 为 0 表示加入，1 表示移除。成功后才通知其他列表。
  Future<bool> changeOptional(String symbol, {required int type}) async {
    if (symbol.isEmpty) {
      return false;
    }
    try {
      if (type == 0) {
        await _stars.add(symbol);
      } else {
        await _stars.remove(symbol);
      }
      eventBus
          .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
      return true;
    } catch (e, s) {
      logger.e('RWA合约收藏变更失败 symbol=$symbol type=$type',
          error: e, stackTrace: s);
      return false;
    }
  }

  void _markOptional(
    List<MSXFuturesQuotaListBean> items,
    List<String> favorites,
  ) {
    final marks = favorites.toSet();
    for (final item in items) {
      item.isOptional = marks.contains(msxRwaFuturesSymbolKey(item.symbol));
    }
  }

  /// 表头切换排序后立刻重排当前列表，不再请求数据。
  void sortData(MSXQuotaSortTypeEnum type) {
    if (sortType == type || listData.isEmpty) {
      sortType = type;
      return;
    }
    sortType = type;
    final sorted = sortRwaFuturesQuotaList(listData, type);
    listData
      ..clear()
      ..addAll(sorted);
    update([listUpdate]);
  }

  String get _plateId => currentSubplate?.id ?? tabBean.id ?? '';

  void _watchMarket() {
    final tag = pageTag;
    if (tag == null ||
        !Get.isRegistered<MSXRwaFuturesQuotaPageController>(tag: tag)) {
      return;
    }
    final page = Get.find<MSXRwaFuturesQuotaPageController>(tag: tag);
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
        !Get.isRegistered<MSXRwaFuturesQuotaPageController>(tag: tag)) {
      return;
    }
    _ignoreRevision = true;
    Get.find<MSXRwaFuturesQuotaPageController>(tag: tag).marketRevision.value++;
    _ignoreRevision = false;
  }

  /// 用当前 tickers 覆盖本板块的价格、涨跌幅和成交额。取消排序时保持原顺序。
  void _applyCurrentTickers({bool rebuild = true}) {
    if (isClosed || listData.isEmpty) {
      return;
    }
    final tag = pageTag;
    if (tag == null ||
        !Get.isRegistered<MSXRwaFuturesQuotaPageController>(tag: tag)) {
      return;
    }
    final tickers =
        Get.find<MSXRwaFuturesQuotaPageController>(tag: tag).tickers;
    if (tickers.isEmpty) {
      return;
    }
    var changed = false;
    for (final item in listData) {
      final ticker = tickers[msxRwaFuturesSymbolKey(item.symbol)];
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
            : _repository.convertQuote(item.quoteCurrency ?? '', close),
      );
      changed = true;
    }
    if (!changed) {
      return;
    }
    if (sortType != MSXQuotaSortTypeEnum.none) {
      final sorted = sortRwaFuturesQuotaList(listData, sortType);
      listData
        ..clear()
        ..addAll(sorted);
    }
    if (rebuild && !isClosed) {
      update([listUpdate]);
    }
  }
}
