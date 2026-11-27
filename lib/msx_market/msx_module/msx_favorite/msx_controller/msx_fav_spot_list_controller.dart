import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 自选现货数据列表控制器
class MSXFavSpotController extends GetxController implements MSXTickersListener {
  static const String optionalListUpdate = 'optionalListUpdate';
  static const String waitingStatusChange = 'waitingStatusChange';
  static const String convertCoinUnitChange = 'convertCoinUnitChange';

  /// [quotaRepository]、[tickersRepository] 只给测试注入。为空时仍用真实仓库和现货订阅。
  MSXFavSpotController({
    MSXQuotaRepo? quotaRepository,
    MSXTickersRepo? tickersRepository,
  })  : _quotaRepositoryOverride = quotaRepository,
        _tickersRepositoryOverride = tickersRepository;

  final MSXQuotaRepo? _quotaRepositoryOverride;
  final MSXTickersRepo? _tickersRepositoryOverride;

  /// 页面列表数据
  List<MSXSpotQuotaListModel> listData = [];

  /// 列表数据api请求
  late MSXQuotaRepo _quotaRepository;

  /// 列表数据ws
  late MSXTickersRepo _tickersRepository;

  /// 排序方式
  late MSXQuotaSortTypeEnum _sortType;

  /// 是否正在请求api数据
  bool isRefreshing = false;

  /// 列表加载序号。只有最新一次加载的结果会写入列表。
  int _listLoadSeq = 0;

  /// 当前折合币种单位
  String convertCoinUnit = '';

  /// 是否正在等待数据，在数据到达之前显示骨架
  bool isWaiting = true;

  /// 自选请求失败且没有旧列表。结束后不再停在骨架屏。
  bool loadFailed = false;

  /// 自选是否为空
  bool? isOptionalEmpty;

  /// 批量添加列表
  List<String> addToOptionalSymbolList = [];

  /// 是否正在进行WebSocket订阅
  bool isWsSubscribed = false;

  /// 串行请求请求订阅
  Future<void> _wsOpChain = Future.value();
  int _wsRequestSeq = 0;
  bool _wsDesired = false;

  /// 订阅事件
  StreamSubscription? _quotaEventSubscription;
  StreamSubscription? _currencyEventSubscription;
  StreamSubscription? _collectEventSubscription;
  StreamSubscription? _loginEventSubscription;
  StreamSubscription? _appTabSubscription;

  @override
  void onInit() {
    super.onInit();

    favLog("[FavListSpot] controller init");
    _addListen();
    _initData();
  }

  /// 实例化
  void _initData() {
    _tickersRepository =
        _tickersRepositoryOverride ?? MSXSpotTickersRepos(delegate: this);
    _quotaRepository = _quotaRepositoryOverride ?? MSXQuotaRepo();
    _sortType = MSXQuotaSortTypeEnum.none;
  }

