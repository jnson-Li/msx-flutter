import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_newest_extension.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_shared_spot_tickers_map.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:decimal/decimal.dart';
import 'package:worker_manager/worker_manager.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';

/// 现货行情列表Controller - 监听页面Controller的WebSocket数据
class MSXSpotQuotaListController extends GetxController {
  static const String quotaListUpdate = 'quotaListUpdate';
  static const String quotaItemUpdate = 'quotaItemUpdate'; // 单个条目更新

  /// 构造函数参数
  final MSXQuotaItemModel tabBean;
  final MSXBizType bizType;
  final bool isPopup;
  final int index;

  /// 页面Controller的tag（用于定位对应的 MSXSpotQuotaPageController）
  final String? pageControllerTag;

  /// [quotaRepository] 只给测试注入。为空时仍请求真实现货行情。
  /// [newestServerTime] 只给测试注入最新上线的服务器时间。为空时仍请求现货时间接口。
  MSXSpotQuotaListController({
    required this.tabBean,
    required this.index,
    this.bizType = MSXBizType.spot,
    this.isPopup = false,
    this.pageControllerTag,
    MSXQuotaRepo? quotaRepository,
    this.newestServerTime,
  }) : _quotaRepositoryOverride = quotaRepository;

  final MSXQuotaRepo? _quotaRepositoryOverride;
  final Future<int?> Function()? newestServerTime;

  /// modules相关
  final RxList<MSXQuotaItemModel> subplates = <MSXQuotaItemModel>[].obs;
  Rx<MSXQuotaItemModel>? currentSubplate;

  /// 数据源（使用普通List，由显式的 update(id) 控制刷新）
  final List<MSXSpotQuotaListModel> listData = <MSXSpotQuotaListModel>[];

  /// 集合竞价（普通List）
  final List<MSXSpotQuotaListModel> listingListData = <MSXSpotQuotaListModel>[];

  /// 即将上线数据（普通List）
  final List<MSXSpotQuotaListModel> upcomingListData = <MSXSpotQuotaListModel>[];

  /// 保存初始顺序的数据
  List<MSXSpotQuotaListModel> _originalOrderData = [];

  /// 状态管理
  RxBool isLoading = true.obs;
  final RxBool isRefreshing = false.obs;

  /// 刷新序号。每次刷新领一个，只有最新一次的结果会写入列表和刷新状态。
  int _refreshSeq = 0;

  /// 最近一次刷新失败，且当前没有可展示的条目。
  bool loadFailed = false;

  /// 排序方式
  final Rx<MSXQuotaSortTypeEnum> sortType = MSXQuotaSortTypeEnum.none.obs;

  /// 当前折合币种单位
  final Rxn<String> convertCoinUnit = Rxn<String>();

  /// 自选列表相关（普通变量）
  bool isOptionalEmpty = false;
  final List<String> addToOptionalSymbolList = <String>[];
  int? onLongPressedIndex;
  int? onLongPressedUpcomingIndex;
  int? onLongPressedListingIndex;

  /// 列表纵向滚动状态（由UI层设置）
  final RxBool isUserVerticalScrolling = false.obs;

  /// Repository
  late MSXQuotaRepo _quotaRepository;
  late RefreshController refreshController;

  /// 页面Controller引用 - 用于监听WebSocket数据
  MSXSpotQuotaPageController? _pageController;

  /// WebSocket数据监听Worker - 可以通过dispose()取消监听（监听全局tickersDataMap）
  Worker? _tickersWorker;

  /// 当前列表关注的symbols集合（随subplates切换而变化）
  final Rx<Set<String>> _watchedSymbols = Rx<Set<String>>({});

  /// 滚动与可见性便捷状态
  bool get _isHorizontalScrolling =>
      _pageController?.isUserHorizontalScrolling.value == true;
  bool get _isVerticalScrolling => isUserVerticalScrolling.value == true;
  bool get _isScrolling => _isHorizontalScrolling || _isVerticalScrolling;
  bool get _isActive => isActivePage.value == true;

  /// 监听横向滑动状态变化的Worker
  // ignore: unused_field
  Worker? _userHorizontalScrollingWorker;

  /// 监听纵向滚动状态变化的Worker
  // ignore: unused_field
  Worker? _userVerticalScrollingWorker;

  /// 监听是否为当前页面的Worker
  Worker? _activePageWorker;

  /// 监听法币单位改变的Worker
  Worker? _convertCoinUnitWorker;

  Worker? _subplatesWorker;

  /// 是否为当前页面
  final RxBool isActivePage = true.obs;

  /// WS 高频数据缓冲：
  /// - 使用 Map(symbol -> MSXTickerModel) 作为“覆盖式”缓冲，短时间内同一 symbol 多次更新仅保留最后一次
  /// - 配合同步消费标志，确保一次仅有一个消费者批量处理，降低 UI 抖动与开销
  final Map<String, MSXTickerModel> _wsPendingTickersBuffer =
      <String, MSXTickerModel>{};
  bool _isConsumingWsBuffer = false;

  /// WS 调试日志开关
  bool _shouldLogWsDebug() => false;

  /// 事件监听
  StreamSubscription<MSXQuotaEvent>? _quotaEventSubscription;
  StreamSubscription<MSXCollectEvent>? _collectEventSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _userLoginStatusEventSubscription;

  late MSXSharedSpotTickersMap _shared;

  /// 统一触发全量列表UI刷新的方法，附带诊断日志
  void triggerQuotaListUpdate({String reason = ''}) {
    final bool isHorizScrolling =
        _pageController?.isUserHorizontalScrolling.value == true;
    final bool isVertScrolling = isUserVerticalScrolling.value == true;
    final bool isActive = isActivePage.value == true;
    if (!isActive || isHorizScrolling || isVertScrolling) {
      if (!isActive) {
        spotLog('[SpotQuotaList] UI 全量刷新跳过 [${tabBean.name}] 非当前页面',
            tag: 'SpotUI');
      } else {
        spotLog('[SpotQuotaList] UI 全量刷新跳过 [${tabBean.name}] 滚动中',
            tag: 'SpotUI');
      }
      return;
    } else {
      spotLog(
          '[SpotQuotaList] UI 全量刷新触发 [${tabBean.name}]'
          ' 原因: $reason'
          ' | 横向滚动: $isHorizScrolling'
          ' | 纵向滚动: $isVertScrolling'
          ' | 当前页面: $isActive'
          ' | 加载中: ${isLoading.value}'
          ' | 刷新中: ${isRefreshing.value}'
          ' | 列表长度: ${listData.length}',
          tag: 'SpotUI');
    }
    update([quotaListUpdate]);
  }

  /// 生成单个条目的唯一更新ID
  String getQuotaItemUpdateId(String symbol) {
    return 'quotaItemUpdate_${bizType.name}_${tabBean.id}_$symbol';
  }

  /// 统一币对匹配格式，兼容接口返回大小写或分隔符差异，避免 WS 数据
  /// 已收到但无法映射到当前列表行。
  String normalizeSpotSymbol(String? symbol) {
    return normalizeSpotSymbolValue(symbol);
  }

