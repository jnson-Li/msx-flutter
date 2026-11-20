import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_ranking_follow_gate.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_market_follow.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_ranking_data.dart';
import 'package:msx/msx_quota/msx_widgets/msx_edit_optional_page.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_fav_recommend_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_option_cache_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';

import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_quota_prefs.dart';
import 'package:msx/msx_stocks/msx_mixin/msx_fav_stocks_listener_mixin.dart';

/// 首页榜单所属市场。长按收藏按这个区分币币和 RWA 的接口。
enum MSXHomeRankingMarket { spot, futures, rwaSpot, rwaFutures }

/// 币币榜单的加载动作。
///
/// 正式环境由控制器接到行情仓库。单测通过
/// [MSXMarketRankingListController.forTest] 换成计数桩，失败重试不会打到行情接口。
class MSXHomeCoinRankActions {
  const MSXHomeCoinRankActions({
    required this.retrySpotRanks,
    required this.retryFuturesRanks,
    required this.reloadSpotFavorites,
    required this.reloadFuturesFavorites,
    required this.startFollow,
    required this.stopFollow,
    required this.startRwa,
    required this.stopRwa,
  });

  final void Function() retrySpotRanks;
  final void Function() retryFuturesRanks;
  final void Function() reloadSpotFavorites;
  final void Function() reloadFuturesFavorites;
  final void Function() startFollow;
  final void Function() stopFollow;
  final void Function() startRwa;
  final void Function() stopRwa;
}

/// 长按收藏的读写入口。正式环境接到行情仓库，单测换成计数桩。
class MSXHomeRankFavoriteGateway {
  const MSXHomeRankFavoriteGateway({
    required this.isFavorite,
    required this.changeFavorite,
    required this.pinFavorite,
  });

  final bool Function(MSXHomeRankingMarket market, String symbol) isFavorite;
  final Future<void> Function({
    required String symbol,
    required bool add,
    required MSXHomeRankingMarket market,
    String? contractType,
    String? cnName,
    String? enName,
  }) changeFavorite;
  final Future<void> Function({
    required String symbol,
    required MSXHomeRankingMarket market,
  }) pinFavorite;
}

/// 空态推荐勾选。已选中再点则移除，空交易对不处理。
void msxToggleHomeOptionalSymbol(List<String> selected, String? symbol) {
  if (symbol == null || symbol.isEmpty) {
    return;
  }
  if (selected.contains(symbol)) {
    selected.remove(symbol);
    return;
  }
  selected.add(symbol);
}

/// 链上勾选按合约地址判断是否已选，移除时仍按对象本身删除。
bool msxOnChainOptionalSelected(
  List<MSXOnChainMarketModel> selected,
  MSXOnChainMarketModel bean,
) {
  final address = bean.symbol.contractAddress;
  return selected.any((item) => item.symbol.contractAddress == address);
}

void msxToggleOnChainOptional(
  List<MSXOnChainMarketModel> selected,
  MSXOnChainMarketModel bean,
) {
  if (msxOnChainOptionalSelected(selected, bean)) {
    selected.remove(bean);
    return;
  }
  selected.add(bean);
}

