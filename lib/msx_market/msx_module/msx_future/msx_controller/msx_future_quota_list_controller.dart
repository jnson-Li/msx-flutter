import 'dart:async';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_shared_future_tickers_map.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quota_list_controller_fav.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_ui.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_api.dart';
export 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quota_list_controller_fav.dart';
export 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_ui.dart';
export 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_api.dart';
export 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quota_list_controller_newest.dart';

/// 合约行情列表Controller - 监听页面容器Controller的WebSocket数据
class MSXFutureQuotaListController extends GetxController {
  static const String quotaListUpdate = 'quotaListUpdate';

  /// 构造函数参数
  final MSXQuotaItemModel tabBean;
  final int index;
  final bool isPopup;
  final String? pageControllerTag;

  /// [quotaRepository] 只给测试注入。为空时仍请求真实合约行情。
  /// [newestServerTime] 只给测试注入最新上线的服务器时间。为空时仍请求现货时间接口。
  MSXFutureQuotaListController({
    required this.tabBean,
    required this.index,
    this.isPopup = false,
    this.pageControllerTag,
    MSXFuturesQuotaRepo? quotaRepository,
    this.newestServerTime,
  }) : _quotaRepositoryOverride = quotaRepository;

  final MSXFuturesQuotaRepo? _quotaRepositoryOverride;
  final Future<int?> Function()? newestServerTime;

  /// 行情类型，U本位
  final MSXKlineMarketType marketType = MSXKlineMarketType.uType;

  String get apiType => marketType.futuresMarketKey();

  /// 父容器页面Controller引用 - 用于监听WebSocket数据
  MSXFutureQuotaPageController? pageController;

  /// WebSocket数据监听Worker - 可以通过dispose()取消监听（监听全局tickersDataMap）
  Worker? tickersWorker;

  /// 当前列表关注的symbols集合（随subplates切换而变化）
  final Rx<Set<String>> watchedSymbols = Rx<Set<String>>({});

  /// 列表纵向滚动状态（由UI层设置）
  final RxBool isUserVerticalScrolling = false.obs;

  /// 是否为当前页面
  final RxBool isActivePage = true.obs;

  /// 监听横向滑动状态变化的Worker
  // ignore: unused_field
  Worker? userHorizontalScrollingWorker;

  /// 监听纵向滚动状态变化的Worker
  // ignore: unused_field
  Worker? userVerticalScrollingWorker;

  /// 监听是否为当前页面的Worker
  Worker? activePageWorker;

  /// 监听法币单位改变的Worker
  Worker? convertCoinUnitWorker;

  /// 监听板块变化的Worker（切换语言）
  Worker? subplatesWorker;

  /// 状态管理
  RxBool isLoading = true.obs;
  final RxBool isRefreshing = false.obs;

  /// 刷新序号。每次刷新领一个，只有最新一次的结果会写入列表和刷新状态。
  /// 放在控制器上而不是私有变量，是因为刷新逻辑写在另一个文件的扩展里。
  int refreshSeq = 0;

  /// 列表成功写入的次数。行情合并如果在写入前就开始，写回时发现次数变了就丢掉这批。
  int listCommitVersion = 0;

  /// 行情成功写入的次数。补种和推送交错时，后完成的旧快照不能覆盖先写入的新价格。
  int tickerApplyVersion = 0;

  /// 补种请求。真正消费时再读共享行情，并和推送共用同一个消费者。
  bool reseedPending = false;

  /// 最近一次刷新失败，且当前没有可展示的条目。已有列表时失败不改这个标记。
  bool loadFailed = false;

  /// Repository
  late MSXFuturesQuotaRepo apiRepo;
  late RefreshController refreshController;

  /// modules相关
  final RxList<MSXQuotaItemModel> subplates = <MSXQuotaItemModel>[].obs;
  Rx<MSXQuotaItemModel>? currentSubplate;

  /// 数据源（使用普通List，由显式的 update(id) 控制刷新）
  final List<MSXFuturesQuotaListBean> listData = [];

  /// 即将上线数据（普通List）
  final List<MSXFuturesQuotaListBean?> upcomingListData = [];

  /// 保存初始顺序的数据
  List<MSXFuturesQuotaListBean> originalOrderData = [];

  /// 生成单个条目的唯一更新ID，收藏状态变化的时候更新单个item
  String getQuotaItemUpdateId(String symbol) {
    return 'quotaItemUpdate_future_${tabBean.id}_$symbol';
  }

  /// 事件监听
  StreamSubscription<MSXQuotaEvent>? _quotaEventSubscription;
  StreamSubscription<MSXCollectEvent>? _collectEventSubscription;

  /// 当前折合币种单位
  final Rxn<String> convertCoinUnit = Rxn<String>();

  /// 排序方式
  final Rx<MSXQuotaSortTypeEnum> sortType = MSXQuotaSortTypeEnum.none.obs;

  /// WS 高频数据缓冲：
  /// - 使用 Map(symbol -> MSXTickerModel) 作为“覆盖式”缓冲，短时间内同一 symbol 多次更新仅保留最后一次
  /// - 配合同步消费标志，确保一次仅有一个消费者批量处理，降低 UI 抖动与开销
  final Map<String, MSXTickerModel> wsPendingTickersBuffer =
      <String, MSXTickerModel>{};
  bool isConsumingWsBuffer = false;

  /// WS 调试日志开关（可按需恢复节流逻辑）
  bool shouldLogWsDebug() => true;

