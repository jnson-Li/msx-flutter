import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 自选现货数据列表控制器
class MSXFavFutureController extends GetxController implements MSXTickersListener {
  static const String optionalListUpdate = 'optionalListUpdate';
  static const String waitingStatusChange = 'waitingStatusChange';
  static const String convertCoinUnitChange = 'convertCoinUnitChange';

  /// [quotaRepository]、[tickersRepository] 只给测试注入。为空时仍用真实仓库和 U 本位订阅。
  MSXFavFutureController({
    MSXFuturesQuotaRepo? quotaRepository,
    MSXTickersRepo? tickersRepository,
  })  : _quotaRepositoryOverride = quotaRepository,
        _tickersRepositoryOverride = tickersRepository;

  final MSXFuturesQuotaRepo? _quotaRepositoryOverride;
  final MSXTickersRepo? _tickersRepositoryOverride;

  /// 页面列表数据
  List<MSXFuturesQuotaListBean> listData = [];

  /// 列表数据api请求
  late MSXFuturesQuotaRepo _futuresQuotaRepository;

  /// 列表数据ws
  late MSXTickersRepo _tickersRepository;

  /// 排序方式
  late MSXQuotaSortTypeEnum sortType;

  /// 是否正在请求api数据
  bool isRefreshing = false;

  /// 列表加载序号。只有最新一次加载的结果会写入列表。
  int _listLoadSeq = 0;

  /// 当前折合币种单位
  String convertCoinUnit = '';

  /// 批量添加列表
  List<String> addToOptionalSymbolList = [];

  /// 自选是否为空
  bool? isOptionalEmpty;

  /// 自选请求失败且没有旧列表。结束后不再停在骨架屏。
  bool loadFailed = false;

  /// 是否正在等待数据，在数据到达之前显示骨架
  bool isWaiting = true;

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

