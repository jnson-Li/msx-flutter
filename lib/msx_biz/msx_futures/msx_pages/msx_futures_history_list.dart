import 'dart:async';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_widgets/msx_date_filter_view.dart';
import 'package:msx/msx_widgets/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_scope.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_extension/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_order_symbol_select_dialog.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_balance_bills.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_balance_bills_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_deleverage_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_tpsl_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_track_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_position_history_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_screen_view.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_limit_detail.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_stopPL_detail.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_track_detail.dart';

final currentTotalProvider = StateProvider((ref) => 0);

class MSXJCFuturesHistoryList extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryList({
    super.key,
    required this.pageType,
    required this.coinType,
    required this.controller,
  });

  //
  final MSXJCHistoryPageType pageType;
  //
  final MSXKlineMarketType coinType;
  //
  final MSXScreenController controller;

  @override
  ConsumerState<MSXJCFuturesHistoryList> createState() => MSX_JCFuturesHistoryListState();
}

//cici: refresh page
class MSX_JCFuturesHistoryListState extends ConsumerState<MSXJCFuturesHistoryList>
    with LifecycleAware, LifecycleMixin
    implements MSXFuturesUserListener {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXJCHistoryPageType get _pageType {
    return widget.pageType;
  }

  bool get _usesUnifiedHistory => _coinType == MSXKlineMarketType.uType ||
      _coinType == MSXKlineMarketType.rwaFutures;

  bool get _mergeOrders => _usesUnifiedHistory &&
      (_pageType == MSXJCHistoryPageType.current ||
          _pageType == MSXJCHistoryPageType.history);

  Map<String, MSXFuturesSymbolModel> _contractsFor(MSXKlineMarketType market) => {
    for (final symbol in MSXFuturesMarketDataRepository.instance.cachedSymbols(market))
      symbol.symbol.toLowerCase(): symbol,
    for (final symbol in ref.read(futuresStateProvider(type: market)).allSymbolList)
      symbol.symbol.toLowerCase(): symbol,
  };

  Future<void> _loadOrderMarketConfig(MSXKlineMarketType market) async {
    if (_contractsFor(market).isNotEmpty) return;
    try {
      await MSXFuturesMarketDataRepository.instance.load(market);
      if (mounted) setState(() {});
    } catch (error) {
      logger.w('合约记录目录加载失败：${market.name} ${error.runtimeType}');
    }
  }

  void _loadOrderMarketConfigs() {
    if (!_usesUnifiedHistory ||
        (!_mergeOrders &&
            !_positionHistoryModels.any((row) => row.symbol?.isNotEmpty == true) &&
            !_balanceBills.any((row) => row.symbol?.isNotEmpty == true))) {
      return;
    }
    _loadOrderMarketConfig(MSXKlineMarketType.uType);
    _loadOrderMarketConfig(MSXKlineMarketType.rwaFutures);
  }

  bool _hasOrderContract(MSXKlineMarketType market, String symbol) {
    final code = symbol.toLowerCase();
    return ref.read(futuresStateProvider(type: market)).allSymbolList
        .any((item) => item.symbol.toLowerCase() == code) ||
        MSXFuturesMarketDataRepository.instance.cachedSymbols(market)
            .any((item) => item.symbol.toLowerCase() == code);
  }

  MSXKlineMarketType? _orderMarket(MSXFuturesOrderModel order) => _mergeOrders
      ? futuresOrderMarket(order, _coinType, _hasOrderContract)
      : _coinType;

  MSXKlineMarketType? _recordMarket(int? assetType, String? symbol) =>
      _usesUnifiedHistory
          ? futuresContractMarket(assetType, symbol, _coinType, _hasOrderContract)
          : _coinType;

  String _contractLabel(MSXFuturesSymbolModel item) => item.historyShowName(context);

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _searchController = TextEditingController();
  //
  final _controller = ScrollController(keepScrollOffset: false);

  final _tabScrollController = ScrollController();
  int _limitTabTotal = 0;
  int _profitTabTotal = 0;
  int _planTabTotal = 0;
  int _trackTabTotal = 0;

  // 等待加载数据
  late bool _isWaitingLoad = true;
  //
  late bool _hasNextPage = true;
  //
  late int _currentPage = 1;
  // 是否选择了体验金
  late bool _welfareAccount = false;
  // 获取当前时间到23:59:59的时间戳
  late int _endTime = 0;
  // 获取当前时间戳向后180天到00:00:00的时间戳
  late int _startTime = 0;
  // 数据源数组
  final List<MSXFuturesOrderModel> _dataArray = [];
  // 资金流水
  final List<MSXJCBalanceBillsModel> _balanceBills = [];
  // 仓位历史
  final List<MSXJCPositionHistoryModel> _positionHistoryModels = [];
  //
  late List<MSXJCBalanceBillsType> _balanceBillsTypes = [];
  // 委托类型
  late MSXJCBalanceBillsType _balanceBillsType = MSXJCBalanceBillsType.ALL;
  // 下单类型
  late MSXFuturesEntrustTabType _entrustTabType = MSXFuturesEntrustTabType.limit;
  // 方向类型
  MSXFuturesEntrustSideType _sideType = MSXFuturesEntrustSideType.all;
  MSXFuturesSymbolModel? _selectedContract;
  int _historyQueryVersion = 0;
  bool _historyPageLoading = false;
  // 资金流水按币种筛选。
  String? _selectedCoin;
  // 全部币种
  late List<String> _symbolCoins = [];
  // 最近180天
  late String _dateFilterTitle = context.l10n().last_six_month;
  //
  int get _itemCount {
    if (_pageType == MSXJCHistoryPageType.capital) {
      // 资金流水
      return _balanceBills.isEmptyOrNull ? 1 : _balanceBills.length;
    } else if (_pageType == MSXJCHistoryPageType.position) {
      // 仓位历史
      return _positionHistoryModels.isEmptyOrNull ? 1 : _positionHistoryModels.length;
    } else {
      return _dataArray.isEmptyOrNull ? 1 : _dataArray.length;
    }
  }

  //
  MSXFuturesUserRepository? _futuresUserRepository;
  // 仓位模式(全部、全仓、逐仓)
  late _HistoryPositionMode _positionMode = _HistoryPositionMode.none;
  // 是否显示体验金按钮
  bool get _isShowWelfare {
    if (_pageType == MSXJCHistoryPageType.history) {
      if (_entrustTabType == MSXFuturesEntrustTabType.limit ||
          _entrustTabType == MSXFuturesEntrustTabType.liqEntrust ||
          _entrustTabType == MSXFuturesEntrustTabType.takeover) {
        return true;
      }
    }
    return false;
  }

  void _updateAllTotal() {
    ref.read(currentTotalProvider.notifier).update((state) {
      return _limitTabTotal + _profitTabTotal + _planTabTotal + _trackTabTotal;
    });
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _loadOrderMarketConfigs();
    _refreshData();
    if (_pageType == MSXJCHistoryPageType.current) {
      _stopProfitLossListHistory(onlyGetTotal: true);
      _entrustListHistory(isRefresh: true, onlyGetTotal: true, type: "ENTRUST");
      _currentTrackListHistory(onlyGetTotal: true);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScreenFilterRequested);
    _tabScrollController.dispose();
    _refreshController.dispose();
    _searchController.dispose();
    _controller.dispose();
    _futuresUserRepository?.dispose();
    super.dispose();
  }

  void _initData() {
    if (_pageType == MSXJCHistoryPageType.current) {
      // 用户ws数据
      _futuresUserRepository = MSXFuturesUserRepository(type: _coinType, delegate: this);
      // 校验是否开通合约
      _apiServer.isOpenFutures().then((value) {
        if (value == true) {
          _futuresUserRepository?.startUserFollow();
        }
      });
    }

    var last30 = getSubtractDay(180);
    _startTime = last30.first.millisecondsSinceEpoch;
    _endTime = last30.second.millisecondsSinceEpoch;

    if (_coinType == MSXKlineMarketType.simCType || _coinType == MSXKlineMarketType.simUType) {
      _balanceBillsTypes = [
        MSXJCBalanceBillsType.ALL, // 全部类型
        MSXJCBalanceBillsType.EXCHANGE, // 划转
        MSXJCBalanceBillsType.CLOSE_POSITION, // 平仓盈亏
        MSXJCBalanceBillsType.TAKE_OVER, // 仓位接管
        MSXJCBalanceBillsType.QIANG_PING_MANAGER, // 强平清算
        MSXJCBalanceBillsType.FUND, // 资金费用
        MSXJCBalanceBillsType.FEE, // 手续费
        MSXJCBalanceBillsType.ADL, // 自动减仓
      ];
    } else {
      _balanceBillsTypes = [
        MSXJCBalanceBillsType.ALL, // 全部类型
        MSXJCBalanceBillsType.EXCHANGE, // 划转
        MSXJCBalanceBillsType.CLOSE_POSITION, // 平仓盈亏
        MSXJCBalanceBillsType.TAKE_OVER, // 仓位接管
        MSXJCBalanceBillsType.QIANG_PING_MANAGER, // 强平清算
        MSXJCBalanceBillsType.FUND, // 资金费用
        MSXJCBalanceBillsType.FEE, // 手续费
        MSXJCBalanceBillsType.ADL, // 自动减仓
        MSXJCBalanceBillsType.CASH_BACK, // 返现
        MSXJCBalanceBillsType.AFFILIATE_KICKBACK, // 代理返佣
        MSXJCBalanceBillsType.SYSTEM_CLOSE_POSITION, // 系统平仓
        MSXJCBalanceBillsType.DELIVERY_FEE, // 交割费
        // MSXJCBalanceBillsType.INVITATION_COMMISSION, // 邀请返佣
        // MSXJCBalanceBillsType.INVITATION_CASHBACK, // 邀请返现
        MSXJCBalanceBillsType.BONUS_COUPON_PROFIT, // 体验金收益
        MSXJCBalanceBillsType.BONUS_GRANT, // 体验金发放
        MSXJCBalanceBillsType.BONUS_TAKE_BACK, // 体验金回收
      ];
    }
    //
    widget.controller.addListener(_onScreenFilterRequested);
  }

  void _onScreenFilterRequested() {
    if (mounted && widget.controller.tabIndex == _pageType.value) {
      _showDateFilterSheet();
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        // ---- 页面出来了 ----
        if (_pageType == MSXJCHistoryPageType.current) {
          if (widget.coinType.isOpenFuture == true) {
            _futuresUserRepository?.startUserFollow();
          }
        }
        break;
      case LifecycleEvent.invisible:
        // ---- 页面消失了 ----
        if (_pageType == MSXJCHistoryPageType.current) {
          _futuresUserRepository?.stopUserFollow();
        }
        break;
      case LifecycleEvent.push:
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = 42;
    // final sideText = _sideType.number == 0 ? context.l10n().jc_direction : _sideType.title(context);
    return MSXKeepAliveWrapper(
      child: _isWaitingLoad
          ? _shimmerWidget()
          : SizedBox(
              height: double.infinity,
              child: Column(
                children: [
                  _sortView(),
                  MSXJCFuturesScreenView(
                    height: screenHeight,
                    // "全部币种" : "全部合约"
                    leftTitle: leftTitle,
                    // "全部类型" : "限价|市价"
                    rightTitle: rightTitle,
                    // 最近90天
                    dateFilterTitle: _dateFilterTitle,
                    leftOnTap: () {
                      if (_pageType == MSXJCHistoryPageType.capital) {
                        // 全部币种 - 选择合约市场
                        _allCoinChooseDialog();
                      } else if (_pageType == MSXJCHistoryPageType.position) {
                        // 仓位模式
                        _positionModeChooseDialog();
                      } else {
                        // 全部合约 - 选择合约市场
                        _allSymbolsChooseDialog();
                      }
                    },
                    rightOnTap: _pageType == MSXJCHistoryPageType.position
                        ? null
                        : () {
                            if (_pageType == MSXJCHistoryPageType.capital) {
                              // 全部类型
                              _allTypeChooseDialog();
                            } else {
                              // 限价|市价 - 选择委托类型
                              // _entrustTabTypeChooseDialog();
                              _sideTypeChooseDialog();
                            }
                          },
                    // dateFilterOnTap: () {
                    //   _showDateFilterSheet();
                    // },
                    onTapCancelAll:
                        (_pageType == MSXJCHistoryPageType.current &&
                            (_coinType.accountAssetType != null
                                ? MSXUserInfoManager().isLogin()
                                : _dataArray.isNotEmpty))
                            ? () {
                                _onTapCancelAll();
                              }
                            : null,
                    onTapFilter: (_pageType == MSXJCHistoryPageType.current)
                        ? null
                        : () {
                            _showDateFilterSheet();
                          },
                    goldValue: _welfareAccount,
                    goldOnChanged: _isShowWelfare
                        ? (value) {
                            _welfareAccount = value ?? false;
                            _refreshData(isRefresh: true);
                          }
                        : null,
                  ),
                  _pageType == MSXJCHistoryPageType.position
                      ? Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                              border: Border(
                                  bottom: BorderSide(
                            width: 0.5,
                            color: context.cvColors().borderSubtle,
                            style: BorderStyle.solid,
                          ))),
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 6, bottom: 16),
                          child: Text(
                            "*${context.l10n().position_top_tips}",
                            style: context.cvColors().textThird.s12W400,
                          ),
                        )
                      : const SizedBox(),
                  Expanded(
                      child: Stack(
                    children: [
                      SmartRefresher(
                          enablePullUp: _hasNextPage,
                          enablePullDown: true,
                          onRefresh: () {
                            _loadOrderMarketConfigs();
                            _refreshData(isRefresh: true);
                          },
                          onLoading: () {
                            _refreshData(isRefresh: false);
                          },
                          controller: _refreshController,
                          child: ListView.builder(
                              padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                              controller: _controller,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _itemCount,
                              itemBuilder: _itemBuilder)),
                      MSXJCBackToTopWidget(
                        controller: _controller,
                      ),
                    ],
                  )),
                ],
              ),
            ),
    );
  }

  Widget _sortView() {
    if (_pageType.value > 1) {
      return Container();
    }

    /// 限价|市价(2)
    String currentLimit = MSXFuturesEntrustTabType.limit.title(context);

    /// 止盈止损
    String futuresTpSl = MSXFuturesEntrustTabType.stopPL.title(context);

    /// 计划委托
    String futuresTrigger = MSXFuturesEntrustTabType.plan.title(context);

    /// 跟踪委托
    String trackingOrders = MSXFuturesEntrustTabType.tracking.title(context);

    List<String> titles = [
      _limitTabTotal >= 0 ? "$currentLimit($_limitTabTotal)" : currentLimit,
      _profitTabTotal >= 0 ? "$futuresTpSl($_profitTabTotal)" : futuresTpSl,
      _planTabTotal >= 0 ? "$futuresTrigger($_planTabTotal)" : futuresTrigger,
      _trackTabTotal >= 0 ? "$trackingOrders($_trackTabTotal)" : trackingOrders,
    ];
    if (_pageType == MSXJCHistoryPageType.history) {
      titles = [currentLimit, futuresTpSl, futuresTrigger, trackingOrders];
      titles.add(MSXFuturesEntrustTabType.liqEntrust.title(context));
      titles.add(MSXFuturesEntrustTabType.takeover.title(context));
      titles.add(MSXFuturesEntrustTabType.deleverage.title(context));
    }

    //
    List<Widget> buttons = [];
    buttons.add(const SizedBox(
      width: 16,
    ));
    for (var i = 0; i < titles.length; i++) {
      buttons.add(_sortButton(titles[i], i, i == _entrustTabType.number));
    }
    buttons.add(const SizedBox(
      width: 16,
    ));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 0.5,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _tabScrollController,
        child: Row(
          children: buttons,
        ),
      ),
    );
  }

  //
  Widget _sortButton(title, index, isSelected) {
    final bgColor = isSelected ? context.cvColors().container : Colors.transparent;
    final textColor =
        isSelected ? context.cvColors().textFirst : context.cvColors().blackWhiteA40;
    final marginLeft = index == 0 ? const EdgeInsets.only(left: 0) : const EdgeInsets.only(left: 4);
    final fontWeight = isSelected ? FontWeight.w500 : FontWeight.w400;
    return InkWell(
      onTap: () {
        setState(() {
          _entrustTabType = MSXFuturesEntrustTabType.fromInt(index);
          _refreshData();
          final theLastType = _pageType == MSXJCHistoryPageType.current
              ? MSXFuturesEntrustTabType.tracking
              : MSXFuturesEntrustTabType.deleverage;
          if (_entrustTabType == theLastType) {
            // 滚动到最右边
            _tabScrollController.jumpTo(
              _tabScrollController.position.maxScrollExtent,
            );
          } else if (_entrustTabType == MSXFuturesEntrustTabType.limit) {
            // 滚动到最左边
            _tabScrollController.jumpTo(0.0);
          }
        });
      },
      child: Container(
        height: 28,
        margin: marginLeft,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: bgColor,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: context.font11().copyWith(
                color: textColor,
                fontWeight: fontWeight,
                height: 1,
              ),
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_pageType == MSXJCHistoryPageType.current) {
      // 当前委托
      if (_dataArray.isEmptyOrNull) {
        return MSXEmptyDataWidget(
            prompt: context.l10n().spot_no_entrust,
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
      }
      final orderModel = _dataArray[index];
      final market = _orderMarket(orderModel);
      if (market == null || (_mergeOrders &&
          hasFuturesOrderIdCollision(orderModel, _entrustTabType, _dataArray))) {
        return MSXFuturesOrderConfigUnavailable(symbol: orderModel.symbol);
      }
      late Widget child;
      if (_entrustTabType == MSXFuturesEntrustTabType.limit ||
          _entrustTabType == MSXFuturesEntrustTabType.stopPL ||
          _entrustTabType == MSXFuturesEntrustTabType.plan ||
          _entrustTabType == MSXFuturesEntrustTabType.tracking) {
        child = MSXJCFuturesCurrentCell(
          key: ValueKey(futuresOrderKey(orderModel, _entrustTabType)),
          coinType: market,
          orderModel: orderModel,
          entrustTabType: _entrustTabType,
          reloadDataBlcok: () {
            _refreshData(isRefresh: true);
          },
        );
      } else {
        child = const SizedBox();
      }
      return child;
    } else if (_pageType == MSXJCHistoryPageType.history) {
      // 历史委托
      if (_dataArray.isEmptyOrNull) {
        return MSXEmptyDataWidget(
            prompt: context.l10n().spot_no_entrust,
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
      }
      final orderModel = _dataArray[index];
      final market = _orderMarket(orderModel);
      if (market == null || (_mergeOrders &&
          !_hasOrderContract(market, orderModel.symbol))) {
        return MSXFuturesOrderConfigUnavailable(symbol: orderModel.symbol);
      }
      if (_entrustTabType == MSXFuturesEntrustTabType.limit ||
          _entrustTabType == MSXFuturesEntrustTabType.plan ||
          _entrustTabType == MSXFuturesEntrustTabType.liqEntrust ||
          _entrustTabType == MSXFuturesEntrustTabType.takeover) {
        return MSXJCFuturesHistoryCell(
          key: ValueKey(futuresOrderKey(orderModel, _entrustTabType)),
          coinType: market,
          orderModel: orderModel,
          entrustTabType: _entrustTabType,
          onTap: () {
            //强平条目不进入详情页
            if (_entrustTabType != MSXFuturesEntrustTabType.liqEntrust) {
              Navigator.push(
                context,
                MSXPerformancePageRoute(
                    builder: (context) => MSXJCFuturesHistoryLimitDetail(
                          coinType: market,
                          orderModel: orderModel,
                          welfareAccount: _welfareAccount,
                          entrustTabType: _entrustTabType,
                        )),
              );
            }
          },
        );
      } else if (_entrustTabType == MSXFuturesEntrustTabType.stopPL) {
        return MSXJCFuturesHistoryTpSlCell(
          coinType: market,
          orderModel: orderModel,
          onTap: () {
            Navigator.push(
              context,
              MSXPerformancePageRoute(
                  builder: (context) => MSXJCFuturesHistoryStopPLDetail(
                        coinType: market,
                        orderModel: orderModel,
                        welfareAccount: _welfareAccount,
                        entrustTabType: _entrustTabType,
                      )),
            );
          },
        );
      } else if (_entrustTabType == MSXFuturesEntrustTabType.tracking) {
        return MSXJCFuturesHistoryTrackCell(
          coinType: market,
          orderModel: orderModel,
          onTap: () {
            Navigator.push(
              context,
              MSXPerformancePageRoute(
                  builder: (context) => MSXJCFuturesHistoryTrackDetail(
                        coinType: market,
                        orderModel: orderModel,
                        welfareAccount: _welfareAccount,
                        entrustTabType: _entrustTabType,
                      )),
            );
          },
        );
      } else if (_entrustTabType == MSXFuturesEntrustTabType.deleverage) {
        return MSXJCFuturesHistoryDeleverageCell(
          coinType: market,
          orderModel: orderModel,
        );
      }
      return const SizedBox();
    } else if (_pageType == MSXJCHistoryPageType.position) {
      // 仓位历史
      if (_positionHistoryModels.isEmptyOrNull) {
        return MSXEmptyDataWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        );
      }
      final model = _positionHistoryModels[index];
      final market = _recordMarket(model.assetType, model.symbol);
      return MSXJCFuturesPositionHistoryCell(
        coinType: market ?? _coinType,
        marketResolved: market != null,
        model: model,
      );
    } else if (_pageType == MSXJCHistoryPageType.capital) {
      // 资金流水
      if (_balanceBills.isEmptyOrNull) {
        return MSXEmptyDataWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        );
      }
      final bill = _balanceBills[index];
      return MSXJCFuturesBalanceBillsCell(
        coinType: _recordMarket(bill.assetType, bill.symbol),
        billsModel: bill,
      );
    }
    return const SizedBox();
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    if (_pageType == MSXJCHistoryPageType.capital) {
      for (var i = 0; i < 10; i++) {
        list.add(const MSXJCFuturesBalanceBillsCellShimmer());
      }
    } else if (_pageType == MSXJCHistoryPageType.position) {
      for (var i = 0; i < 10; i++) {
        list.add(const MSXJCFuturesPositionHistoryCellShimmer());
      }
    } else {
      for (var i = 0; i < 10; i++) {
        list.add(const MSXJCFuturesHistoryCellShimmer());
      }
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(), child: list.intoColumn());
  }

  String? get leftTitle {
    late String? title;
    if (_pageType == MSXJCHistoryPageType.position) {
      // 仓位模式 全部 全仓 逐仓
      title = _positionMode.title(context);
      // title = context.l10n().position_mode;
    } else if (_pageType == MSXJCHistoryPageType.capital) {
      title = _selectedCoin?.toUpperCase() ?? context.l10n().all_coin;
    } else {
      final contract = _selectedContract;
      title = contract == null ? context.l10n().all_symbols : _contractLabel(contract);
    }
    return title;
  }

  String? get rightTitle {
    late String? title;
    if (_pageType == MSXJCHistoryPageType.capital) {
      title = _balanceBillsType.title(context);
    } else if (_pageType == MSXJCHistoryPageType.position) {
      title = null;
    } else {
      title = null;
    }
    return title;
  }

  // 仓位模式
  void _positionModeChooseDialog() {
    final title = _positionMode.title(context);
    final List<String> titles = [
      _HistoryPositionMode.none.title(context),
      _HistoryPositionMode.crossed.title(context),
      _HistoryPositionMode.isolated.title(context),
    ];
    int selectedIndex = titles.lastIndexWhere((element) => element == title);
    showItemChooseDialog(context,
            title: context.l10n().position_mode,
            list: titles,
            selectedIndex: selectedIndex,
            maxShowCount: 5)
        .then((value) {
      final index = value?["index"];
      if (!mounted || index is! int || index == selectedIndex) return;
      setState(() => _positionMode = _HistoryPositionMode.values[index]);
      _refreshData();
    });
  }

  // 资金流水沿用接口币种代码，搜索只影响弹层内的选项。
  void _allCoinChooseDialog() {
    showMSXOrderSymbolSelectSheet(
      context,
      child: MSXOrderSymbolSelectDialog<String>(
        symbols: [null, ..._symbolCoins],
        selectedSymbol: _selectedCoin,
        allLabel: context.l10n().all_coin,
        searchHint: context.l10n().search_coin,
        symbolOf: (coin) => coin,
        labelOf: (coin) => coin.toUpperCase(),
        onSelected: (coin) {
          if (!mounted || coin == _selectedCoin) return;
          setState(() {
            _selectedCoin = coin;
          });
          _refreshData(isRefresh: true);
        },
      ),
    );
  }

  // 全部合约 - 选择合约市场
  void _allSymbolsChooseDialog() {
    final configured =
        ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    // 从其他入口直接打开 RWA 历史页时，配置门已加载仓库缓存，交易页状态可能尚未初始化。
    final contracts = _mergeOrders
        ? {
            ..._contractsFor(MSXKlineMarketType.uType),
            ..._contractsFor(MSXKlineMarketType.rwaFutures),
          }.values
        : configured;
    showMSXOrderSymbolSelectSheet(
      context,
      child: MSXOrderSymbolSelectDialog<MSXFuturesSymbolModel>(
        symbols: [null, ...contracts],
        selectedSymbol: _symbol,
        allLabel: context.l10n().all_symbols,
        symbolOf: (item) => item.symbol,
        labelOf: _contractLabel,
        onSelected: (item) {
          if (!mounted || item?.symbol == _symbol) return;
          setState(() {
            _selectedContract = item;
          });
          _refreshData(isRefresh: true);
        },
      ),
    );
  }

  // 选择委托类型 - 全部类型
  void _allTypeChooseDialog() {
    List<String> titles = [];
    for (var element in _balanceBillsTypes) {
      titles.add(
        element.title(context),
      );
    }
    int selectedIndex =
        _balanceBillsTypes.lastIndexWhere((element) => element == _balanceBillsType);
    showItemChooseDialog(context,
            list: titles, selectedIndex: selectedIndex, maxShowCount: 9, isShowDividerLine: true)
        .then((value) {
      final index = value?["index"];
      if (!mounted || index is! int) return;
      final balanceBillsType = _balanceBillsTypes[index];
      if (_balanceBillsType == balanceBillsType) return;
      setState(() => _balanceBillsType = balanceBillsType);
      _refreshData();
    });
  }

  // 限价|市价 - 选择委托类型
  void _sideTypeChooseDialog() {
    List<String> titles = MSXFuturesEntrustSideType.values.map((e) => e.title(context)).toList();
    showItemChooseDialog(context, list: titles, selectedIndex: _sideType.number, maxShowCount: 5)
        .then((value) {
      final index = value?["index"];
      if (!mounted || index is! int) return;
      final sideType = MSXFuturesEntrustSideType.fromInt(index);
      if (sideType == _sideType) return;
      setState(() => _sideType = sideType);
      _refreshData();
    });
  }

  // 日期选择
  void _showDateFilterSheet() {
    final startDateTime = DateTime.fromMillisecondsSinceEpoch(_startTime);
    final endDateTime = DateTime.fromMillisecondsSinceEpoch(_endTime);
    final content = MSXDateTimeFilterView(
      addSixMonth: true,
      defaultDateRange: Pair(startDateTime, endDateTime),
      onDatePicked: (t) {
        if (!mounted) return;
        _startTime = t.startDate.millisecondsSinceEpoch;
        _endTime = t.endDate.millisecondsSinceEpoch;
        setState(() {
          var dateFilterText = "";
          if (t.isLast7) {
            dateFilterText = context.l10n().last_seven_day;
          } else if (t.isLast30) {
            dateFilterText = context.l10n().last_month;
          } else if (t.isLast90) {
            dateFilterText = context.l10n().last_three_month;
          } else if (t.isLast180) {
            dateFilterText = context.l10n().last_six_month;
          } else {
            final dft = DateFormat("dd/MM/yy");
            dateFilterText = "${dft.format(t.startDate)}-${dft.format(t.endDate)}";
          }
          _dateFilterTitle = dateFilterText;
        });
        Navigator.of(context).pop();
        _refreshData(isRefresh: true);
      },
    );
    showJCModalBottomSheet(context, context.l10n().date_filter, content, 290);
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  bool _acceptsHistoryQuery(int version) =>
      mounted && version == _historyQueryVersion;

  Future<void> _refreshData({bool isRefresh = true}) async {
    if (!isRefresh && (_historyPageLoading || !_hasNextPage)) return;
    final version = ++_historyQueryVersion;
    _historyPageLoading = true;
    if (isRefresh) {
      _currentPage = 1;
      _dataArray.clear();
      _balanceBills.clear();
      _positionHistoryModels.clear();
    } else {
      _currentPage++;
    }

    try {
      switch (_pageType) {
        case MSXJCHistoryPageType.capital:
          if (isRefresh) unawaited(_getAllCoinSymbolCoins(version));
          await _balanceBillsHistory();
          break;
        case MSXJCHistoryPageType.position:
          await _positionHistory();
          break;
        case MSXJCHistoryPageType.current:
        case MSXJCHistoryPageType.history:
          await _loadOrderPage(isRefresh: isRefresh);
          break;
      }
    } finally {
      if (_acceptsHistoryQuery(version)) {
        _historyPageLoading = false;
        _finishLoad();
      }
    }
  }

  Future<void> _loadOrderPage({required bool isRefresh}) {
    switch (_entrustTabType) {
      case MSXFuturesEntrustTabType.all:
      case MSXFuturesEntrustTabType.limit:
      case MSXFuturesEntrustTabType.liqEntrust:
        return _entrustListHistory(isRefresh: isRefresh);
      case MSXFuturesEntrustTabType.stopPL:
        return _stopProfitLossListHistory();
      case MSXFuturesEntrustTabType.plan:
        return _pageType == MSXJCHistoryPageType.current
            ? _entrustListHistory(isRefresh: isRefresh)
            : _planListHistory();
      case MSXFuturesEntrustTabType.tracking:
        return _pageType == MSXJCHistoryPageType.current
            ? _currentTrackListHistory()
            : _trackListHistory();
      case MSXFuturesEntrustTabType.takeover:
        return _takerOverListHistory();
      case MSXFuturesEntrustTabType.deleverage:
        return _autoDeleverageHistory();
    }
  }

  Future<void> _getAllCoinSymbolCoins(int version) async {
    try {
      final coins = await _apiServer.allCoinSymbolCoins();
      if (_acceptsHistoryQuery(version)) setState(() => _symbolCoins = coins);
    } catch (error) {
      logger.w('合约流水币种查询失败：${error.runtimeType}');
    }
  }

  void _onHistoryPageError(int version, Object? error, {bool countOnly = false}) {
    if (!_acceptsHistoryQuery(version)) return;
    logger.w('合约记录加载失败：${_pageType.name} ${error.runtimeType}');
    if (countOnly) return;
    setState(() {
      _isWaitingLoad = false;
      if (_currentPage > 1) {
        _currentPage--;
      } else {
        _hasNextPage = false;
      }
    });
  }

  bool _hasNextCurrentOrderPage(List<MSXFuturesOrderModel> orders) =>
      _mergeOrders && orders.length == kFuturesCurrentOrderPageSize;

  int _currentOrderCount(List<MSXFuturesOrderModel> orders, bool? onlyGetTotal) =>
      _mergeOrders && _currentPage > 1 && onlyGetTotal != true
          ? _dataArray.length + orders.length
          : orders.length;

  // 历史委托 强平委托 限价市价
  // 当前委托 计划委托 限价市价
  Future<void> _entrustListHistory({
    required bool isRefresh,
    bool? onlyGetTotal,
    String? type,
  }) async {
    final version = _historyQueryVersion;
    final orderType = type ?? _type;
    final countKind = orderType == 'ENTRUST'
        ? MSXFuturesEntrustTabType.plan : MSXFuturesEntrustTabType.limit;
    final forceClose = _forceClose;
    var forceCloseHasNext = false;
    await _apiServer
        .entrustListHistory(
      state: _state,
      type: orderType,
      welfareAccount: _welfareAccount,
      startTime: _startTime,
      endTime: _endTime,
      page: _currentPage,
      symbol: _symbol,
      forceClose: forceClose,
      onForceCloseHasNext: (value) => forceCloseHasNext = value,
      lastId: forceClose != true
          ? null
          : _currentPage == 1
              ? null
              : _dataArray.last.orderId,
    )
        .then((value) {
      if (!mounted) return;
      if (!_acceptsHistoryQuery(version) &&
          (onlyGetTotal != true || _entrustTabType == countKind)) {
        return;
      }
      if (_pageType == MSXJCHistoryPageType.current) {
        if (orderType == "ENTRUST") {
          _planTabTotal = _currentOrderCount(value, onlyGetTotal);
        } else {
          _limitTabTotal = _currentOrderCount(value, onlyGetTotal);
        }
        _updateAllTotal();
      }
      if (onlyGetTotal == true) {
        setState(() {});
        return;
      }
      if (isRefresh) {
        _dataArray.clear();
      }
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage = _pageType == MSXJCHistoryPageType.current
            ? _hasNextCurrentOrderPage(value)
            : forceClose == true
                ? forceCloseHasNext
                : value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error, countOnly: onlyGetTotal == true);
    });
  }

  // 止盈止损
  Future<void> _stopProfitLossListHistory({bool? onlyGetTotal}) async {
    final version = _historyQueryVersion;
    const countKind = MSXFuturesEntrustTabType.stopPL;
    await _apiServer
        .stopProfitLossListHistory(
      state: _state,
      isDelivery: true,
      isPredict: true,
      startTime: _startTime,
      endTime: _endTime,
      page: _currentPage,
      symbol: _symbol,
    )
        .then((value) {
      if (!mounted) return;
      if (!_acceptsHistoryQuery(version) &&
          (onlyGetTotal != true || _entrustTabType == countKind)) {
        return;
      }
      if (_pageType == MSXJCHistoryPageType.current) {
        _profitTabTotal = _currentOrderCount(value, onlyGetTotal);
        _updateAllTotal();
      }
      if (onlyGetTotal == true) {
        setState(() {});
        return;
      }
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage =
            _pageType == MSXJCHistoryPageType.current
                ? _hasNextCurrentOrderPage(value)
                : value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error, countOnly: onlyGetTotal == true);
    });
  }

  // 计划委托
  Future<void> _planListHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .planListHistory(
            direction: "NEXT",
            id: _currentPage == 1 ? null : _dataArray.last.entrustId,
            symbol: _symbol)
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // 强平委托
  Future<void> _takerOverListHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .takerOverListHistory(
      direction: "NEXT",
      welfareAccount: _welfareAccount,
      id: _currentPage == 1 ? null : "${_dataArray.last.id}",
      symbol: _symbol,
    )
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // 仓位接管
  Future<void> _autoDeleverageHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .autoDeleverageHistory(
            startTime: _startTime, endTime: _endTime, page: _currentPage, symbol: _symbol,
            id: _currentPage > 1 && _dataArray.isNotEmpty ? "${_dataArray.last.id}" : null)
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // 跟踪委托
  Future<void> _trackListHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .trackListHistory(
      direction: "NEXT",
      symbol: _symbol,
      id: _currentPage > 1 && _dataArray.isNotEmpty ? _dataArray.last.trackId : null,
    )
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // 跟踪委托
  Future<void> _currentTrackListHistory({
    bool? onlyGetTotal,
  }) async {
    final version = _historyQueryVersion;
    const countKind = MSXFuturesEntrustTabType.tracking;
    await _apiServer
        .currentTrackListHistory(
      state: _state,
      symbol: _symbol,
      page: _currentPage,
    )
        .then((value) {
      if (!mounted) return;
      if (!_acceptsHistoryQuery(version) &&
          (onlyGetTotal != true || _entrustTabType == countKind)) {
        return;
      }
      if (_pageType == MSXJCHistoryPageType.current) {
        _trackTabTotal = _currentOrderCount(value, onlyGetTotal);
        _updateAllTotal();
      }
      if (onlyGetTotal == true) {
        setState(() {});
        return;
      }
      setState(() {
        _dataArray.addAll(value);
        _hasNextPage =
            _pageType == MSXJCHistoryPageType.current
                ? _hasNextCurrentOrderPage(value)
                : value.length == kRequestSize;
        _isWaitingLoad = false;
      });
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error, countOnly: onlyGetTotal == true);
    });
  }

  // 资金流水
  Future<void> _balanceBillsHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .balanceBillsHistory(
      startTime: _startTime,
      endTime: _endTime,
      type: _type,
      coin: _selectedCoin,
      id: _currentPage == 1 ? null : "${_balanceBills.last.id}",
    )
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _balanceBills.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
      _loadOrderMarketConfigs();
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // 仓位历史
  Future<void> _positionHistory() async {
    final version = _historyQueryVersion;
    await _apiServer
        .positionHistory(
            direction: "NEXT",
            startTime: _startTime,
            endTime: _endTime,
            id: _currentPage == 1 ? null : _positionHistoryModels.last.id,
            positionType: _positionMode.positionType)
        .then((value) {
      if (!_acceptsHistoryQuery(version)) return;
      setState(() {
        _positionHistoryModels.addAll(value);
        _hasNextPage = value.length == kRequestSize;
        _isWaitingLoad = false;
      });
      _loadOrderMarketConfigs();
    }).onError((error, stackTrace) {
      _onHistoryPageError(version, error);
    });
  }

  // ---------- 请求参数 ----------
  String get _state {
    String state = "UNFINISHED";
    if (_pageType == MSXJCHistoryPageType.current) {
      state = "UNFINISHED";
    } else if (_pageType == MSXJCHistoryPageType.history) {
      state = "HISTORY";
    }
    return state;
  }

  String? get _type {
    String? type = "ORDER";
    if (_pageType == MSXJCHistoryPageType.current) {
      if (_entrustTabType == MSXFuturesEntrustTabType.plan) {
        // ["endTime": 1705939199000, "state": "UNFINISHED", "startTime": 1690300800000, "page": 1, "size": 10, "type": "ENTRUST", "welfareAccount": false]
        type = "ENTRUST";
      } else if (_entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
        type = null;
      }
    } else if (_pageType == MSXJCHistoryPageType.capital) {
      type = _balanceBillsType.value;
    } else {
      type = "ORDER";
    }
    return type;
  }

  String? get _symbol => _selectedContract?.symbol;

  bool? get _forceClose {
    if (_entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      return true;
    }
    return null;
  }

  final _cancelAllGuard = MSXFuturesFollowUpSubmissionGuard();

  Future<void> _onTapCancelAll() => _cancelAllGuard.runAction(() async {
    final session = MSXUserInfoManager().getUserInfo()?.token;
    if (session == null) return;
    final market = _coinType;
    final kind = _entrustTabType;
    final unified = market.accountAssetType != null;
    final l10n = context.l10n();
    String content = l10n.spot_cancel_all_ordering_tip;
    if (!unified) {
      switch (kind) {
        case MSXFuturesEntrustTabType.stopPL:
          content = l10n.futures_tp_sl_tips;
          break;
        case MSXFuturesEntrustTabType.plan:
          content = l10n.futures_trigger_tips;
          break;
        case MSXFuturesEntrustTabType.tracking:
          content = l10n.futures_cancel_tracking;
          break;
        default:
          content = l10n.futures_current_limit_tips;
      }
    }
    bool isCurrent() => mounted && market == _coinType &&
        session == MSXUserInfoManager().getUserInfo()?.token;
    final navigator = Navigator.of(context, rootNavigator: true);
    var confirmed = false;
    final result = await showBasicDialog(
      context: context,
      title: l10n.jc_batch_cancellation,
      content: content,
      negativeText: l10n.cancel,
      positiveText: l10n.jc_sure,
      positiveOnPressed: () {
        if (confirmed) return;
        confirmed = true;
        navigator.pop('confirmed');
      },
    );
    if (result != 'confirmed' || !isCurrent() || (!unified && kind != _entrustTabType)) {
      return;
    }
    try {
      if (unified) {
        final results = await _apiServer.cancelAllOrdersAndEntrusts();
        if (!mounted || !isCurrent()) return;
        showFuturesBatchCancellationResult(context, results);
      } else {
        await _cancelCurrentEntrustType(kind);
        if (isCurrent()) XCMToast.success(l10n.spot_all_order_cancel);
      }
    } catch (error) {
      logger.w('合约委托页全撤失败：${market.name} ${error.runtimeType}');
    } finally {
      if (isCurrent()) _refreshData();
    }
  });

  Future<bool?> _cancelCurrentEntrustType(MSXFuturesEntrustTabType kind) {
    switch (kind) {
      case MSXFuturesEntrustTabType.stopPL:
        return _apiServer.cancelAllStopPL();
      case MSXFuturesEntrustTabType.plan:
        return _apiServer.cancelAllPlanEntrust();
      case MSXFuturesEntrustTabType.tracking:
        return _apiServer.cancelAllTrack();
      default:
        return _apiServer.cancelAllEntrust();
    }
  }

  //----------> MSXFuturesUserListener <----------

  @override
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data) {
    // TODO: implement didReceiveFuturesUserBalanceData
  }

  @override
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data) {
    // TODO: implement didReceiveFuturesUserEntrustData
  }

  @override
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data) {
    // TODO: implement didReceiveFuturesUserOrderData
    _refreshData(isRefresh: true);
  }

  @override
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data) {
    // TODO: implement didReceiveFuturesUserPositionData
  }

  @override
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data) {
    // TODO: implement didReceiveFuturesUserProfitData
  }

  @override
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data) {
    // TODO: implement didReceiveFuturesUserTrackEntrustData
  }
}

enum _HistoryPositionMode {
  // 全部
  none('none'),
  // 全仓
  crossed('CROSSED'),
  // 逐仓
  isolated('ISOLATED');

  final String value;

  const _HistoryPositionMode(this.value);

  String title(BuildContext context) {
    switch (this) {
      case _HistoryPositionMode.none:
        return context.l10n().wallet_filte_all;
      case _HistoryPositionMode.crossed:
        return context.l10n().full_warehouse;
      case _HistoryPositionMode.isolated:
        return context.l10n().futures_isolated;
    }
  }

  // 仓位模式：1全仓、2逐仓 不传查询全部
  int? get positionType {
    switch (this) {
      case _HistoryPositionMode.none:
        // 不传查询全部
        return null;
      case _HistoryPositionMode.crossed:
        // 全仓
        return 1;
      case _HistoryPositionMode.isolated:
        // 逐仓
        return 2;
    }
  }
}