  /// 根据币对生成列表行的局部刷新 ID，供 WS 行情更新后通知对应条目。
  List<String> getQuotaItemUpdateIds(Iterable<String?> symbols) {
    return symbols
        .where((symbol) => symbol != null && symbol.isNotEmpty)
        .cast<String>()
        .map(getQuotaItemUpdateId)
        .toList();
  }

  /// 是否是新上线tab
  bool isNewestTab() {
    return tabBean.id == MSXQuotaItemIdEnum.newest.value;
  }

  @override
  void onInit() {
    super.onInit();
    _initSubplates();
    _initRepositories();
    _setupEventListeners();
    _setupPageControllerListener();
    _loadInitialData();
  }

  @override
  void onClose() {
    _cleanupResources();
    super.onClose();
  }

  void _initRepositories() {
    _quotaRepository = _quotaRepositoryOverride ?? MSXQuotaRepo();
    refreshController = RefreshController();
    _shared = Get.isRegistered<MSXSharedSpotTickersMap>()
        ? Get.find<MSXSharedSpotTickersMap>()
        : Get.put(MSXSharedSpotTickersMap(), permanent: true);
  }

  /// 设置页面Controller监听
  void _setupPageControllerListener() {
    try {
      // 优先按页面传入的 tag 绑定对应的页面控制器
      if (pageControllerTag != null &&
          Get.isRegistered<MSXSpotQuotaPageController>(tag: pageControllerTag)) {
        _pageController =
            Get.find<MSXSpotQuotaPageController>(tag: pageControllerTag);
      } else {
        _pageController = null;
        spotError('[SpotQuotaList] [${tabBean.name}] 无法找到页面Controller');
        return;
      }
      spotLog('[SpotQuotaList] [${tabBean.name}] 成功找到页面Controller');

      // 初始化当前页状态
      try {
        final bool initialActive =
            (_pageController?.currentTabIndex.value ?? -1) == index;
        isActivePage.value = initialActive;
        spotLog(
            '[SpotQuotaList] [${tabBean.name}] 初始是否当前页面: $initialActive (index: $index, current: ${_pageController?.currentTabIndex.value})');
      } catch (_) {}

      // 监听页面切换，非当前页不刷新列表
      _activePageWorker = ever<int>(
        _pageController!.currentTabIndex,
        (int currentIdx) {
          final bool nowActive = currentIdx == index;
          final bool beforeActive = isActivePage.value;
          isActivePage.value = nowActive;
          spotLog(
              '[SpotQuotaList] 页面激活状态 [${tabBean.name}] 当前索引:$currentIdx, 我的索引:$index, 是否当前页:$nowActive');
          if (!nowActive) {
            // 离开当前页，停止WS监听节省资源
            stopWatchingSymbols(eventName: 'becameInactive');
          } else if (!beforeActive && nowActive) {
            // 回到当前页：重建监听并同步一次数据，确保滑动 Tab 后能立即恢复实时更新
            Future.microtask(() {
              startWatchingSymbols(eventName: 'becameActive');
            });
            Future.delayed(const Duration(milliseconds: 150), () {
              _reseedFromCurrentTickers(reason: 'becameActive');
              triggerQuotaListUpdate(reason: '切为当前页，补发UI刷新');
            });
            // 若首次进入该页或当前列表为空，立即按当前子板块拉取一次数据，避免需下拉或点击子板块才触发
            Future.microtask(() {
              if (listData.isEmpty) {
                refreshData(forceRefresh: true);
              }
            });
          }
        },
      );
      // 监听横向滑动状态，当结束且存在积压更新时，触发一次全量更新
      _userHorizontalScrollingWorker = ever<bool>(
        _pageController!.isUserHorizontalScrolling,
        (bool isScrolling) => _onScrollStateChanged(
          isScrolling: isScrolling,
          axis: 'horizontal',
        ),
      );
      // 监听纵向滚动状态，当结束且存在积压更新时，触发一次全量更新
      _userVerticalScrollingWorker = ever<bool>(
        isUserVerticalScrolling,
        (bool isScrolling) => _onScrollStateChanged(
          isScrolling: isScrolling,
          axis: 'vertical',
        ),
      );

      _convertCoinUnitWorker = ever<String>(
        _pageController!.convertCoinUnit,
        (String currency) {
          spotApiLog('[SpotQuotaList] 法币单位改变 list 刷新数据');
          refreshData(forceRefresh: false);
        },
      );

      _subplatesWorker = ever<List<MSXQuotaItemModel>>(
        _pageController!.tabs,
        (List<MSXQuotaItemModel> subplates) {
          for (var element in subplates) {
            if (element.id == tabBean.id) {
              tabBean.subplates = element.subplates;
              _initSubplates();
            }
          }
        },
      );
    } catch (e) {
      spotError('[SpotQuotaList] [${tabBean.name}] 无法找到页面Controller', error: e);
    }
  }

  /// 开始监听特定symbols的WebSocket数据
  void startWatchingSymbols({String? eventName}) {
    spotWsLog('[SpotQuotaList] WS监听启用 [${tabBean.name}] - 事件: $eventName');

    if (_isActive == false) {
      spotWsLog('[SpotQuotaList] [${tabBean.name}] 非当前页面，跳过建立WS监听');
      return;
    }

    if (_pageController == null) {
      spotError(
          '[SpotQuotaList] [${tabBean.name}] 创建监听失败 - pageController: null');
      return;
    }

    // 刷新关注集合
    final Set<String> currentSymbols = listData
        .map((e) => normalizeSpotSymbol(e.symbol))
        .where((s) => s.isNotEmpty)
        .toSet();
    _watchedSymbols.value = currentSymbols;
    spotWsLog(
        '[SpotQuotaList] [${tabBean.name}] 关注symbols: ${currentSymbols.take(5).join(', ')}${currentSymbols.length > 5 ? '...' : ''} (共${currentSymbols.length}个)');
    if (currentSymbols.isEmpty) return;

    // 重建监听
    _tickersWorker?.dispose();
    _tickersWorker = ever<Map<String, MSXTickerModel>>(
      _shared.tickersDataMapShared,
      (Map<String, MSXTickerModel> _) {
        // 滚动或不可见时，不处理/不缓冲数据
        if (!_isActive || _isScrolling) {
          if (_shouldLogWsDebug()) {
            spotWsLog(
                '[SpotQuotaList] WS回调跳过 [${tabBean.name}] active: $_isActive, hScroll: $_isHorizontalScrolling, vScroll: $_isVerticalScrolling');
          }
          return;
        }

        if (_watchedSymbols.value.isEmpty) return;
        if (_shouldLogWsDebug()) {
          final int watchedCount = _watchedSymbols.value.length;
          final List<String> sampleWatched =
              _watchedSymbols.value.take(5).toList();
          final int totalTickers = _shared.tickersDataMapShared.length;
          spotWsLog(
              '[SpotQuotaList] WS匹配 [${tabBean.name}] 监听symbols: $watchedCount 示例: ${sampleWatched.join(', ')} | 全部tickers: $totalTickers');
        }
        final Map<String, MSXTickerModel> data = {};
        for (final symbol in _watchedSymbols.value) {
          final t = _shared.tickersDataMapShared[symbol];
          if (t != null) data[symbol] = t;
        }
        if (_shouldLogWsDebug()) {
          final int matched = data.length;
          final int watched = _watchedSymbols.value.length;
          final Set<String> unmatched =
              _watchedSymbols.value.difference(data.keys.toSet());
          final List<String> sampleUnmatched = unmatched.take(5).toList();
          spotWsLog(
              '[SpotQuotaList] WS匹配结果 [${tabBean.name}] 匹配: $matched/$watched${sampleUnmatched.isNotEmpty ? ' | 未匹配示例: ${sampleUnmatched.join(', ')}' : ''}');
        }
        spotWsLog(
            '[SpotQuotaList] WS匹配结果 [${tabBean.name}] data: ${data.length} this: ${identityHashCode(this)}');
        if (data.isNotEmpty) {
          _wsPendingTickersBuffer.addAll(data);
          _scheduleConsumeWsBuffer();
        }
      },
    );
    spotWsLog('[SpotQuotaList] [${tabBean.name}] 已建立 tickersDataMap 监听');

    // 首次同步：若当前在滚动或不可见，则不做种子同步，等滚动停止后再同步最新数据
    if (!_isScrolling && _isActive) {
      _reseedFromCurrentTickers(reason: 'startWatchingSymbols');
    }
  }