    favLog("[FavListFuture] controller init");
    _addListen();
    _initData();
  }

  @override
  void onReady() {
    super.onReady();

    startWsFollow();
  }

  /// 实例化
  void _initData() {
    _futuresQuotaRepository =
        _quotaRepositoryOverride ?? MSXFuturesQuotaRepo();
    _tickersRepository = _tickersRepositoryOverride ??
        MSXFuturesTickersRepo(
          delegate: this,
          type: MSXKlineMarketType.uType,
        );
    sortType = MSXQuotaSortTypeEnum.none;
  }

  /// 事件监听
  void _addListen() {
    // 自选编辑页面更新自选事件
    _quotaEventSubscription = eventBus.on<MSXQuotaEvent>().listen((event) {
      refreshData(forceRefresh: true);
    });
    // 其他页面收藏、取消收藏按钮点击事件（K线、交易页、侧边栏、搜索页面）
    _collectEventSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'futureList') {
        refreshData(forceRefresh: true);
      }
    });
    // 用户登录状态
    _loginEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      refreshData(forceRefresh: true);
    });
    // 折合单位
    _currencyEventSubscription = eventBus.on<MSXCurrencyEvent>().listen((_) async {
      try {
        convertCoinUnit = await _futuresQuotaRepository.obtainConvertCoinUnit();
        update([convertCoinUnitChange]);
      } catch (_) {}
    });
    // app底部tab切换事件监听
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      favLog('[FavListFuture] app底部tab切换，type: ${event.type}, index: ${event.index}', tag: '[FavFutureUI]');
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

    favLog("[FavListFuture] controller onClose");
    // 控制器销毁时同步停掉行情订阅，与现货自选一致，避免订阅残留。
    stopWsFollow();
    _quotaEventSubscription?.cancel();
    _currencyEventSubscription?.cancel();
    _collectEventSubscription?.cancel();
    _loginEventSubscription?.cancel();
    _appTabSubscription?.cancel();
  }

  /// api请求数据
  void refreshData({bool forceRefresh = false, VoidCallback? completeCallback}) {
    favApiLog('[FavListFuture] app底部tab切换，isRefreshing: $isRefreshing, forceRefresh: $forceRefresh');
    if (isRefreshing) {
      return;
    }
    isRefreshing = true;
    try {
      List<Future> futures = [
        _getConvertCoinUnit(),
        _getTypeSymbolList(forceRefresh: forceRefresh),
      ];
      Future.wait(futures).then((value) {
        completeCallback?.call();
        isRefreshing = false;
      });
    } catch (e) {
      isRefreshing = false;
    } finally {
      isRefreshing = false;
    }
  }

  /// 获取交易对信息列表数据
  ///
  /// 多个刷新可能并发（登录、收藏、tab 切换等事件各自触发）。每次加载领一个序号，
  /// 只有最新一次才写入列表，旧请求晚返回时不会覆盖新请求的结果。
  Future<void> _getTypeSymbolList({bool forceRefresh = false}) async {
    final loadSeq = ++_listLoadSeq;
    bool isStale() => loadSeq != _listLoadSeq;
    try {
      final value = await _futuresQuotaRepository.obtainTypeSymbolList(
        quotaBean: MSXQuotaItemModel(id: MSXQuotaItemIdEnum.optional.value),
        uFutures: true,
        isOptional: true,
        currentIndex: 1,
      );
      if (isStale()) return;

      // 交易对和推荐状态先留在本地。行情返回前不写列表，
      // 否则更新的请求失败后，页面会停在没有行情的临时行上。
      final shouldReplace = listData.isEmpty ||
          (value.first != isOptionalEmpty) ||
          (value.second.length != listData.length) ||
          forceRefresh;
      final List<String> recommendations = shouldReplace && value.first == true
          ? value.second.map((e) => e.symbol ?? '').toList()
          : const <String>[];
      //后获取ticker，是否在收藏列表中
      final value2 = await _futuresQuotaRepository.obtainTabSymbolTickers(
        tabList: value.second,
        typeApi: MSXKlineMarketType.uType.futuresTypeApi(),
        isOptional: true,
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
      listData = value2;
      loadFailed = false;
      update([optionalListUpdate]);
    } catch (e, s) {
      logger.e('[FavListFuture] 自选列表加载失败', error: e, stackTrace: s);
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

  /// 获取当前折合币种单位
  Future<void> _getConvertCoinUnit() async {
    _futuresQuotaRepository.obtainConvertCoinUnit().then((value) {
      convertCoinUnit = value;
    }).onError((error, stackTrace) {});
  }

  /// 行情列表排序
  void sortList(MSXQuotaSortTypeEnum type) {
    sortType = type;
    _futuresQuotaRepository
        .sortFuturesQuotaList(listData, sortType, true)
        .then((value) {
      listData = value;
      update([optionalListUpdate]);
    });
  }

  /// 跳转到合约行情一级板块All页面
  void gotoFutureAllTab() {
    eventBus.fire(
      MSXMarketTabSelectEvent(firstTab: "futures", secondTab: "U_BASED", thirdTab: "all"),
      sticky: true,
    );
  }

  /// 批量添加自选
  void mutiAddFavorite() {
    if (addToOptionalSymbolList.isNotEmpty) {
      _futuresQuotaRepository
          .add2FuturesOptional(addToOptionalSymbolList)
          .then((value) {
        eventBus.fire(MSXCollectEvent(page: 'futureList'));
        refreshData(forceRefresh: true);
      });
    }
  }

  /// 置顶
  void singleTop({required String symbol, String? contractType}) {
    List<String>? postList;
    if (MSXUserInfoManager().isLogin()) {
      List<MSXFuturesQuotaListBean?> newList = [];
      var bean = listData.firstOrNullWhere((element) {
        return element.symbol == symbol;
      });
      newList.addAll(listData);
      newList.remove(bean);
      newList.insert(0, bean);
      postList = newList.map((e) => e?.symbol ?? '').toList();
    }

    ///置顶
    _futuresQuotaRepository
        .setSingleDataTopping(
      symbol,
      futuresLastList: postList,
      contractType: contractType,
    )
        .then((value) {
      if (sortType == MSXQuotaSortTypeEnum.none) {
        var bean = listData.firstOrNullWhere((element) {
          return element.symbol == symbol;
        });
        if (bean != null) {
          listData.remove(bean);
          listData.insert(0, bean);
        }
        update([optionalListUpdate]);
        refreshData(forceRefresh: true);
      }
    }).onError((error, stackTrace) => null);
  }

  /// 添加自选
  void addFavorite({
    required BuildContext context,
    required String symbol,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    final successText = context.l10n().collect_success;
    void add() {
      _futuresQuotaRepository
          .setOptional(
        symbol,
        type: 0,
        marketType: MSXKlineMarketType.uType,
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      )
          .then((_) {
        XCMToast.success(successText);
        for (var element in listData) {
          if (element.symbol == symbol) {
            element.isOptional = true;
          }
        }
        eventBus.fire(MSXCollectEvent(page: 'futureList'));
        refreshData();
      });
    }

    // 合约开通判断，开通后执行添加自选
    if (MSXUserInfoManager().isLogin()) {
      doNextIfFuturesOpened(
        context,
        doNext: () => add(),
      );
    } else {
      add();
    }
  }

  /// 删除自选
  /// 是否仅更新收藏状态，true：不删除item   false：删除item
  void deleteFavorite({
    required BuildContext context,
    required String symbol,
    String? contractType,
    String? cnName,
    String? enName,
    bool toggleOnly = false,
  }) {
    final successText = context.l10n().cancel_collect_success;
    _futuresQuotaRepository
        .setOptional(
      symbol,
      type: 1,
      marketType: MSXKlineMarketType.uType,
      contractType: contractType,
      cnName: cnName,
      enName: enName,
    )
        .then((value) {
      XCMToast.success(successText);
      if (toggleOnly) {
        for (var element in listData) {
          if (element.symbol == symbol) {
            element.isOptional = false;
          }
        }
      } else {
        listData.removeWhere((element) => element.symbol == symbol);
      }
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      refreshData();
    }).onError((error, stackTrace) {});
  }

  /// 跳转到自选编辑页面
  void gotoFavoriteEdit({required BuildContext context}) {
    context.push(MSXRouterManifest.editOptionalPage(index: 1));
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
          favWsLog('[FavListFuture] WS订阅: started');
        } else if (!_wsDesired && isWsSubscribed) {
          _tickersRepository.stopTickerFollow();
          isWsSubscribed = false;
          favWsLog('[FavListFuture] WS订阅: stopped');
        }
      } catch (e, stackTrace) {
        logger.e('合约自选行情 WebSocket 订阅切换失败', error: e, stackTrace: stackTrace);
      }
    });
    return _wsOpChain;
  }

  @override
  void didReceiveFuturesTickersData(
    List<MSXTickerModel> data,
    MSXKlineMarketType type,
  ) {
    favWsLog('[FavListFuture] WS数据，收到${data.length}条数据');
    if (listData.isEmpty) {
      return;
    }

    favWsLog('[FavListFuture] WS数据，开始加工接收到的数据');
    _futuresQuotaRepository
        .dealWsTickersDatas(data, listData)
        .then((value) {
      value?.let((self) {
        if (self.isEmpty) {
          return;
        }

        ///排序
        favWsLog('[FavListFuture] WS数据，排序并刷新页面');
        _futuresQuotaRepository
            .sortFuturesQuotaList(value, sortType, true, sortDefault: false)
            .then((value) {
          listData = value;
          update([optionalListUpdate]);
        });
      });
    }).onError((error, stackTrace) {});
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    // 现货回调，不用实现，
  }
}