  /// 事件监听
  void _addListen() {
    // 自选编辑页面更新自选事件
    _quotaEventSubscription = eventBus.on<MSXQuotaEvent>().listen((event) {
      refreshData(forceRefresh: true);
    });
    // 其他页面收藏、取消收藏按钮点击事件（K线、交易页、侧边栏、搜索页面）
    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'spotList') {
        refreshData(forceRefresh: true);
      }
    });
    // 用户登录状态
    _loginEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((_) {
      refreshData(forceRefresh: true);
    });
    // 折合单位
    _currencyEventSubscription = eventBus.on<MSXCurrencyEvent>().listen((_) async {
      try {
        convertCoinUnit = await _quotaRepository.obtainConvertCoinUnit();
        update([convertCoinUnitChange]);
      } catch (_) {}
    });
    // app底部tab切换事件监听
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      favLog('[FavListSpot] app底部tab切换，type: ${event.type}, index: ${event.index}', tag: '[FavSpotUI]');
      if (event.type == 'market' && event.index == 1) {
        refreshData(forceRefresh: true);
        startWsFollow();
      } else {
        stopWsFollow();
      }
    });
  }

  @override
  void onClose() {
    super.onClose();

    favLog("[FavListSpot] controller onClose");
    stopWsFollow();
    _quotaEventSubscription?.cancel();
    _currencyEventSubscription?.cancel();
    _collectEventSubscription?.cancel();
    _loginEventSubscription?.cancel();
    _appTabSubscription?.cancel();
  }

  /// 跳转到现货行情一级板块All页面
  void gotoSpotAllTab() {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: "spot", secondTab: "all"),
      sticky: true,
    );
  }

  /// 批量添加自选
  void mutiAddFavorite() {
    if (addToOptionalSymbolList.isNotEmpty) {
      _quotaRepository.add2SpotOptional(addToOptionalSymbolList).then((value) {
        eventBus.fire(MSXCollectEvent(page: 'spotList'));
        refreshData(forceRefresh: true);
      });
    }
  }

  /// 删除自选:如果用户未登录，删除本地
  void deleteFavorite({
    required BuildContext context,
    required String symbol,
    bool isPopup = false,
  }) {
    final successText = context.l10n().cancel_collect_success;
    _quotaRepository.changeOptional(symbol, type: 1).then((value) {
      XCMToast.success(successText);
      listData.removeWhere((element) => element.symbol == symbol);
      eventBus.fire(MSXCollectEvent(page: 'spotList'));
      refreshData();
    }).onError((error, stackTrace) {
      logger.e("$error");
    });
  }

  /// 拖拽重排
  void reOrder({required int oldIndex, required int newIndex}) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    listData.insert(
      newIndex,
      listData.removeAt(oldIndex),
    );
    List<MSXSpotSymbolStar>? postList = listData.map((e) {
      return MSXSpotSymbolStar(symbol: e.symbol);
    }).toList();
    updateFavorite(postList);
  }

  /// 置顶
  void singleTop({required String symbol}) {
    var bean = listData
        .firstOrNullWhere((element) => element.symbol == symbol);
    if (bean != null) {
      listData.remove(bean);
      listData.insert(0, bean);
    }
    List<MSXSpotSymbolStar>? postList = listData.map((e) {
      return MSXSpotSymbolStar(symbol: e.symbol);
    }).toList();
    updateFavorite(postList);
  }

  /// 跳转到自选编辑页面
  void gotoFavoriteEdit({required BuildContext context}) {
    context.push(MSXRouterManifest.editOptionalPage(index: 0));
  }

  /// 更新自选数据
  /// 置顶、拖拽重排，没有数据源改变，仅刷新列表
  void updateFavorite(List<MSXSpotSymbolStar>? postList) {
    _quotaRepository
        .updateOptionalLists(postList, null, null)
        .then((value) {
      update([optionalListUpdate]);
      refreshData(forceRefresh: true);
    });
  }

  /// api请求数据
  void refreshData({bool forceRefresh = false, VoidCallback? completeCallback}) {
    favApiLog('[FavListSpot] app底部tab切换，isRefreshing: $isRefreshing, forceRefresh: $forceRefresh');
    if (isRefreshing) {
      return;
    }
    isRefreshing = true;
    try {
      List<Future> tasks = [
        _getConvertCoinUnit(),
        _getTabSymbolList(forceRefresh: forceRefresh),
      ];
      Future.wait(tasks).then((value) {
        completeCallback?.call();
        isRefreshing = false;
      });
    } catch (e) {
      isRefreshing = false;
    } finally {
      isRefreshing = false;
    }
  }

  /// 获取当前折合币种单位
  Future<void> _getConvertCoinUnit() async {
    _quotaRepository.obtainConvertCoinUnit().then((value) {
      convertCoinUnit = value;
      // 折合单位改变刷新整个列表，初始请求不刷新，依赖于列表数据更新展示首次的折合单位
    }).onError((error, stackTrace) {});
  }

  /// 获取交易对信息列表数据
  ///
  /// 多个刷新可能并发（登录、收藏、tab 切换等事件各自触发）。每次加载领一个序号，
  /// 只有最新一次才写入列表，旧请求晚返回时不会覆盖新请求的结果。
  Future<void> _getTabSymbolList({
    bool forceRefresh = false,
  }) async {
    final loadSeq = ++_listLoadSeq;
    bool isStale() => loadSeq != _listLoadSeq;
    try {
      final value = await _quotaRepository.obtainTabSymbolList(
        quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value),
        bizType: MSXBizType.spot,
        isPopup: false,
      );
      if (isStale()) return;
      // 交易对和自选状态先留在本地。行情和排序完成前不写列表，
      // 否则更新的请求失败后，页面会停在没有行情的临时行上。
      final bool firstReq = listData.isEmpty;
      final bool optionEmptyStatusChange = value.first != isOptionalEmpty;
      // 长度相同也可能换成了别的交易对。只比较长度会让非强制刷新继续用旧列表。
      final bool symbolsChanged = !_sameSpotSymbols(listData, value.second);
      final bool shouldReplace = firstReq ||
          optionEmptyStatusChange ||
          symbolsChanged ||
          forceRefresh;
      final List<MSXSpotQuotaListModel> source =
          shouldReplace ? value.second : listData;
      final List<String> recommendations = shouldReplace && value.first == true
          ? source.map((e) => e.symbol ?? '').toList()
          : const <String>[];
      final value2 = await _quotaRepository.getTabSymbolTickers(
        tabList: source,
        isToConverIn: true,
      );
      final value3 = await _quotaRepository.sortSpotQuotaList(
        value2,
        _sortType,
        true,
      );
      if (isStale()) return;
      if (shouldReplace) {
        isOptionalEmpty = value.first;
        if (value.first == true) {
          addToOptionalSymbolList
            ..clear()
            ..addAll(recommendations);
        }
      }
      listData = value3;
      loadFailed = false;
      update([optionalListUpdate]);
    } catch (e, s) {
      logger.e('[FavListSpot] 自选列表加载失败', error: e, stackTrace: s);
      // 没有旧列表时结束骨架，改成断网空态，避免弱网一直转圈。
      // 过期请求的失败不影响最新请求的展示状态。
      if (!isStale() && listData.isEmpty) {
        loadFailed = true;
        update([optionalListUpdate]);
      }
    } finally {
      // 过期请求不结束骨架，由最新一次请求负责，避免空列表提前露出。
      if (!isStale() && isWaiting) {
        isWaiting = false;
        // 表头监听的是列表更新。等骨架标记清掉后再刷一次，失败时空列表才能露出表头。
        update([waitingStatusChange, optionalListUpdate]);
      }
    }
  }

  /// 行情列表排序
  void sortList(MSXQuotaSortTypeEnum type) {
    _sortType = type;
    _quotaRepository
        .sortSpotQuotaList(listData, _sortType, true)
        .then((value) {
      listData = value;
      update([optionalListUpdate]);
    });
  }


  /// 开始WebSocket订阅
  void startWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(true);
  }

  /// 停止WebSocket订阅
  void stopWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(false);
  }

  /// 串行请求 WS 订阅状态，确保按请求顺序生效（最后一次请求赢）
  Future<void> requestWsFollow(bool enable) {
    _wsDesired = enable;
    final int currentSeq = ++_wsRequestSeq;
    _wsOpChain = _wsOpChain.then((_) async {
      // 只处理“最后一次”请求
      if (currentSeq != _wsRequestSeq) return;
      try {
        if (_wsDesired && !isWsSubscribed) {
          _tickersRepository.startTickerFollow();
          isWsSubscribed = true;
          favWsLog('[FavListSpot] WS订阅: started');
        } else if (!_wsDesired && isWsSubscribed) {
          _tickersRepository.stopTickerFollow();
          isWsSubscribed = false;
          favWsLog('[FavListSpot] WS订阅: stopped');
        }
      } catch (e, stackTrace) {
        logger.e('现货自选行情 WebSocket 订阅切换失败', error: e, stackTrace: stackTrace);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    // 合约回调，不用实现，
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    favWsLog('[FavListSpot] WS数据，收到${data.length}条数据');
    if (listData.isEmpty) {
      return;
    }
    favWsLog('[FavListSpot] WS数据，开始加工接收到的数据');
    _quotaRepository.dealWsTickersDatas(data, listData).then((value) {
      value?.let((self) {
        if (self.isEmpty) {
          return;
        }

        favWsLog('[FavListSpot] WS数据，排序并刷新页面');
        _quotaRepository
            .sortSpotQuotaList(value, _sortType, true, sortDefault: false)
            .then((value) {
          listData = value;
          update([optionalListUpdate]);
        });
      });
    }).onError((error, stackTrace) {});
  }
}

/// 按位置比较交易对。长度相同但成员变了，也要换成新目录。
bool _sameSpotSymbols(
  List<MSXSpotQuotaListModel> current,
  List<MSXSpotQuotaListModel> next,
) {
  if (current.length != next.length) return false;
  for (var i = 0; i < current.length; i++) {
    if (current[i].symbol != next[i].symbol) return false;
  }
  return true;
}