  /// 停止WebSocket监听 - 使用Worker.dispose()方式
  void stopWatchingSymbols({String? eventName}) {
    spotWsLog('[SpotQuotaList] WS监听停止 [${tabBean.name}] - event: $eventName');
    if (_tickersWorker != null) {
      _tickersWorker!.dispose();
      _tickersWorker = null;
    }
    _watchedSymbols.value = {};
  }

  /// 从当前 tickersDataMap 同步一次全量最新值并处理（不使用缓冲，直接处理）
  void _reseedFromCurrentTickers({String? reason}) async {
    if (_pageController == null) {
      triggerQuotaListUpdate(reason: 'reseed(noPageController)');
      return;
    }
    if (_watchedSymbols.value.isEmpty) {
      triggerQuotaListUpdate(reason: 'reseed(noWatchedSymbols)');
      return;
    }
    final Map<String, MSXTickerModel> seed = {};
    for (final String symbol in _watchedSymbols.value) {
      final MSXTickerModel? ticker = _shared.tickersDataMapShared[symbol];
      if (ticker != null) seed[symbol] = ticker;
    }
    if (_shouldLogWsDebug()) {
      spotWsLog(
          '[SpotQuotaList] reseed tickers [${tabBean.name}] items: ${seed.length}, reason: $reason');
    }
    if (seed.isNotEmpty) {
      await _handleTickersDataMap(seed);
    } else {
      // 即便没有新数据，也进行一次全量UI刷新
      triggerQuotaListUpdate(reason: 'reseed(emptySeed)');
    }
  }

  /// 统一处理滚动状态变化（横向/纵向复用）：
  /// 仅在滚动结束且为当前页时触发一次全量更新，不引入数据缓冲逻辑
  void _onScrollStateChanged(
      {required bool isScrolling, required String axis}) {
    String axisName = axis == 'horizontal' ? '横向' : '纵向';
    spotLog(
        '[SpotQuotaList] 滚动监听 [${tabBean.name}] axis: $axisName, isScrolling: $isScrolling, isActive: $_isActive',
        tag: 'SpotUI');

    if (isScrolling) {
      // 开始滚动：若为当前页可按需确保监听已建立
      if (_isActive && _tickersWorker == null) {
        startWatchingSymbols(eventName: '$axisName ScrollStart');
      }
      return;
    }

    // 滚动结束：仅当两个方向都不在滚动且为当前页时，直接进行一次全量同步（不使用缓冲）
    Future.delayed(const Duration(milliseconds: 150), () {
      final bool notH =
          _pageController?.isUserHorizontalScrolling.value != true;
      final bool notV = isUserVerticalScrolling.value != true;
      if (notH && notV && _isActive) {
        _reseedFromCurrentTickers(reason: '${axis}ScrollEnd');
      }
    });
  }