class MSXMarketRankingListController extends GetxController
    with MSXFavStocksListenerMixin
    implements MSXTopMarketNewListener, MSXRwaHomeMarketListener {

  /// 首页榜单一级页签个数：自选、热门、新币、涨幅、跌幅。
  static const int _rankingMainTabCount = 5;

  static const String rankingListBlockUpdate = 'rankingListBlockUpdate';
  static const String rankingListDataUpdate = 'rankingListDataUpdate';
  static const String rankingListHotOnChainDataUpdate =
      'rankingListHotOnChainDataUpdate';
  static const String rankingListOptionalDataUpdate =
      'rankingListOptionalDataUpdate';
  static const String onChainRankingListOptionalDataUpdate =
      'onChainRankingListOptionalDataUpdate';
  static const String multiAddButtonStatusUpdate = 'multiAddButtonStatusUpdate';

  // 股票自选标识
  static const String rankingListStockOptionalDataUpdate =
      'rankingListStockOptionalDataUpdate';

  static const int newestItemCount = 6;
  static const int maxItemCount = 8;

  MSXMarketRankingListController()
      : _silentRetry = MSXHomeSilentRetry(),
        _favoriteGateway = null,
        _multiAddCoin = null,
        _addRwaBatch = null,
        _dismissLoadingOverride = null,
        _reloadRwaSpotQuotes = null,
        _reloadRwaFuturesQuotes = null,
        _reloadRwaSpotFavorites = null,
        _reloadRwaFuturesFavorites = null {
    _topMarketRepository = MSXTopMarketNewRepository(
        itemCount: maxItemCount,
        newestItemCount: newestItemCount,
        delegate: this);
    _rwaFollow = MSXRwaHomeMarketFollow(
      listener: this,
      rankLimit: maxItemCount,
      newestLimit: newestItemCount,
    );
    // 重试和跟随走同一组入口，单测才能替换成不访问接口的计数桩。
    _actions = MSXHomeCoinRankActions(
      retrySpotRanks: _topMarketRepository.retrySpotRanks,
      retryFuturesRanks: _topMarketRepository.retryFuturesRanks,
      reloadSpotFavorites: _topMarketRepository.getSpotOptionSymbolList,
      reloadFuturesFavorites: _topMarketRepository.getFutureOptionSymbolList,
      startFollow: _topMarketRepository.startTopMarketFollow,
      stopFollow: _topMarketRepository.stopTopMarketFollow,
      startRwa: _rwaFollow.start,
      stopRwa: _rwaFollow.stop,
    );
  }

  /// 单测入口。不创建行情仓库和 RWA 跟随，失败重试和长按收藏只打到注入的入口。
  @visibleForTesting
  MSXMarketRankingListController.forTest({
    required MSXHomeCoinRankActions actions,
    MSXHomeSilentRetry? silentRetry,
    MSXHomeRankFavoriteGateway? favoriteGateway,
    bool Function()? isLoggedIn,
    void Function(BuildContext context, VoidCallback doNext)? ensureFuturesOpened,
    void Function(BuildContext context, {required bool add})? showFavoriteResult,
    void Function(BuildContext context, int index)? openEditOptional,
    void Function(List<String> symbols, bool futures)? multiAddCoin,
    Future<void> Function(List<String> symbols, {required bool futures})?
        addRwaBatch,
    void Function()? dismissLoading,
    void Function()? reloadRwaSpotQuotes,
    void Function()? reloadRwaFuturesQuotes,
    void Function()? reloadRwaSpotFavorites,
    void Function()? reloadRwaFuturesFavorites,
  })  : _silentRetry = silentRetry ?? MSXHomeSilentRetry(),
        _actions = actions,
        _favoriteGateway = favoriteGateway,
        _showFavoriteResult = showFavoriteResult,
        _openEditOptional = openEditOptional,
        _multiAddCoin = multiAddCoin,
        _addRwaBatch = addRwaBatch,
        _dismissLoadingOverride = dismissLoading,
        _reloadRwaSpotQuotes = reloadRwaSpotQuotes,
        _reloadRwaFuturesQuotes = reloadRwaFuturesQuotes,
        _reloadRwaSpotFavorites = reloadRwaSpotFavorites,
        _reloadRwaFuturesFavorites = reloadRwaFuturesFavorites {
    if (isLoggedIn != null) {
      _isLoggedIn = isLoggedIn;
    }
    if (ensureFuturesOpened != null) {
      _ensureFuturesOpened = ensureFuturesOpened;
    }
  }

  bool isDataReady = false;
  List<MSXHomeListWidgetModel>? hotSymbols;
  List<MSXHomeListWidgetModel>? newSymbols;
  List<MSXHomeListWidgetModel>? increaseSymbols;
  List<MSXHomeListWidgetModel>? decreaseSymbols;

  List<MSXHomeListWidgetModel>? hotContractSymbols;
  List<MSXHomeListWidgetModel>? increaseContractSymbols;
  List<MSXHomeListWidgetModel>? decreaseContractSymbols;
  List<MSXHomeListWidgetModel>? newContractSymbols;

  List<MSXHomeListWidgetModel>? hotRwaSpotSymbols;
  List<MSXHomeListWidgetModel>? increaseRwaSpotSymbols;
  List<MSXHomeListWidgetModel>? decreaseRwaSpotSymbols;
  List<MSXHomeListWidgetModel>? newRwaSpotSymbols;
  List<MSXHomeListWidgetModel>? newRwaFuturesSymbols;
  List<MSXHomeListWidgetModel>? hotRwaFuturesSymbols;
  List<MSXHomeListWidgetModel>? increaseRwaFuturesSymbols;
  List<MSXHomeListWidgetModel>? decreaseRwaFuturesSymbols;

  List<MSXOnChainMarketModel> hotOnChainList = [];

  late MSXTopMarketNewRepository _topMarketRepository;
  late MSXRwaHomeMarketFollow _rwaFollow;

  String fiatUnit = MSXConvertRepository().getLegalTenderUnit();
  StreamSubscription<dynamic>? fiatStreamSubscription;

  List<MSXSpotQuotaListModel> spotOptionListData = [];
  bool isSpotOptionalEmpty = true;
  bool spotFavoriteSettled = false;
  bool spotFavoriteFailed = false;
  bool spotRankFailed = false;
  List<String> addToOptionalSymbolList = [];

  List<MSXFuturesQuotaListBean> futureOptionListData = [];
  bool isFutureOptionalEmpty = true;
  bool futureFavoriteSettled = false;
  bool futureFavoriteFailed = false;
  bool futuresRankFailed = false;
  List<String> addFutureToOptionalSymbolList = [];

  List<MSXSpotQuotaListModel> rwaSpotOptionListData = [];
  bool isRwaSpotOptionalEmpty = true;
  bool rwaSpotFavoriteReady = false;
  bool rwaSpotFavoriteFailed = false;
  bool rwaSpotRankFailed = false;
  List<String> addRwaSpotToOptionalSymbolList = [];

  List<MSXFuturesQuotaListBean> rwaFutureOptionListData = [];
  bool isRwaFutureOptionalEmpty = true;
  bool rwaFutureFavoriteReady = false;
  bool rwaFutureFavoriteFailed = false;
  bool rwaFuturesRankFailed = false;
  List<String> addRwaFutureToOptionalSymbolList = [];

  List<MSXOnChainMarketModel> _onChainOptionListData = [];
  List<MSXOnChainMarketModel> onChainOptionListViewData = [];
  bool isOnChainOptionalEmpty = true;
  List<MSXOnChainMarketModel> addOnChainToOptionalSymbolList = [];
  bool onChainDataReady = false;

  // 股票自选相关字段
  List<MSXStocksMarketModel> stockOptionListData = [];
  bool isStockOptionalEmpty = true;
  List<String> addStockToOptionalSymbolList = [];
  bool stockDataReady = false;

  int mainTabIndex = 0;

  /// 每个一级页签（自选、热门、新币、涨幅、跌幅）各自选中的二级页签。
  /// 切换一级页签不能清掉其他榜单的选择，回到某个榜单时要还原它上次的二级。
  final List<int> _subTabIndexes = List<int>.filled(_rankingMainTabCount, 0);

  /// 当前一级页签下选中的二级页签。
  int get subTabIndex => subTabIndexFor(mainTabIndex);

  set subTabIndex(int value) {
    _setSubTabIndex(mainTabIndex, value);
  }

  /// 指定一级页签下选中的二级页签；一级索引越界时返回 0。
  int subTabIndexFor(int mainIndex) {
    if (mainIndex < 0 || mainIndex >= _subTabIndexes.length) {
      return 0;
    }
    return _subTabIndexes[mainIndex];
  }

  void _setSubTabIndex(int mainIndex, int value) {
    if (mainIndex < 0 || mainIndex >= _subTabIndexes.length) {
      return;
    }
    _subTabIndexes[mainIndex] = value < 0 ? 0 : value;
  }

  /// 二级胶囊行比原来的 40 高 8，这里一起加上，避免榜单底部溢出。
  double currentHeight = 588;

  bool hasStartTicker = false;

  /// 重装后榜单卡片会重建。旧卡片的停止不能取消新卡片已经发出的加载。
  final MSXHomeRankingFollowGate _followGate = MSXHomeRankingFollowGate();

  /// 首次安装时联网授权、线路配置可能还没就绪，首批请求会立刻失败。
  /// 失败先静默退避重试，保持骨架屏；次数用完才展示失败态和重试按钮。
  final MSXHomeSilentRetry _silentRetry;

  /// 币币榜单的重试和跟随入口。正式构造函数接到行情仓库。
  late final MSXHomeCoinRankActions _actions;

  /// 长按收藏入口。为空时走行情仓库；单测注入后不访问收藏接口。
  final MSXHomeRankFavoriteGateway? _favoriteGateway;

  bool Function() _isLoggedIn = () => MSXUserInfoManager().isLogin();

  void Function(BuildContext context, VoidCallback doNext) _ensureFuturesOpened =
      (context, doNext) {
    doNextIfFuturesOpened(
      context,
      copyTradeType: MSXCopyTradeType.futures,
      doNext: doNext,
    );
  };

  void Function(BuildContext context, {required bool add})? _showFavoriteResult;
  void Function(BuildContext context, int index)? _openEditOptional;
  final void Function(List<String> symbols, bool futures)? _multiAddCoin;
  final Future<void> Function(List<String> symbols, {required bool futures})?
      _addRwaBatch;
  final void Function()? _dismissLoadingOverride;

  /// 单测替换 RWA 重拉。为空时仍走 [_rwaFollow]，正式环境不会注入。
  final void Function()? _reloadRwaSpotQuotes;
  final void Function()? _reloadRwaFuturesQuotes;
  final void Function()? _reloadRwaSpotFavorites;
  final void Function()? _reloadRwaFuturesFavorites;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  static const _spotRankKey = 'spotRank';
  static const _futuresRankKey = 'futuresRank';
  static const _spotFavoriteKey = 'spotFavorite';
  static const _futuresFavoriteKey = 'futuresFavorite';
  static const _rwaSpotRankKey = 'rwaSpotRank';
  static const _rwaFuturesRankKey = 'rwaFuturesRank';
  static const _rwaSpotFavoriteKey = 'rwaSpotFavorite';
  static const _rwaFuturesFavoriteKey = 'rwaFuturesFavorite';

  /// 登记失败并安排静默重试。返回 true 时界面继续显示骨架屏。
  /// 重试只在首页仍可见时执行，离开首页后由重新进入时的整体加载接管。
  bool _retrySilently(String key, void Function() retry) {
    return _silentRetry.onFailure(key, () {
      if (_followGate.isRunning) {
        retry();
      }
    });
  }

  @override
  void onInit() {
    super.onInit();
    // 网络从不可用变为可用（例如用户刚允许联网）时，立刻重试等待中的请求。
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        _silentRetry.retryPendingNow();
      }
    });
    fiatStreamSubscription = eventBus.on<MSXCurrencyEvent>().listen((dynamic) {
      fiatUnit = MSXConvertRepository().getLegalTenderUnit();
      update([
        rankingListDataUpdate,
        rankingListHotOnChainDataUpdate,
        rankingListOptionalDataUpdate,
        onChainRankingListOptionalDataUpdate,
        rankingListStockOptionalDataUpdate
      ]);
    });
  }

  bool hasNewComing() {
    bool upcoming(List<MSXHomeListWidgetModel>? list) {
      return list?.any((item) => item.isUpcoming == true) == true;
    }

    return upcoming(newSymbols) || upcoming(newRwaSpotSymbols);
  }

  @override
  void onClose() {
    _actions.stopRwa();
    _silentRetry.dispose();
    _connectivitySubscription?.cancel();
    super.onClose();
    fiatStreamSubscription?.cancel();
  }

  @override
  void didReceiveTopMarketData({
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
    List<MSXHomeListWidgetModel>? newestFutures,
  }) {
    if (hot != null) {
      spotRankFailed = false;
      _silentRetry.onSuccess(_spotRankKey);
    }
    if (hotFutures != null) {
      futuresRankFailed = false;
      _silentRetry.onSuccess(_futuresRankKey);
    }
    hotSymbols = hot;
    newSymbols = newest;
    increaseSymbols = up;
    decreaseSymbols = down;
    hotContractSymbols = hotFutures;
    increaseContractSymbols = upFutures;
    decreaseContractSymbols = downFutures;
    newContractSymbols = newestFutures;
    isDataReady = true;
    update([rankingListDataUpdate]);
  }

  @override
  void didFailHomeSpotRanks() {
    if (hotSymbols != null) {
      return;
    }
    if (_retrySilently(_spotRankKey, _actions.retrySpotRanks)) {
      return;
    }
    spotRankFailed = true;
    update([rankingListDataUpdate]);
  }

  @override
  void didFailHomeFuturesRanks() {
    if (hotContractSymbols != null) {
      return;
    }
    if (_retrySilently(_futuresRankKey, _actions.retryFuturesRanks)) {
      return;
    }
    futuresRankFailed = true;
    update([rankingListDataUpdate]);
  }

  @override
  void didFailHomeSpotFavorites() {
    if (spotFavoriteSettled && spotOptionListData.isNotEmpty) {
      return;
    }
    if (_retrySilently(_spotFavoriteKey, _actions.reloadSpotFavorites)) {
      return;
    }
    spotFavoriteFailed = true;
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didFailHomeFutureFavorites() {
    if (futureFavoriteSettled && futureOptionListData.isNotEmpty) {
      return;
    }
    if (_retrySilently(_futuresFavoriteKey, _actions.reloadFuturesFavorites)) {
      return;
    }
    futureFavoriteFailed = true;
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didReceiveRwaSpotRankings(MSXRwaHomeSpotRanks ranks) {
    rwaSpotRankFailed = false;
    _silentRetry.onSuccess(_rwaSpotRankKey);
    hotRwaSpotSymbols = ranks.hot;
    increaseRwaSpotSymbols = ranks.up;
    decreaseRwaSpotSymbols = ranks.down;
    newRwaSpotSymbols = ranks.newest;
    update([rankingListDataUpdate]);
  }

  @override
  void didFailRwaSpotRanks() {
    if (hotRwaSpotSymbols != null) {
      return;
    }
    if (_retrySilently(_rwaSpotRankKey, () {
      _runRwaReload(_reloadRwaSpotQuotes, () => _rwaFollow.reloadSpotQuotes());
    })) {
      return;
    }
    rwaSpotRankFailed = true;
    update([rankingListDataUpdate]);
  }

  @override
  void didReceiveRwaFuturesRankings(MSXRwaHomeFuturesRanks ranks) {
    rwaFuturesRankFailed = false;
    _silentRetry.onSuccess(_rwaFuturesRankKey);
    hotRwaFuturesSymbols = ranks.hot;
    increaseRwaFuturesSymbols = ranks.up;
    decreaseRwaFuturesSymbols = ranks.down;
    newRwaFuturesSymbols = ranks.newest;
    update([rankingListDataUpdate]);
  }

  @override
  void didFailRwaFuturesRanks() {
    if (hotRwaFuturesSymbols != null) {
      return;
    }
    if (_retrySilently(_rwaFuturesRankKey, () {
      _runRwaReload(
        _reloadRwaFuturesQuotes,
        () => _rwaFollow.reloadFuturesQuotes(),
      );
    })) {
      return;
    }
    rwaFuturesRankFailed = true;
    update([rankingListDataUpdate]);
  }

  @override
  void didReceiveRwaSpotFavorites(
    List<MSXSpotQuotaListModel> list,
    bool isOptionalEmpty,
  ) {
    _applyFavoriteSelection(
      previous: rwaSpotOptionListData.map((item) => item.symbol ?? ''),
      next: list.map((item) => item.symbol ?? ''),
      isOptionalEmpty: isOptionalEmpty,
      selected: addRwaSpotToOptionalSymbolList,
    );
    rwaSpotOptionListData = list;
    isRwaSpotOptionalEmpty = isOptionalEmpty;
    rwaSpotFavoriteReady = true;
    rwaSpotFavoriteFailed = false;
    _silentRetry.onSuccess(_rwaSpotFavoriteKey);
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didFailRwaSpotFavorites() {
    if (rwaSpotFavoriteReady) {
      return;
    }
    if (_retrySilently(_rwaSpotFavoriteKey, () {
      _runRwaReload(
        _reloadRwaSpotFavorites,
        () => _rwaFollow.reloadSpotFavorites(),
      );
    })) {
      return;
    }
    rwaSpotFavoriteFailed = true;
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didReceiveRwaFuturesFavorites(
    List<MSXFuturesQuotaListBean> list,
    bool isOptionalEmpty,
  ) {
    _applyFavoriteSelection(
      previous: rwaFutureOptionListData.map((item) => item.symbol ?? ''),
      next: list.map((item) => item.symbol ?? ''),
      isOptionalEmpty: isOptionalEmpty,
      selected: addRwaFutureToOptionalSymbolList,
    );
    rwaFutureOptionListData = list;
    isRwaFutureOptionalEmpty = isOptionalEmpty;
    rwaFutureFavoriteReady = true;
    rwaFutureFavoriteFailed = false;
    _silentRetry.onSuccess(_rwaFuturesFavoriteKey);
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didFailRwaFuturesFavorites() {
    if (rwaFutureFavoriteReady) {
      return;
    }
    if (_retrySilently(_rwaFuturesFavoriteKey, () {
      _runRwaReload(
        _reloadRwaFuturesFavorites,
        () => _rwaFollow.reloadFuturesFavorites(),
      );
    })) {
      return;
    }
    rwaFutureFavoriteFailed = true;
    update([rankingListOptionalDataUpdate]);
  }

  /// 先走单测注入的重拉。没有注入时才调用正式跟随，避免提前读取未初始化字段。
  void _runRwaReload(void Function()? injected, void Function() follow) {
    if (injected != null) {
      injected();
      return;
    }
    follow();
  }

  /// 把还停在失败空态的首页榜单再拉一次。已经有数据的榜单不动。
  void retryHomeMarket() {
    if (spotRankFailed) {
      spotRankFailed = false;
      _actions.retrySpotRanks();
    }
    if (futuresRankFailed) {
      futuresRankFailed = false;
      _actions.retryFuturesRanks();
    }
    if (spotFavoriteFailed) {
      spotFavoriteFailed = false;
      _actions.reloadSpotFavorites();
    }
    if (futureFavoriteFailed) {
      futureFavoriteFailed = false;
      _actions.reloadFuturesFavorites();
    }
    // 回调包一层，未注入时才读取 RWA 跟随，单测不会碰到未初始化的仓库。
    if (rwaSpotRankFailed) {
      rwaSpotRankFailed = false;
      _runRwaReload(
        _reloadRwaSpotQuotes,
        () => _rwaFollow.reloadSpotQuotes(),
      );
    }
    if (rwaFuturesRankFailed) {
      rwaFuturesRankFailed = false;
      _runRwaReload(
        _reloadRwaFuturesQuotes,
        () => _rwaFollow.reloadFuturesQuotes(),
      );
    }
    if (rwaSpotFavoriteFailed) {
      rwaSpotFavoriteFailed = false;
      _runRwaReload(
        _reloadRwaSpotFavorites,
        () => _rwaFollow.reloadSpotFavorites(),
      );
    }
    if (rwaFutureFavoriteFailed) {
      rwaFutureFavoriteFailed = false;
      _runRwaReload(
        _reloadRwaFuturesFavorites,
        () => _rwaFollow.reloadFuturesFavorites(),
      );
    }
    update([rankingListDataUpdate, rankingListOptionalDataUpdate]);
  }

  /// 行情推送只改价格时保留用户已经勾掉的推荐。交易对集合变了才重新全选。
  void _applyFavoriteSelection({
    required Iterable<String> previous,
    required Iterable<String> next,
    required bool isOptionalEmpty,
    required List<String> selected,
  }) {
    final nextSymbols = next.where((symbol) => symbol.isNotEmpty).toList();
    if (!isOptionalEmpty) {
      selected.clear();
      return;
    }
    if (_sameSymbols(previous, nextSymbols)) {
      return;
    }
    selected
      ..clear()
      ..addAll(nextSymbols);
  }

  bool _sameSymbols(Iterable<String> previous, List<String> next) {
    final left = previous.where((symbol) => symbol.isNotEmpty).toList();
    if (left.length != next.length) {
      return false;
    }
    for (var i = 0; i < left.length; i++) {
      if (left[i] != next[i]) {
        return false;
      }
    }
    return true;
  }

  /// 首页可见时占住订阅。已经在拉列表时不重开，避免把第一次请求取消。
  int beginTopMarketFollow() {
    final ticket = _followGate.begin();
    if (!ticket.shouldStart) {
      return ticket.generation;
    }
    hasStartTicker = true;
    // 新一轮加载重新享有完整的静默重试次数。
    _silentRetry.reset();
    // loadOnChainHotList();
    // loadOnChainFavoritesData();
    // loadStockFavoritesData();
    _actions.startFollow();
    _actions.startRwa();
    return ticket.generation;
  }

  /// 离开首页时停止。代数对不上说明已经有新的榜单在拉，这次停止作废。
  void endTopMarketFollow(int generation) {
    if (!_followGate.end(generation)) {
      return;
    }
    hasStartTicker = false;
    _silentRetry.reset();
    _actions.stopFollow();
    _actions.stopRwa();
  }

  /// 新币倒计时结束时重拉。代次不变，页面离开时仍能停掉这次订阅。
  void restartTopMarketFollow() {
    if (!_followGate.isRunning) {
      beginTopMarketFollow();
      return;
    }
    _actions.stopFollow();
    _actions.stopRwa();
    hasStartTicker = true;
    _actions.startFollow();
    _actions.startRwa();
  }

  void startTopMarketFollow() {
    beginTopMarketFollow();
  }

  void stopTopMarketFollow() {
    endTopMarketFollow(_followGate.generation);
  }

  @override
  void onFavStockListChanged() {
    // loadStockFavoritesData();
  }

  Future<void> loadOnChainHotList() async {
    Map<String, dynamic> map = {};
    map['pageNum'] = 1;
    map['pageSize'] = maxItemCount;
    map['chain'] = MSXListChainType.all.chainName;
    map['type'] = MSXListType.hot.name;
    map['interval'] = MSXOnChainInterval.hour4.key;

    MSXOnChainQuotaList? result = await MSXOnChainQuotaApi.getQuotaLists(map);

    hotOnChainList.clear();
    if (result?.items?.isNotEmpty ?? false) {
      hotOnChainList
          .addAll(MSXOnChainDataManager().mapToMarketList(result!.items ?? []));
    }
    update([rankingListHotOnChainDataUpdate]);
  }

  @override
  void didReceiveHomeSpotFavorites(
      List<MSXSpotQuotaListModel> spotList, bool isSpotEmpty) {
    spotOptionListData = spotList;
    isSpotOptionalEmpty = isSpotEmpty;
    spotFavoriteSettled = true;
    spotFavoriteFailed = false;
    _silentRetry.onSuccess(_spotFavoriteKey);
    if (isSpotEmpty == true) {
      var addToOptionalList = spotList.map((e) => e.symbol ?? '');
      addToOptionalSymbolList.clear();
      addToOptionalSymbolList.addAll(addToOptionalList);
    }
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didReceiveHomeFutureFavorites(
      List<MSXFuturesQuotaListBean> futureList, bool isFuturesEmpty) {
    futureOptionListData = futureList;
    isFutureOptionalEmpty = isFuturesEmpty;
    futureFavoriteSettled = true;
    futureFavoriteFailed = false;
    _silentRetry.onSuccess(_futuresFavoriteKey);

    if (isFuturesEmpty == true) {
      var addToOptionalList = futureList.map((e) => e.symbol ?? '');
      addFutureToOptionalSymbolList.clear();
      addFutureToOptionalSymbolList.addAll(addToOptionalList);
    }
    update([rankingListOptionalDataUpdate]);
  }

  Future<void> loadOnChainFavoritesData() async {
    favApiLog("[FavOnChain-Home] 获取自选数据，开始");
    _onChainOptionListData.clear();
    if (MSXUserInfoManager().isLogin()) {
      Map<String, dynamic> map = {};
      map['chain'] = 'all';
      List<MSXOnChainQuotaModel>? result =
          await MSXOnChainQuotaApi.getOptionalQuotaLists(map);
      favApiLog(
          "[FavOnChain-Home] 用户已登录，从接口获取自选数据，result：${result?.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
      if (result?.isNotEmpty ?? false) {
        _onChainOptionListData.clear();
        _onChainOptionListData.addAll(MSXOnChainDataManager()
            .mapToMarketList(result!, isFavorite: true)
            .take(maxItemCount));
      }
    } else {
      // 1. 从本地取出未登录状态下的自选代币数据
      List<MSXOptionalSymbolCacheModel> cacheList =
          await MSXOnChainQuotaPrefs.getOptionalSymbol();
      favApiLog(
          "[FavOnChain-Home] 未登录，从本地获取自选数据，result：${cacheList.map((e) => "${e.symbol}: ${e.address}").toList().join(', ')}");
      if (cacheList.isNotEmpty) {
        List<Map<String, dynamic>> tokens = [];
        cacheList.take(maxItemCount).forEach((e) {
          Map<String, dynamic> token = e.toJson();
          tokens.add(token);
        });
        List<MSXOnChainQuotaModel>? result =
            await MSXOnChainQuotaApi.getBatchQuotaLists(
          params: {"tokens": tokens},
        );
        if (result != null && result.isNotEmpty) {
          favApiLog(
              "[FavOnChain-Home] 未登录，通过本地自选数据获取最新的代币信息，result：${result.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
          _onChainOptionListData.clear();
          _onChainOptionListData.addAll(MSXOnChainDataManager()
              .mapToMarketList(result, isFavorite: true)
              .take(maxItemCount));
        }
      }
    }
    favApiLog(
        "[FavOnChain-Home] 获取自选数据，结束，已添加的自选代币数量为：${_onChainOptionListData.length}");

    if (_onChainOptionListData.isEmpty) {
      favApiLog("[FavOnChain-Home] 开始请求默认推荐的自选代币信息");
      List<MSXOnChainFavRecommendModel> result =
          await MSXOnChainQuotaApi.getOptionRecommend();
      List<MSXOnChainQuotaModel> wrapperRes = result.map((e) {
        return e.toQuotaModel();
      }).toList();
      if (wrapperRes.isNotEmpty) {
        _onChainOptionListData.addAll(MSXOnChainDataManager().mapToMarketList(
          wrapperRes,
          isFavorite: false,
        ));
      }
      isOnChainOptionalEmpty = true;
      addOnChainToOptionalSymbolList.clear();
      addOnChainToOptionalSymbolList.addAll(_onChainOptionListData);
      favApiLog(
          "[FavOnChain-Home] 推荐的自选代币：${_onChainOptionListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    } else {
      isOnChainOptionalEmpty = false;
      _onChainOptionListData.forEach((e) {
        e.isFavorite.value = true;
      });
      favApiLog(
          "[FavOnChain-Home] 已添加的自选代币：${_onChainOptionListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    }
    onChainOptionListViewData.clear();
    onChainOptionListViewData.addAll(_onChainOptionListData);
    onChainDataReady = true;
    update([onChainRankingListOptionalDataUpdate]);
  }

  // 股票排行自选数据
  Future<void> loadStockFavoritesData() async {
    try {
      if (stocksDataController.stockSymbolList.isEmpty) {
        // 暂时没有股票交易对列表数据
        stockDataReady = false;
      } else {
        if (favStockController.listData.isNotEmpty) {
          stockOptionListData
            ..clear()
            ..addAll(favStockController.listData.take(maxItemCount));
          isStockOptionalEmpty = false;
        } else {
          if (favStockController.top6StocksData.isNotEmpty) {
            stockOptionListData
              ..clear()
              ..addAll(favStockController.top6StocksData);
            addStockToOptionalSymbolList
              ..clear()
              ..addAll(favStockController.top6StocksData
                  .map((e) => e.symbol.symbol ?? '')
                  .where((s) => s.isNotEmpty));
          }
          isStockOptionalEmpty = true;
        }

        stockDataReady = true;
      }
    } catch (e) {
      stockDataReady = false;
    }

    update([rankingListStockOptionalDataUpdate]);
  }

  /// 记住一级页签和（可选的）当前一级页签下的二级页签。
  ///
  /// 与行情页一致：只在内存里保持，页面和控制器存活期间切走再切回能还原，
  /// 不写本地缓存，冷启动后回到第一个页签。传入的 [subIndex] 只写入当前一级页签
  /// 对应的位置，其他榜单的二级选择保持不变。
  Future<void> saveTabIndex(int? mainIndex, int? subIndex) async {
    if (mainIndex != null) {
      this.mainTabIndex = mainIndex;
    }
    if (subIndex != null) {
      this.subTabIndex = subIndex;
    }
  }

  /// 记住指定一级页签下的二级页签，不改变当前一级页签。
  ///
  /// 二级 Tab 的监听用它写入自己所属的榜单，避免一级刚切换时把新选择写到别的榜单。
  Future<void> saveSubTabIndex(int mainIndex, int subIndex) async {
    _setSubTabIndex(mainIndex, subIndex);
  }

  void multiAddFavorite(int tab) {
    if (tab == 0) {
      if (addToOptionalSymbolList.isNotEmpty) {
        _submitCoinFavorites(addToOptionalSymbolList, false);
      }
    } else if (tab == 1) {
      if (addFutureToOptionalSymbolList.isNotEmpty) {
        _submitCoinFavorites(addFutureToOptionalSymbolList, true);
      }
    } else if (tab == 2 || tab == 3) {
      // 股票和链上的一键添加暂未接上，避免误打到币币接口。
      return;
    } else if (tab == 4) {
      _addRwaFavorites(addRwaSpotToOptionalSymbolList, futures: false);
    } else if (tab == 5) {
      _addRwaFavorites(addRwaFutureToOptionalSymbolList, futures: true);
    }
  }

  void _submitCoinFavorites(List<String> symbols, bool futures) {
    final override = _multiAddCoin;
    if (override != null) {
      override(symbols, futures);
      return;
    }
    _topMarketRepository.multiAddFavorite(symbols, futures);
  }

  void _dismissBatchLoading() {
    final override = _dismissLoadingOverride;
    if (override != null) {
      override();
      return;
    }
    MSXLoading.dismiss();
  }

  /// 空态里勾选的 RWA 交易对按收藏顺序整表保存，和行情自选的一键添加一致。
  Future<void> _addRwaFavorites(
    List<String> symbols, {
    required bool futures,
  }) async {
    if (symbols.isEmpty) {
      _dismissBatchLoading();
      return;
    }
    try {
      final override = _addRwaBatch;
      if (override != null) {
        await override(symbols, futures: futures);
      } else if (futures) {
        await _rwaFollow.addFuturesFavorites(symbols);
      } else {
        await _rwaFollow.addSpotFavorites(symbols);
      }
    } catch (error, stackTrace) {
      logger.e('RWA首页批量收藏失败', error: error, stackTrace: stackTrace);
    } finally {
      _dismissBatchLoading();
    }
  }

  void onSymbolLongPress({
    required BuildContext context,
    required LongPressStartDetails details,
    required String symbol,
    required bool isFuture,
    required bool isOptionalTab,
    String? contractType,
    String? cnName,
    String? enName,
    MSXHomeRankingMarket? market,
  }) {
    if (symbol.isEmpty) {
      return;
    }
    final resolved =
        market ?? (isFuture ? MSXHomeRankingMarket.futures : MSXHomeRankingMarket.spot);
    final itemTop = details.globalPosition.dy - details.localPosition.dy;
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    final top = itemTop - statusBarHeight;

    showSpotItemSelectedDialog(
      context: context,
      isOptionalPage: isOptionalTab,
      isAddOptional: longPressOffersAdd(
        isOptionalTab: isOptionalTab,
        symbol: symbol,
        isFuture: isFuture,
        market: resolved,
      ),
      symbol: symbol,
      top: top,
    ).then((value) {
      applyLongPressMenu(
        context: context,
        symbol: symbol,
        isFuture: isFuture,
        market: resolved,
        menuResult: value == null ? null : Map<String, dynamic>.from(value as Map),
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      );
    });
  }

  /// 自选页长按只提供取消。其他页按当前是否已收藏决定弹出添加还是取消。
  @visibleForTesting
  bool longPressOffersAdd({
    required bool isOptionalTab,
    required String symbol,
    required bool isFuture,
    MSXHomeRankingMarket? market,
  }) {
    if (isOptionalTab) {
      return false;
    }
    final resolved =
        market ?? (isFuture ? MSXHomeRankingMarket.futures : MSXHomeRankingMarket.spot);
    return !_isFavorite(resolved, symbol);
  }

  /// 把长按菜单的选择交给收藏、置顶或编辑页。空交易对和点空白关闭都不操作。
  @visibleForTesting
  void applyLongPressMenu({
    required BuildContext context,
    required String symbol,
    required bool isFuture,
    Map<String, dynamic>? menuResult,
    MSXHomeRankingMarket? market,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    if (symbol.isEmpty || menuResult == null) {
      return;
    }
    final valueAs = menuResult['item'] as List<dynamic>;
    final resolved =
        market ?? (isFuture ? MSXHomeRankingMarket.futures : MSXHomeRankingMarket.spot);
    _dealFavoriteAction(
      context: context,
      itemId: valueAs[1] as int,
      symbol: '${valueAs[0]}',
      add: valueAs[2] == true,
      isFuture: resolved == MSXHomeRankingMarket.futures ||
          resolved == MSXHomeRankingMarket.rwaFutures,
      market: resolved,
      contractType: contractType,
      cnName: cnName,
      enName: enName,
    );
  }

  bool _isFavorite(MSXHomeRankingMarket market, String symbol) {
    final gateway = _favoriteGateway;
    if (gateway != null) {
      return gateway.isFavorite(market, symbol);
    }
    switch (market) {
      case MSXHomeRankingMarket.spot:
        return _topMarketRepository.isSpotFavorite(symbol);
      case MSXHomeRankingMarket.futures:
        return _topMarketRepository.isFutureFavorite(symbol);
      case MSXHomeRankingMarket.rwaSpot:
        return _rwaFollow.isSpotFavorite(symbol);
      case MSXHomeRankingMarket.rwaFutures:
        return _rwaFollow.isFuturesFavorite(symbol);
    }
  }

  void _dealFavoriteAction({
    required BuildContext context,
    required int itemId,
    required String symbol,
    required bool add,
    required bool isFuture,
    String? contractType,
    String? cnName,
    String? enName,
    MSXHomeRankingMarket? market,
  }) {
    final resolved =
        market ?? (isFuture ? MSXHomeRankingMarket.futures : MSXHomeRankingMarket.spot);
    switch (itemId) {
      case 0:
        _changeFavorite(
          context: context,
          symbol: symbol,
          add: add,
          market: resolved,
          contractType: contractType,
          cnName: cnName,
          enName: enName,
        );
        break;
      case 1:
        _pinFavorite(symbol: symbol, market: resolved);
        break;
      case 2:
        _changeFavorite(
          context: context,
          symbol: symbol,
          add: false,
          market: resolved,
          contractType: contractType,
          cnName: cnName,
          enName: enName,
        );
        break;
      case 3:
        final openEdit = _openEditOptional;
        final index = _editOptionalIndex(resolved);
        if (openEdit != null) {
          openEdit(context, index);
        } else {
          context.push(MSXRouterManifest.editOptionalPage(index: index));
        }
        break;
    }
  }

  int _editOptionalIndex(MSXHomeRankingMarket market) {
    switch (market) {
      case MSXHomeRankingMarket.spot:
        return MSXEditOptionalTabIndex.spot;
      case MSXHomeRankingMarket.futures:
        return MSXEditOptionalTabIndex.futures;
      case MSXHomeRankingMarket.rwaSpot:
        return MSXEditOptionalTabIndex.rwaSpot;
      case MSXHomeRankingMarket.rwaFutures:
        return MSXEditOptionalTabIndex.rwaFutures;
    }
  }

  void _changeFavorite({
    required BuildContext context,
    required String symbol,
    required bool add,
    required MSXHomeRankingMarket market,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    void doChange() {
      final future = _changeFavoriteRequest(
        symbol: symbol,
        add: add,
        market: market,
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      );
      future.then((_) {
        final showResult = _showFavoriteResult;
        if (showResult != null) {
          showResult(context, add: add);
        } else {
          XCMToast.success(
            add
                ? context.l10n().collect_success
                : context.l10n().cancel_collect_success,
          );
        }
        if (market == MSXHomeRankingMarket.spot ||
            market == MSXHomeRankingMarket.futures) {
          eventBus.fire(MSXCollectEvent(
            page: market == MSXHomeRankingMarket.futures
                ? 'futureList'
                : 'spotList',
          ));
        }
      }).onError((error, stackTrace) {
        logger.e('$error');
      });
    }

    if (market == MSXHomeRankingMarket.futures && add && _isLoggedIn()) {
      _ensureFuturesOpened(context, doChange);
      return;
    }
    doChange();
  }

  /// RWA 收藏走各自的 assetType，成功后由收藏事件刷新首页自选，这里不再发币币事件。
  Future<void> _changeFavoriteRequest({
    required String symbol,
    required bool add,
    required MSXHomeRankingMarket market,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    final gateway = _favoriteGateway;
    if (gateway != null) {
      return gateway.changeFavorite(
        symbol: symbol,
        add: add,
        market: market,
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      );
    }
    switch (market) {
      case MSXHomeRankingMarket.spot:
        return _topMarketRepository.changeSpotFavorite(symbol, add: add);
      case MSXHomeRankingMarket.futures:
        return _topMarketRepository.changeFutureFavorite(
          symbol,
          add: add,
          contractType: contractType,
          cnName: cnName,
          enName: enName,
        );
      case MSXHomeRankingMarket.rwaSpot:
        return _rwaFollow.changeSpotFavorite(symbol, add: add);
      case MSXHomeRankingMarket.rwaFutures:
        return _rwaFollow.changeFuturesFavorite(symbol, add: add);
    }
  }

  void _pinFavorite({
    required String symbol,
    required MSXHomeRankingMarket market,
  }) {
    final gateway = _favoriteGateway;
    final Future<void> future;
    if (gateway != null) {
      future = gateway.pinFavorite(symbol: symbol, market: market);
    } else {
      future = _pinFavoriteRequest(symbol: symbol, market: market);
    }
    future.onError((error, stackTrace) {
      logger.e('$error');
    });
  }

  Future<void> _pinFavoriteRequest({
    required String symbol,
    required MSXHomeRankingMarket market,
  }) {
    switch (market) {
      case MSXHomeRankingMarket.spot:
        return _topMarketRepository.pinSpotFavorite(symbol);
      case MSXHomeRankingMarket.futures:
        return _topMarketRepository.pinFutureFavorite(symbol);
      case MSXHomeRankingMarket.rwaSpot:
        return _rwaFollow.pinSpotFavorite(symbol);
      case MSXHomeRankingMarket.rwaFutures:
        return _rwaFollow.pinFuturesFavorite(symbol);
    }
  }

  // 新增股票批量添加自选方法
  Future<void> _addStockFavorites(List<String> symbols) async {
    try {
      MSXFavStockController stockController = favStockController;
      await stockController.patchAddFavorite(symbols);
      // 重新加载数据
      await loadStockFavoritesData();
    } catch (e) {}
  }

  /// 更新一键添加的按钮状态，没有选中的代币时按钮置灰
  void updateMultiAddButtonStatus() {
    update([multiAddButtonStatusUpdate]);
  }

  /// OnChain批量添加自选方法
  Future<void> _addOnChainFavorites() async {
    MSXLoading.show();
    try {
      if (addOnChainToOptionalSymbolList.isNotEmpty) {
        if (MSXUserInfoManager().isLogin()) {
          favLog(
              "[FavOnChain-Home] 已登录，调用api批量添加：${addOnChainToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<Map<String, dynamic>> symbols = [];
          addOnChainToOptionalSymbolList.forEach((e) {
            Map<String, dynamic> map = {};
            map['chain'] = e.symbol.chain;
            map['address'] = e.symbol.contractAddress;
            map['symbol'] = e.symbol.symbol;
            symbols.add(map);
          });
          Map<String, dynamic> params = {'items': symbols};
          await MSXOnChainQuotaApi.addOptionList(params);
        } else {
          favLog(
              "[FavOnChain-Home] 未登录，调用api批量添加：${addOnChainToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<MSXOptionalSymbolCacheModel> symbolList = [];
          addOnChainToOptionalSymbolList.forEach((e) {
            symbolList
                .add(MSXOptionalSymbolCacheModel.fromQuotaModel(e.symbol));
          });
          MSXOnChainQuotaPrefs.updateOptionalList(symbolList);
        }
        await loadOnChainFavoritesData();
      } else {
        favLog("[FavOnChain-Home] 待批量添加的代币为空");
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  void _calcHeight() {
    double height = 0;
    double subBarHeight = 48;
    double titleHeight = 24;
    double itemHeight = 60;
    double moreHeight = 36;
    switch (mainTabIndex) {
      case 0:
        height += subBarHeight;
        if (subTabIndex == 0) {
          if (isSpotOptionalEmpty) {
            int row = (spotOptionListData.length / 2).round();
            height += row * (86 + 8);
            height += 8;
            height += 40;
            height += 32;
          } else {
            height += titleHeight;
            height += spotOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else if (subTabIndex == 1) {
          if (isFutureOptionalEmpty) {
            int row = (futureOptionListData.length / 2).round();
            height += row * (86 + 8);
            height += 8;
            height += 40;
            height += 32;
          } else {
            height += titleHeight;
            height += futureOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else if (subTabIndex == 2) {
          // 新增股票自选高度计算
          if (isStockOptionalEmpty) {
            int row = (stockOptionListData.length / 2).round();
            height += row * (86 + 8);
            height += 8;
            height += 40;
            height += 32;
          } else {
            height += titleHeight;
            height += stockOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else {
          if (_onChainOptionListData.isEmpty) {
            height += 110;
            height += 40;
            height += 16;
          } else {
            height += titleHeight;
            height += _onChainOptionListData.length * itemHeight;
            height += moreHeight;
          }
        }
        break;
      case 1:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (hotSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (hotContractSymbols?.length ?? 0) * itemHeight;
        } else {
          height += hotOnChainList.length * itemHeight;
        }
        height += moreHeight;
        break;
      case 2:
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (newSymbols?.length ?? 0) * itemHeight;
        }
        if (newSymbols?.firstWhereOrNull((e) => e.isUpcoming == true) != null) {
          height += 24;
        }

        height += moreHeight;
        break;
      case 3:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (increaseSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (increaseContractSymbols?.length ?? 0) * itemHeight;
        }
        height += moreHeight;
        break;
      case 4:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (decreaseSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (decreaseContractSymbols?.length ?? 0) * itemHeight;
        }
        height += moreHeight;
        break;
    }

    if (currentHeight != height) {
      currentHeight = height;
      update([rankingListBlockUpdate]);
    }
  }
}