  /// 登录态监听
  StreamSubscription<MSXUserLoginStatusEvent>? _userLoginStatusEventSubscription;

  /// ws内存共享数据
  late MSXSharedFutureTickersMap shared;

  @override
  void onInit() {
    super.onInit();
    initSubplates();
    _initRepositories();
    _setupEventListeners();
    setupPageControllerListener();
    _loadInitialData();
  }

  @override
  void onClose() {
    _cleanupResources();
    super.onClose();
  }

  /// 清理资源
  void _cleanupResources() {
    // 停止WebSocket监听，dispose Worker
    stopWatchingSymbols(eventName: '_cleanupResources');

    _userLoginStatusEventSubscription?.cancel();
    _quotaEventSubscription?.cancel();
    _collectEventSubscription?.cancel();
    activePageWorker?.dispose();
    convertCoinUnitWorker?.dispose();
    subplatesWorker?.dispose();
    userHorizontalScrollingWorker?.dispose();
    userVerticalScrollingWorker?.dispose();
    refreshController.dispose();
  }

  /// 初始化subplates
  void initSubplates() {
    subplates.clear();
    for (MSXQuotaItemModel element in tabBean.subplates ?? []) {
      if (element.plateCode == 'new_list') {
        subplates.add(
          MSXQuotaItemModel(
            name: element.name,
            id: MSXQuotaItemIdEnum.newest.value,
            plateCode: element.plateCode,
          ),
        );
      } else {
        subplates.add(element);
      }
    }
    if (subplates.isNotEmpty) {
      // 默认选中第一个子板块
      currentSubplate = Rx<MSXQuotaItemModel>(subplates.first);
    } else {
      currentSubplate = null;
    }
    futureApiLog(
        '[FutureQuotaList] plate [${tabBean.name ?? tabBean.id}] subplates: ${subplates.map((e) => e.name ?? e.id).toList()}');
  }

  /// 初始化变量
  void _initRepositories() {
    apiRepo = _quotaRepositoryOverride ?? MSXFuturesQuotaRepo();
    refreshController = RefreshController();
    shared = Get.isRegistered<MSXSharedFutureTickersMap>()
        ? Get.find<MSXSharedFutureTickersMap>()
        : Get.put(MSXSharedFutureTickersMap(), permanent: true);
  }

  /// 设置事件监听
  void _setupEventListeners() {
    // 监听行情事件
    _quotaEventSubscription = eventBus.on<MSXQuotaEvent>().listen((event) {
      futureApiLog('[FutureQuotaList] _quotaEventSubscription 行情事件监听 刷新数据');
      refreshData(forceRefresh: true);
    });

    // 监听收藏事件
    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'futureList') {
        handleCollectEvent();
      }
      if (tabBean.id == MSXQuotaItemIdEnum.optional.value && isPopup) {
        futureApiLog('[FutureQuotaList] _collectEventSubscription 收藏事件监听 刷新数据');
        refreshData(forceRefresh: true);
      }
    });

    // 用户登录状态
    _userLoginStatusEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      refreshData(forceRefresh: true);
    });
  }

  /// 加载初始数据
  void _loadInitialData() {
    refreshData();
  }

  /// tab切换
  Future<void> selectSubplate(MSXQuotaItemModel value) async {
    if (currentSubplate?.value == value) {
      return;
    }
    if (subplates.contains(value)) {
      currentSubplate?.value = value;
    }

    futureApiLog(
        '[FutureQuotaList] plate [${tabBean.name ?? tabBean.id}] selectSubplate: ${value.name ?? value.id}');
    // 选择子板块后，刷新数据以按照子板块加载列表
    await refreshData(forceRefresh: true);
  }

  /// 排序数据
  void sortData(MSXQuotaSortTypeEnum newSortType) async {
    if (sortType.value == newSortType) {
      return;
    }

    futureApiLog('[FutureQuotaList] 开始排序 - 排序方式: ${newSortType.name}');
    sortType.value = newSortType;

    if (listData.isNotEmpty) {
      List<MSXFuturesQuotaListBean> sortedList;

      // 如果是取消排序，恢复初始顺序
      if (newSortType == MSXQuotaSortTypeEnum.none &&
          originalOrderData.isNotEmpty) {
        // 创建一个映射表来快速查找当前数据
        final currentDataMap = <String, MSXFuturesQuotaListBean>{};
        for (final item in listData) {
          if (item.symbol != null) {
            currentDataMap[item.symbol!] = item;
          }
        }

        // 根据原始顺序重新排列，但使用当前的数据（价格可能已更新）
        sortedList = originalOrderData
            .map((originalItem) {
              if (originalItem.symbol != null) {
                return currentDataMap[originalItem.symbol!];
              }
              return null;
            })
            .where((item) => item != null)
            .cast<MSXFuturesQuotaListBean>()
            .toList();
      } else {
        sortedList = await apiRepo.sortFuturesQuotaList(
          List<MSXFuturesQuotaListBean>.from(listData),
          newSortType,
          false,
        );
      }
      listData
        ..clear()
        ..addAll(sortedList);

      // 排序后重建/刷新 WS 监听，避免排序后因监听未建立而不更新
      if (isActive) {
        startWatchingSymbols(eventName: 'sortData');
        // 立即从当前 tickers 同步一次，保证排序后的展示为最新
        reseedFromCurrentTickers(reason: 'sortData');
      }
      triggerQuotaListUpdate(reason: 'sortData');
    }
  }
}