  /// 设置事件监听
  void _setupEventListeners() {
    // 监听行情事件
    _quotaEventSubscription = eventBus.on<MSXQuotaEvent>().listen((event) {
      spotApiLog('[SpotQuotaList] _quotaEventSubscription 行情事件监听 刷新数据');
      refreshData(forceRefresh: true);
    });

    // 监听收藏事件
    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'spotList') {
        _handleCollectEvent();
      }
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value && isPopup) {
        spotApiLog('[SpotQuotaList] _collectEventSubscription 收藏事件监听 刷新数据');
        refreshData(forceRefresh: true);
      }
    });

    /// 用户登录状态
    _userLoginStatusEventSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      refreshData(forceRefresh: true);
    });
  }

  /// 处理收藏事件
  void _handleCollectEvent() async {
    try {
      spotApiLog('[SpotQuotaList] MSXAPI 开始处理收藏事件');
      await _quotaRepository.refreshFavoriteLists(
          List<MSXSpotQuotaListModel>.from(listData), tabBean);

      // // 找出收藏状态变化的条目
      // final changedSymbols = <String>[];
      // final collectChanges = <String>[];
      // for (int i = 0; i < listData.length && i < updatedList.length; i++) {
      //   if (listData[i]?.symbol == updatedList[i]?.symbol &&
      //       listData[i]?.isOptional != updatedList[i]?.isOptional) {
      //     final symbol = listData[i]?.symbol;
      //     if (symbol != null && symbol.isNotEmpty) {
      //       changedSymbols.add(symbol);
      //       final oldStatus = listData[i]?.isOptional == true ? '已收藏' : '未收藏';
      //       final newStatus =
      //           updatedList[i]?.isOptional == true ? '已收藏' : '未收藏';
      //       collectChanges.add('$symbol: $oldStatus → $newStatus');
      //     }
      //     // 更新数据
      //     listData[i] = updatedList[i];
      //   }
      // }
      //
      // spotApiLog(
      //     '[SpotQuotaList] MSXAPI 收藏事件处理完成 - 变化的symbols: [${changedSymbols.join(', ')}]');
      // if (collectChanges.isNotEmpty) {
      //   spotApiLog('[SpotQuotaList] MSXAPI 收藏状态变化: ${collectChanges.join(', ')}');
      // }
      //
      // // 仅更新变化的条目 - 使用基于symbol的ID
      // if (changedSymbols.isNotEmpty) {
      //   for (final symbol in changedSymbols) {
      //     update([getQuotaItemUpdateId(symbol)]);
      //   }
      //   spotApiLog(
      //       '[SpotQuotaList] MSXAPI 收藏UI更新完成 - 更新了${changedSymbols.length}个条目');
      // }
      triggerQuotaListUpdate(reason: 'collectEvent');
    } catch (e, s) {
      spotError('[SpotQuotaList] MSXAPI 收藏事件处理失败', error: e, stackTrace: s);
      // 失败时才全量更新
      triggerQuotaListUpdate(reason: 'collectEvent failed');
    }
  }

  /// 加载初始数据
  void _loadInitialData() {
    refreshData();
  }

  /// 刷新数据
  Future<void> refreshData(
      {bool forceRefresh = false, bool isRefreshMarketConfig = false}) async {
    return await MSXSentryHomePerformance.observePageData(
        'market_crypto_spot',
        () => _sentryRefreshData(
            forceRefresh: forceRefresh,
            isRefreshMarketConfig: isRefreshMarketConfig),
        pages: {'/main/market'});
  }

  Future<void> _sentryRefreshData(
      {bool forceRefresh = false, bool isRefreshMarketConfig = false}) async {
    if (isRefreshing.value && !forceRefresh) {
      return;
    }

    // 子板块连点、登录和自选事件会并发刷新。每次刷新领一个序号，
    // 过期（有更新的刷新已发出）或控制器已关闭的请求，不再写列表和刷新状态，
    // 避免慢的旧请求把新板块的列表覆盖成旧数据。
    final int seq = ++_refreshSeq;
    bool isStale() => isClosed || seq != _refreshSeq;
    try {
      isRefreshing.value = true;

      if (isRefreshMarketConfig) {
        await MSXSpotMarketConfigRepository()
            .updateMarketConfigFuture(useCache: false);
      }

      // 首次加载显示加载状态
      if (listData.isEmpty) {
        isLoading.value = true;
        triggerQuotaListUpdate(reason: '首次加载展示加载状态');
      }
      int startTime1 = DateTime.now().millisecondsSinceEpoch;
      // 获取折合币种单位
      convertCoinUnit.value = _pageController?.convertCoinUnit.value;
      spotApiLog(
          '[SpotQuotaList] MSXAPI time 1 time: ${DateTime.now().millisecondsSinceEpoch - startTime1}ms 获取折合币种单位完成 [${tabBean.name}]');

      // 请求数据
      int startTime = DateTime.now().millisecondsSinceEpoch;
      // 若存在子板块，优先使用选中的子板块作为 quotaBean
      final MSXQuotaItemModel quotaBeanForRequest =
          (subplates.isNotEmpty && currentSubplate != null)
              ? currentSubplate!.value
              : tabBean;

      final result = await _quotaRepository.obtainTabSymbolList(
        quotaBean: quotaBeanForRequest,
        bizType: bizType,
        isPopup: isPopup,
      );
      if (isStale()) return;
      spotApiLog(
          '[SpotQuotaList] quotaBeanForRequest: ${quotaBeanForRequest.name} id ${quotaBeanForRequest.id} result: ${result.second.map((e) => e.symbol).toList()}');
      spotApiLog(
          '[SpotQuotaList] MSXAPI time 2 time: ${DateTime.now().millisecondsSinceEpoch - startTime}ms 获取标签数据完成 [${quotaBeanForRequest.name}]');

      var symbolList = result.second;
      if (result.first == true) {
        symbolList = [];
      }
      List<MSXSpotQuotaListModel>? listingList;
      List<MSXSpotQuotaListModel>? upcomingList;

      // 工作副本，避免中途多次写入 listData 造成不必要的刷新机会
      List<MSXSpotQuotaListModel> workingList = symbolList;

      // 原始顺序先放在本地。只有这次请求真正写入列表时才替换，
      // 失败或被更新的刷新取代时，取消排序仍按上一份列表恢复。
      List<MSXSpotQuotaListModel>? nextOriginalOrder;
      if (sortType.value == MSXQuotaSortTypeEnum.none) {
        nextOriginalOrder = List<MSXSpotQuotaListModel>.from(workingList);
      }

      //特殊tab处理
      if (tabBean.id == MSXQuotaItemIdEnum.newest.value) {
        int startTime2 = DateTime.now().millisecondsSinceEpoch;
        final newestResult = await processNewestData(result.second);
        if (isStale()) return;
        symbolList = newestResult.symbolList;
        upcomingList = newestResult.upcomingList;
        listingList = newestResult.listingList;
        // 应用 newest 过滤结果到工作副本，并在未排序时重置原始顺序
        workingList = symbolList;
        if (sortType.value == MSXQuotaSortTypeEnum.none) {
          nextOriginalOrder = List<MSXSpotQuotaListModel>.from(workingList);
        }
        spotApiLog(
            '[SpotQuotaList] MSXAPI time 3 time: ${DateTime.now().millisecondsSinceEpoch - startTime2}ms  获取upcoming数据完成 [${tabBean.name}]');
      }

      // 更新数据（工作副本阶段，仅更新标志，不写入 listData）
      isOptionalEmpty = result.first ?? false;

      // 如果是自选并且为空，初始化添加到自选列表（基于工作副本，避免使用尚未写入的 listData）
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value &&
          isOptionalEmpty == true) {
        final symbolsForOptional =
            workingList.map((e) => e.symbol ?? '').toList();
        addToOptionalSymbolList
          ..clear()
          ..addAll(symbolsForOptional);
      }

      // 检查是否为空（使用工作副本判断）
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value) {
        isOptionalEmpty = workingList.isEmpty;
      }

      // 获取ticker数据（包含价格、涨跌幅、交易量等实时数据）
      // 注意：此处应基于工作副本而非 listData 判断，否则首次加载未写入 listData 会导致跳过获取与初始化原始顺序
      if (workingList.isNotEmpty) {
        final symbolKeys = workingList
            .map((e) => e.symbol ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        spotApiLog(
            '[SpotQuotaList] MSXAPI 开始获取Ticker数据 - symbols: [${symbolKeys.take(5).join(', ')}${symbolKeys.length > 5 ? '...' : ''}], 总数: ${symbolKeys.length}, isToConverIn: ${!isPopup}');

        final tickerData = await _quotaRepository.getTabSymbolTickers(
          tabList: workingList.toList(),
          isToConverIn: !isPopup,
        );
        if (isStale()) return;
        spotApiLog(
            '[SpotQuotaList] MSXAPI 获取Ticker数据完成 - 返回数据量: ${tickerData.length}');
        // 调试日志：验证涨跌幅数据
        if (tickerData.isNotEmpty) {
          spotApiLog(
              '[SpotQuotaList] MSXAPI Ticker数据示例 - symbol: ${tickerData.first.symbol}, cr: ${tickerData.first.cr}, realCr: ${tickerData.first.realCr}');
        }

        workingList = tickerData;
      }

      // 处理集合竞价数据（与主列表独立）
      if (listingList != null) {
        listingListData
          ..clear()
          ..addAll(listingList);
        spotApiLog('[SpotQuotaList] 集合竞价数据UI更新完成');
      }

      // 处理即将上线数据（与主列表独立）
      if (upcomingList != null) {
        upcomingListData
          ..clear()
          ..addAll(upcomingList);
        spotApiLog('[SpotQuotaList] 即将上线数据UI更新完成');
      }

      // 排序
      if (sortType.value != MSXQuotaSortTypeEnum.none) {
        spotApiLog('[SpotQuotaList] MSXAPI 开始排序数据 - 排序方式: ${sortType.value.name}');
        final sortedList = await _quotaRepository.sortSpotQuotaList(
          workingList.toList(),
          sortType.value,
          tabBean.id == MSXQuotaItemIdEnum.optional.value,
        );
        if (isStale()) return;
        workingList = sortedList.cast<MSXSpotQuotaListModel>();
        spotApiLog('[SpotQuotaList] MSXAPI 排序完成 - 数据量: ${sortedList.length}');
      }

      // 成功后清掉断网空态。空列表由界面显示暂无数据。
      loadFailed = false;
      isLoading.value = false;
      refreshController.refreshCompleted();

      // 只触发一次UI更新（横向/纵向滚动中则暂缓，结束后补发）
      final bool isHorizScrolling =
          _pageController?.isUserHorizontalScrolling.value == true;
      final bool isVertScrolling = isUserVerticalScrolling.value == true;
      // 列表和原始顺序一起提交，避免取消排序时用到一次没成功的目录。
      listData
        ..clear()
        ..addAll(workingList);
      if (nextOriginalOrder != null) {
        _originalOrderData = nextOriginalOrder;
      }

      // 确保刷新后建立/更新 WS 监听（避免仅在滚动时才建立导致无实时更新）
      if (_isActive) {
        if (_tickersWorker == null) {
          startWatchingSymbols(eventName: 'refreshDataCompleted');
        } else {
          // 已有监听时仅刷新关注集合
          final Set<String> currentSymbols = listData
              .map((e) => e.symbol ?? '')
              .where((s) => s.isNotEmpty)
              .toSet();
          _watchedSymbols.value = currentSymbols;
        }
      }

      if (isHorizScrolling || isVertScrolling) {
        spotLog('[SpotQuotaList] [${tabBean.name}] 正在滚动中，暂缓初始/刷新全量UI更新',
            tag: 'SpotUI');
      } else {
        triggerQuotaListUpdate(reason: '刷新完成');
      }

      // WebSocket监听在横向滚动开始且为当前页时再建立
    } catch (e) {
      spotError('[SpotQuotaList] refreshData 异常', error: e);
      // 过期请求或已关闭的控制器，失败不再影响当前展示和刷新控件。
      if (isStale()) return;
      if (listData.isEmpty) {
        loadFailed = true;
      }
      isLoading.value = false;
      refreshController.refreshFailed();
      triggerQuotaListUpdate(reason: '刷新异常');
    } finally {
      // 过期请求结束时，更新的刷新还在进行，不能提前清掉加载和刷新中标记。
      if (!isStale()) {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }
  }

  /// 排序数据
  void sortData(MSXQuotaSortTypeEnum newSortType) {
    if (sortType.value == newSortType) {
      return;
    }

    spotApiLog('[SpotQuotaList] 开始排序 - 排序方式: ${newSortType.name}');
    sortType.value = newSortType;

    if (listData.isNotEmpty) {
      List<MSXSpotQuotaListModel> sortedList;

      // 如果是取消排序，恢复初始顺序
      if (newSortType == MSXQuotaSortTypeEnum.none &&
          _originalOrderData.isNotEmpty) {
        // 创建一个映射表来快速查找当前数据
        final currentDataMap = <String, MSXSpotQuotaListModel>{};
        for (final item in listData) {
          if (item.symbol != null) {
            currentDataMap[item.symbol!] = item;
          }
        }

        // 根据原始顺序重新排列，但使用当前的数据（价格可能已更新）
        sortedList = _originalOrderData
            .map((originalItem) {
              if (originalItem.symbol != null) {
                return currentDataMap[originalItem.symbol!];
              }
              return null;
            })
            .where((item) => item != null)
            .cast<MSXSpotQuotaListModel>()
            .toList();
      } else {
        sortedList = _sortQuotaList(
            List<MSXSpotQuotaListModel>.from(listData), newSortType);
      }
      listData
        ..clear()
        ..addAll(sortedList);

      // 排序后重建/刷新 WS 监听，避免排序后因监听未建立而不更新
      if (_isActive) {
        startWatchingSymbols(eventName: 'sortData');
        // 立即从当前 tickers 同步一次，保证排序后的展示为最新
        _reseedFromCurrentTickers(reason: 'sortData');
      }
      triggerQuotaListUpdate(reason: 'sortData');
    }
  }

  /// 排序列表数据
  List<MSXSpotQuotaListModel> _sortQuotaList(
      List<MSXSpotQuotaListModel> data, MSXQuotaSortTypeEnum sortType) {
    final validData = List<MSXSpotQuotaListModel>.from(data);

    switch (sortType) {
      case MSXQuotaSortTypeEnum.none:
        validData.sort((a, b) => (a.weight ?? 0).compareTo(b.weight ?? 0));
        break;
      case MSXQuotaSortTypeEnum.nameUp:
        validData.sort((a, b) => (a.symbol ?? '').compareTo(b.symbol ?? ''));
        break;
      case MSXQuotaSortTypeEnum.nameDown:
        validData.sort((a, b) => (b.symbol ?? '').compareTo(a.symbol ?? ''));
        break;
      case MSXQuotaSortTypeEnum.volUp:
        validData.sort((a, b) {
          final aVol = double.tryParse(a.vol ?? '0') ?? 0;
          final bVol = double.tryParse(b.vol ?? '0') ?? 0;
          return aVol.compareTo(bVol);
        });
        break;
      case MSXQuotaSortTypeEnum.volDown:
        validData.sort((a, b) {
          final aVol = double.tryParse(a.vol ?? '0') ?? 0;
          final bVol = double.tryParse(b.vol ?? '0') ?? 0;
          return bVol.compareTo(aVol);
        });
        break;
      case MSXQuotaSortTypeEnum.lastUp:
        validData.sort((a, b) {
          final aPrice = double.tryParse(a.realClose ?? '0') ?? 0;
          final bPrice = double.tryParse(b.realClose ?? '0') ?? 0;
          return aPrice.compareTo(bPrice);
        });
        break;
      case MSXQuotaSortTypeEnum.lastDown:
        validData.sort((a, b) {
          final aPrice = double.tryParse(a.realClose ?? '0') ?? 0;
          final bPrice = double.tryParse(b.realClose ?? '0') ?? 0;
          return bPrice.compareTo(aPrice);
        });
        break;
      case MSXQuotaSortTypeEnum.crUp:
        validData.sort((a, b) {
          final aCr = double.tryParse(a.realCr ?? '0') ?? 0;
          final bCr = double.tryParse(b.realCr ?? '0') ?? 0;
          return aCr.compareTo(bCr);
        });
        break;
      case MSXQuotaSortTypeEnum.crDown:
        validData.sort((a, b) {
          final aCr = double.tryParse(a.realCr ?? '0') ?? 0;
          final bCr = double.tryParse(b.realCr ?? '0') ?? 0;
          return bCr.compareTo(aCr);
        });
        break;
    }

    return validData.cast<MSXSpotQuotaListModel>().toList();
  }

  /// 修改自选状态
  Future<void> changeOptional(String symbol, {int type = 0}) async {
    try {
      await _quotaRepository.changeOptional(symbol, type: type);
    } catch (e) {
      spotError('[SpotQuotaList] 修改自选状态失败', error: e);
      rethrow;
    }
  }

  /// 批量添加自选
  Future<void> add2SpotOptional(List<String> symbols) async {
    try {
      await _quotaRepository.add2SpotOptional(symbols);
    } catch (e) {
      spotError('[SpotQuotaList] 批量添加自选失败', error: e);
      rethrow;
    }
  }

  /// 清理资源
  void _cleanupResources() {
    // 停止WebSocket监听，dispose Worker
    stopWatchingSymbols(eventName: '_cleanupResources');

    _userLoginStatusEventSubscription?.cancel();
    _quotaEventSubscription?.cancel();
    _collectEventSubscription?.cancel();
    _activePageWorker?.dispose();
    _convertCoinUnitWorker?.dispose();
    _subplatesWorker?.dispose();
    _userHorizontalScrollingWorker?.dispose();
    _userVerticalScrollingWorker?.dispose();
    refreshController.dispose();
  }

  // ============= 处理WebSocket数据 =============

  /// 处理从页面Controller传来的Map格式WebSocket数据
  Future<void> _handleTickersDataMap(Map<String, MSXTickerModel> dataMap) async {
    final methodStartTime = DateTime.now().millisecondsSinceEpoch;
    if (listData.isEmpty || dataMap.isEmpty) {
      spotWsLog(
          '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 跳过处理 - listData: ${listData.length}, dataMap: ${dataMap.length}');
      return;
    }

    if (_shouldLogWsDebug()) {
      spotWsLog(
          '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] ===== 开始处理WebSocket数据 =====');
    }
    // 串行由排队机制保证

    try {
      // 将Map转换为List格式，以便使用现有的处理逻辑
      final data = dataMap.values.toList();

      // 调试：记录接收到的WebSocket数据（节流打印，且避免不必要的字符串拼接与集合构造）
      if (_shouldLogWsDebug()) {
        spotWsLog(
            '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 接收到 ${data.length} 条数据');
      }

      // 在隔离线程中合并WS数据并排序
      final isolateStart = DateTime.now().millisecondsSinceEpoch;

      // 1) 构建 ws 简化列表
      final List<Map<String, dynamic>> wsList = data
          .where((e) => e.symbol != null && e.symbol!.isNotEmpty)
          .map((e) => {
                'symbol': e.symbol,
                'changeRate': e.changeRate,
                'close': e.close,
                'volume': e.volume,
              })
          .toList();

      // 2) 主线程预计算 pricePrecision 和 convert，避免隔离访问单例缓存
      final Map<String, int> pricePrecisionMap = <String, int>{};
      final Map<String, String?> convertMap = <String, String?>{};
      final String fiat = MSXConvertRepository().currency;

      // 建立快速访问 map
      final Map<String, MSXSpotQuotaListModel?> pageMap = {
        for (final item in listData)
          if (item.symbol != null) normalizeSpotSymbol(item.symbol): item
      };
      for (final ws in wsList) {
        final String symbol = ws['symbol'] as String;
        final String normalizedSymbol = normalizeSpotSymbol(symbol);
        final inBean = pageMap[normalizedSymbol];
        if (inBean == null) continue;
        pricePrecisionMap[normalizedSymbol] = MSXSpotMarketConfigRepository()
                .getSpotMarketConfig(symbol: inBean.symbol ?? '')
                ?.pricePrecision ??
            0;
        // 计算折合价字符串

        final String coin = inBean.quoteCurrency ?? '';
        final String amount = (ws['close'] as String?) ?? '0';
        convertMap[normalizedSymbol] = MSXAssistPriceRepository()
            .calculateConvertPriceSting(coin: coin, amount: amount, fiat: fiat);
      }

      // 3) 页面列表转为可发送的 map 列表
      final List<Map<String, dynamic>> pageList = listData
          .map((e) => {
                'symbol': e.symbol,
                'quoteCurrency': e.quoteCurrency,
                'baseCurrency': e.baseCurrency,
                'weight': e.weight,
                'isOnLine': e.isOnLine,
                'isOptional': e.isOptional,
                'state': e.state,
                'displayLevel': e.displayLevel,
                'type': e.type,
                'baseCurrencyDisplayName': e.baseCurrencyDisplayName,
                'quoteCurrencyDisplayName': e.quoteCurrencyDisplayName,
                'ratio': e.ratio,
                'close': e.close,
                'closeIntentString': e.closeIntentString,
                'realClose': e.realClose,
                'convert': e.convert,
                'cr': e.cr,
                'vol': e.vol,
                'realCr': e.realCr,
                'stateTime': e.stateTime,
                'nextStateTime': e.nextStateTime,
                'nextState': e.nextState,
                // 静态展示字段不在 ticker 里，漏传会被后续行情更新清掉
                'logo': e.logo,
                'pricePrecision': e.pricePrecision,
                'isListing': e.isListing,
                'listingStartTime': e.listingStartTime,
                'listingEndTime': e.listingEndTime,
              })
          .toList();

      final List<String> originalOrderSymbols = _originalOrderData
          .where((e) => e.symbol != null)
          .map((e) => e.symbol!)
          .toList();

      final params = <String, dynamic>{
        'pageList': pageList,
        'wsList': wsList,
        'pricePrecisionMap': pricePrecisionMap,
        'convertMap': convertMap,
        'sortTypeIndex': sortType.value.index,
        'isOptionalSort': tabBean.id == MSXQuotaItemIdEnum.optional.value,
        'originalOrderSymbols': originalOrderSymbols,
      };

      final resultMaps =
          await workerManager.execute(() => _computeProcessSpotWsData(params));

      final isolateEnd = DateTime.now().millisecondsSinceEpoch;
      if (true) {
        spotWsLog(
            '[SpotQuotaList] WebSocket 隔离线程处理完成 [TabName ${tabBean.name}] 隔离线程处理完成 - 耗时: ${isolateEnd - isolateStart}ms');
      }

      if (resultMaps.isNotEmpty) {
        if (_shouldLogWsDebug()) {
          spotWsLog(
              '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 处理后得到 ${resultMaps.length} 条数据');
        }

        // 将 map 结果回填为实体
        final List<MSXSpotQuotaListModel> updatedList = resultMaps.map((m) {
          return MSXSpotQuotaListModel(
            symbol: m['symbol'] as String?,
            quoteCurrency: m['quoteCurrency'] as String?,
            baseCurrency: m['baseCurrency'] as String?,
            weight: m['weight'] as int?,
            isOnLine: m['isOnLine'] as bool?,
            isOptional: m['isOptional'] as bool?,
            state: m['state'] as String?,
            displayLevel: m['displayLevel'] as String?,
            type: m['type'] as String?,
            baseCurrencyDisplayName: m['baseCurrencyDisplayName'] as String?,
            quoteCurrencyDisplayName: m['quoteCurrencyDisplayName'] as String?,
            ratio: m['ratio'] as String?,
            close: m['close'] as String?,
            closeIntentString: m['closeIntentString'] as String?,
            realClose: m['realClose'] as String?,
            convert: m['convert'] as String?,
            cr: m['cr'] as String?,
            vol: m['vol'] as String?,
            realCr: m['realCr'] as String?,
            stateTime: m['stateTime'] as int?,
            nextStateTime: m['nextStateTime'] as int?,
            nextState: m['nextState'] as String?,
            logo: msxSpotQuotaResolvedLogo(
              logo: m['logo'] as String?,
              baseCurrency: m['baseCurrency'] as String?,
              lookupLogo: (currency) => MSXCurrencyConfigRepository()
                  .getCurrencyConfig(currency: currency)
                  ?.logo,
            ),
            pricePrecision: m['pricePrecision'] as int?,
            isListing: m['isListing'] as bool?,
            listingStartTime: m['listingStartTime'] as int?,
            listingEndTime: m['listingEndTime'] as int?,
          );
        }).toList();

        listData
          ..clear()
          ..addAll(updatedList);

        // 列表行使用独立 GetBuilder ID；WS 更新后必须通知对应行，否则数据虽已写回但界面不会重建。
        final itemUpdateIds =
            getQuotaItemUpdateIds(updatedList.map((item) => item.symbol));

        // 全量更新UI（横向/纵向滚动中则暂缓，结束后补发）
        final uiUpdateStartTime = DateTime.now().millisecondsSinceEpoch;
        final bool isHorizScrolling =
            _pageController?.isUserHorizontalScrolling.value == true;
        final bool isVertScrolling = isUserVerticalScrolling.value == true;

        // 行组件使用独立 ID。即使滚动状态仍为 true，也要刷新已经可见的
        // 行，否则行情只写入普通 List，GetBuilder 不会重新执行 builder。
        update(itemUpdateIds);
        if (isHorizScrolling || isVertScrolling) {
          if (_shouldLogWsDebug()) {
            spotWsLog(
                '[SpotQuotaList] scrollingWorker [${tabBean.name}] 已完成行级UI更新，暂缓列表级更新');
          }
        } else {
          triggerQuotaListUpdate(reason: 'WS 数据更新');
        }
        final uiUpdateEndTime = DateTime.now().millisecondsSinceEpoch;

        if (_shouldLogWsDebug()) {
          spotWsLog(
              '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] UI更新完成 - 耗时: ${uiUpdateEndTime - uiUpdateStartTime}ms');
        }
      } else {
        if (_shouldLogWsDebug()) {
          spotWsLog(
              '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 处理结果为空，跳过更新');
        }
      }
    } catch (e, s) {
      spotError('[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 数据处理失败',
          error: e, stackTrace: s);
    } finally {
      final finalTime = DateTime.now().millisecondsSinceEpoch - methodStartTime;
      spotWsLog(
          '[SpotQuotaList] WebSocket _handleTickersDataMap[TabName ${tabBean.name}] 方法总耗时: ${finalTime}ms');
    }
  }

  /// 触发一次 WS 缓冲的批量消费（如已有消费进行中则略过，待其结束后会再触发）
  void _scheduleConsumeWsBuffer() {
    if (_isConsumingWsBuffer) return;
    _consumeWsBuffer();
  }

  /// 单消费者批量消费 WS 缓冲：
  /// - 将当前缓冲复制为一个 batch 并清空缓冲
  /// - 处理 batch 后，若期间有新数据入缓冲，则安排微任务继续消费，直到清空
  Future<void> _consumeWsBuffer() async {
    if (_isConsumingWsBuffer) {
      // 正在处理中，新数据已自动合并到 _wsPendingTickersBuffer，无需额外操作
      return;
    }

    _isConsumingWsBuffer = true;
    try {
      // 取出当前所有待处理数据，清空缓存
      final batch = Map<String, MSXTickerModel>.from(_wsPendingTickersBuffer);
      _wsPendingTickersBuffer.clear();

      if (batch.isNotEmpty) {
        await _handleTickersDataMap(batch);

        // 处理完成后，检查是否有新数据进来，如果有则再处理一次
        if (_wsPendingTickersBuffer.isNotEmpty) {
          // 递归调用处理剩余数据（但由于 _isConsumingWsBuffer 已重置，会重新进入处理流程）
          Future.microtask(() => _consumeWsBuffer());
        }
      }
    } finally {
      _isConsumingWsBuffer = false;
    }
  }

  /// 初始化subplates
  void _initSubplates() {
    subplates.clear();
    subplates.addAll(tabBean.subplates ?? []);
    if (subplates.isNotEmpty) {
      // 默认选中第一个子板块
      currentSubplate = Rx<MSXQuotaItemModel>(subplates.first);
    } else {
      currentSubplate = null;
    }
    spotApiLog(
        '[SpotQuotaList] plate [${tabBean.name}] subplates: ${subplates.map((e) => e.name).toList()}');
  }

  Future<void> selectSubplate(MSXQuotaItemModel value) async {
    if (currentSubplate?.value == value) {
      return;
    }
    if (subplates.contains(value)) {
      currentSubplate?.value = value;
    }

    spotApiLog(
        '[SpotQuotaList] plate [${tabBean.name}] selectSubplate: ${value.name}');
    // 选择子板块后，刷新数据以按照子板块加载列表
    await refreshData(forceRefresh: true);
  }
}

/// 隔离线程：处理WS数据并生成新的行情列表（纯数据，不访问单例/上下文）
List<Map<String, dynamic>> _computeProcessSpotWsData(
    Map<String, dynamic> params) {
  // 读取参数
  final List<dynamic> pageListDyn = params['pageList'] as List<dynamic>;
  final List<dynamic> wsListDyn = params['wsList'] as List<dynamic>;
  final Map<String, dynamic> pricePrecisionMapDyn =
      (params['pricePrecisionMap'] as Map).cast<String, dynamic>();
  final Map<String, dynamic> convertMapDyn =
      (params['convertMap'] as Map).cast<String, dynamic>();
  final int sortTypeIndex = params['sortTypeIndex'] as int;
  // 可选：自选排序在此分支不单独处理，保留参数以便后续扩展
  // final bool isOptionalSort = params['isOptionalSort'] as bool;
  final List<dynamic> originalOrderSymbolsDyn =
      (params['originalOrderSymbols'] as List<dynamic>);

  final List<Map<String, dynamic>> pageList =
      pageListDyn.map((e) => (e as Map).cast<String, dynamic>()).toList();
  final Map<String, Map<String, dynamic>> wsMap = {
    for (final dynamic e in wsListDyn)
      normalizeSpotSymbolValue((e as Map)['symbol'] as String):
          (e.cast<String, dynamic>())
  };
  final Map<String, int> pricePrecisionMap =
      pricePrecisionMapDyn.map((key, value) => MapEntry(key, (value as int)));
  final Map<String, String?> convertMap = convertMapDyn.map(
      (key, value) => MapEntry(key, value == null ? null : value as String));
  final List<String> originalOrderSymbols =
      originalOrderSymbolsDyn.map((e) => e.toString()).toList();

  String? formatPrice(String? s, int precision) {
    if (s == null) return null;
    final dec = Decimal.tryParse(s);
    if (dec == null) return s;
    final truncated = dec.truncate(scale: precision);
    var v = truncated.toString();

    // 规范化到目标小数位
    if (precision == 0) {
      v = v.contains('.') ? v.split('.').first : v;
    } else if (!v.contains('.')) {
      v = '$v.${'0' * precision}';
    } else {
      final parts = v.split('.');
      final decimal = parts[1].padRight(precision, '0');
      v = '${parts[0]}.${decimal.substring(0, precision)}';
    }

    // 为整数部分添加千分位（隔离环境内实现，避免依赖外部单例/Locale）
    String addThousands(String value) {
      final bool isNegative = value.startsWith('-');
      final String absStr = isNegative ? value.substring(1) : value;
      final List<String> segs = absStr.split('.');
      final String integerPart = segs[0];
      final String? decimalPart = segs.length > 1 ? segs[1] : null;

      String formatInteger(String intStr) {
        if (intStr.length <= 3) return intStr;
        final StringBuffer sb = StringBuffer();
        for (int i = 0; i < intStr.length; i++) {
          sb.write(intStr[i]);
          final int posFromEnd = intStr.length - 1 - i;
          if (posFromEnd > 0 && posFromEnd % 3 == 0) {
            sb.write(',');
          }
        }
        return sb.toString();
      }

      final String formattedInteger = formatInteger(integerPart);
      return '${isNegative ? '-' : ''}$formattedInteger${decimalPart == null ? '' : '.$decimalPart'}';
    }

    return addThousands(v);
  }

  String stringToPercentValue(String? value,
      {int? minDigits = 2, int? scale = 2}) {
    final d = Decimal.tryParse(value ?? '0') ?? Decimal.zero;
    final hundred = d * Decimal.fromInt(100);
    // 简化：保留两位小数，截断
    final truncated = hundred.truncate(scale: scale ?? 2).toString();
    // 统一小数位补齐
    String ensureScale(String s, int sc) {
      if (!s.contains('.')) {
        return '$s.${'0' * sc}';
      }
      final parts = s.split('.');
      final dec = parts[1].padRight(sc, '0').substring(0, sc);
      return '${parts[0]}.$dec';
    }

    final withScale = ensureScale(truncated, scale ?? 2);
    return '$withScale%';
  }

  String? indentPrice(String? value, {String decimalSeparator = '.'}) {
    try {
      if (value == null) return null;
      if (!value.contains(decimalSeparator)) return value;
      final parts = value.split(decimalSeparator);
      if (parts.length != 2) return value;
      final integerPart = parts[0];
      final decimalPart = parts[1];
      if (decimalPart.length < 8) return value;
      String noZeroDecimalPart = decimalPart;
      String tailZeros = '';
      if (noZeroDecimalPart.endsWith('0')) {
        noZeroDecimalPart = decimalPart.replaceAll(RegExp(r'0+$'), '');
        tailZeros = decimalPart.substring(noZeroDecimalPart.length);
      }
      final reg = RegExp(r'0{4,}');
      String replaced = noZeroDecimalPart;
      for (final m in reg.allMatches(noZeroDecimalPart)) {
        final zeros = m.group(0)!;
        replaced = replaced.replaceFirst(zeros, '0{${zeros.length}}');
      }
      return '$integerPart$decimalSeparator$replaced$tailZeros';
    } catch (_) {
      return value;
    }
  }

  // 1) 复制 pageList 为返回列表，并应用 ws 更新
  final List<Map<String, dynamic>> updated = pageList.map((item) {
    final symbol = item['symbol'] as String?;
    if (symbol == null) return item;
    final ws = wsMap[normalizeSpotSymbolValue(symbol)];
    if (ws == null) return item;

    final String normalizedSymbol = normalizeSpotSymbolValue(symbol);
    final int precision = pricePrecisionMap[normalizedSymbol] ?? 0;
    final String? wsClose = ws['close'] as String?;
    final String? formattedClose = formatPrice(wsClose, precision);
    final String? crRaw = ws['changeRate'] as String?;
    final String crFormatted =
        '${(crRaw?.contains('-') == true) ? '' : '+'}${stringToPercentValue(crRaw)}';
    final String? convert = convertMap[normalizedSymbol];

    final merged = {
      ...item,
      'close': formattedClose,
      'closeIntentString': indentPrice(formattedClose),
      'realClose': wsClose,
      'cr': crFormatted,
      'realCr': crRaw,
      'vol': ws['volume'] as String?,
      'convert': convert,
    };
    return merged;
  }).toList();

  // 2) 排序
  int safeCompare<T extends num>(T? a, T? b) {
    final da = (a ?? 0).toDouble();
    final db = (b ?? 0).toDouble();
    return da.compareTo(db);
  }

  switch (sortTypeIndex) {
    case 0: // none
      if (originalOrderSymbols.isNotEmpty) {
        final rank = <String, int>{};
        for (int i = 0; i < originalOrderSymbols.length; i++) {
          rank[originalOrderSymbols[i]] = i;
        }
        updated.sort((a, b) {
          final ai = rank[a['symbol'] as String?] ?? 1 << 30;
          final bi = rank[b['symbol'] as String?] ?? 1 << 30;
          return ai.compareTo(bi);
        });
      }
      break;
    case 1: // nameUp
      updated.sort((a, b) => (a['symbol'] as String? ?? '')
          .compareTo(b['symbol'] as String? ?? ''));
      break;
    case 2: // nameDown
      updated.sort((a, b) => (b['symbol'] as String? ?? '')
          .compareTo(a['symbol'] as String? ?? ''));
      break;
    case 3: // volUp
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(a['vol'] as String? ?? '0'),
          double.tryParse(b['vol'] as String? ?? '0')));
      break;
    case 4: // volDown
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(b['vol'] as String? ?? '0'),
          double.tryParse(a['vol'] as String? ?? '0')));
      break;
    case 5: // lastUp
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(a['realClose'] as String? ?? '0'),
          double.tryParse(b['realClose'] as String? ?? '0')));
      break;
    case 6: // lastDown
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(b['realClose'] as String? ?? '0'),
          double.tryParse(a['realClose'] as String? ?? '0')));
      break;
    case 7: // crUp
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(a['realCr'] as String? ?? '0'),
          double.tryParse(b['realCr'] as String? ?? '0')));
      break;
    case 8: // crDown
      updated.sort((a, b) => safeCompare<double>(
          double.tryParse(b['realCr'] as String? ?? '0'),
          double.tryParse(a['realCr'] as String? ?? '0')));
      break;
  }

  return updated;
}

/// 行情推送回写时保留币种图标。列表初次组装时配置可能还没回来，推送时再补一次。
String? msxSpotQuotaResolvedLogo({
  String? logo,
  String? baseCurrency,
  String? Function(String currency)? lookupLogo,
}) {
  final String current = logo?.trim() ?? '';
  if (current.isNotEmpty) {
    return logo;
  }
  final String base = baseCurrency?.trim() ?? '';
  if (base.isEmpty || lookupLogo == null) {
    return logo;
  }
  final String resolved = lookupLogo(base)?.trim() ?? '';
  return resolved.isEmpty ? logo : resolved;
}

/// 供单测覆盖现货行情 WebSocket 回写，确认 logo 等静态字段不会被 ticker 覆盖掉。
List<Map<String, dynamic>> processSpotQuotaWsDataForTest(
  Map<String, dynamic> params,
) {
  return _computeProcessSpotWsData(params);
}

/// WS 与行情列表使用同一套币对键，统一大小写并兼容短横线分隔符。
String normalizeSpotSymbolValue(String? symbol) {
  return (symbol ?? '').replaceAll('-', '_').toLowerCase();
}
