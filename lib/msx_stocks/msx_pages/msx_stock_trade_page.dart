import 'dart:ui' as ui;

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_more_dialog.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_order_type_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_start_timer_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_trade_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_data/msx_stock_trade_prefs.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingDepthRight/msx_stock_trade_right_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingPanelLeft/msx_stock_trade_left_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_stock_head_market_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_stock_us_depth_top_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';

import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_stocks_drawer_page.dart';
import 'package:msx/msx_spot_trade/msx_track/msx_main_trade_tracker.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_asset_list.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_bottom_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_trade_current_ordering.dart';

/// 股票交易页面
class MSXStockTradePage extends ConsumerStatefulWidget {
  final MSXBizType bizType;

  const MSXStockTradePage(
      {super.key, this.bizType = MSXBizType.stock, required this.symbolChangeController});

  final MSXSymbolChangeController symbolChangeController;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXStockTradePageState();
}

class MSXStockTradePageState extends ConsumerState<MSXStockTradePage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin
    implements MSXTickerListener, MSXStockTradeChangedListener, MSXDepthListener {
  /// 交易
  final _stockTradeRepository = MSXbitStockTradeRepository();

  /// 白名单状态
  MSXStockTransferLimit? stockTransferLimit;

  late MSXStockDepthRepository _depthRepository;
  late MSXStockTickerRepository _tickerRepository;

  late final MSXBitStockTradeWsRepository _stockTradeWsRepository =
      MSXBitStockTradeWsRepository(bizType: widget.bizType, delegate: this);

  ///当前市场和当前市场的配置
  MSXSpotMarketConfig? currentSymbolConfig;

  late MSXStockStateController stateController;

  // ///当前市场的24h涨跌幅
  MSXTickerModel? _stockTicker24h;

  ///所有市场的可用资产
  Map<String, MSXAvailable>? _asset;

  /// 国家
  MSXCountryInfoModel? countryInfoModel;

  ///当前委托订单列表-市价单，限价单
  List<MSXSpotOrderInfo>? orderingList;

  ///资产列表
  List<MSXStockAsset?>? stockBalanceList;

  final MSXStockCheckKYCController _checkKYCController = MSXStockCheckKYCController();
  MSXStateChangeController? _stateChangeController;
  MSXOrderTypeChangeController? _orderTypeChangeController;

  final RefreshController _refreshController = RefreshController(initialRefresh: false);

  int state = 0; //默认为买
  MSXSpotDoOrderModel orderType = MSXSpotDoOrderModel.limit; //默认为限价单

  late TabController _tabController;

  int tabIndex = 0;

  //是否未开盘
  bool isOpened = true;

  bool isFirstLoadMarket = true;

  //是否隐藏其他交易对
  bool hideOtherSymbol = false;

  /// 深度数据
  List<MSXDepthItemModel>? _askLists;
  List<MSXDepthItemModel>? _bidLists;

  MSXDepthClickController depthClickController = MSXDepthClickController();
  MSXClearInputController clearInputController = MSXClearInputController();
  MSXStartTimerController startTimerController = MSXStartTimerController();

  late MSXSymbolChangeController _symbolChangeController;
  bool canClickInputPrice = false;

  ///下单区是在左侧还是右侧
  String? spotOrderLayout;

  // ///交易页面展示k线图表
  bool miniKlineExpand = false;

  ///连续下单
  bool? continuouslyPlacingOrders;

  late MSXTickersChangeController tickersChangeController;

  late MSXAvailableChangeController availableChangeController;

  ScrollController? _scrollController;

  /// 控制器
  late MSXStockTradeController stockTradeController;

  /// 展示邮箱校验弹窗
  final bool _showEmailBind = false;

  /// 展示实名认证弹窗
  final bool _showRealName = false;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXMainTradeTracker.trackTradeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'trade_equity',
      );
      _visibleTimestamp = null;
    }
  }

  // 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null && currentSymbolConfig != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXMainTradeTracker.trackTradeLoadTime(
        pageId: 'trade_equity',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: _getBody(),
    );
  }

  void getCanClickInputPrice() {

    final value = MSXStockTradePrefs.getClickInputPrice();
    canClickInputPrice = value;
  }

  void getSpotOrderLayout() {
    final value = MSXStockTradePrefs.getStockOrderLayout();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (value != spotOrderLayout) {
          setState(() {
            spotOrderLayout = value;
          });
        }
      }
    });
  }

  void getContinuouslyPlacingOrders() {

    final value = MSXStockTradePrefs.getContinuouslyPlacingOrders();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          continuouslyPlacingOrders = value;
        });
      }
    });
  }

  ///切换市场调用的方法入口
  void changeSymbol(String symbol, bool forceGetPrecision, {bool isRefresh = false}) async {
    String postSymbol = symbol;
    if (symbol.isEmpty) {
      postSymbol = '00700_hkdj';
    }

    if (forceGetPrecision) {
      isFirstLoadMarket = true;
    }
    _getShowMarketConfig(postSymbol, forceGetPrecision, isRefresh: isRefresh);
  }

  Widget _getBody() {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: Column(
        children: [
          const MSXCommonDividerLine(),
          MSXStockHeadMarketWidget(
            symbolConfig: currentSymbolConfig,
            stockTicker24h: _stockTicker24h,
            callback: () {
              MSXStocksMarketModel marketModel =
                  stocksDataController.getMarketModel(currentSymbolConfig?.symbol ?? '');
              showMoreWidget(
                  context: context,
                  coinType: MSXKlineMarketType.stock,
                  isFutures: false,
                  isOptional: marketModel.isFavorite.value,
                  onTapChanged: (value) {
                    moreWidgetOnTap(value);
                  });
            },
            openSpotDrawer: (value) async {
              await _openStocksDrawer();
            },
          ),
          Expanded(
              child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                children: [
                  Expanded(
                      child: SmartRefresher(
                          controller: _refreshController,
                          enablePullUp: false,
                          enablePullDown: true,
                          onRefresh: () async {
                            //刷新所有接口和ws
                            if (currentSymbolConfig == null) {
                              _getSPMarket();
                            } else {
                              changeSymbol(currentSymbolConfig?.symbol ?? '', false,
                                  isRefresh: true);
                            }
                            stockTradeController.initSymbol();
                            if (MSXUserInfoManager().isLogin()) {
                              _checkKYCController.getAuthModel();
                            }

                            await Future.delayed(const Duration(seconds: 2));
                            _refreshController.refreshCompleted();
                          },
                          child: CustomScrollView(controller: _scrollController, slivers: <Widget>[
                            SliverToBoxAdapter(
                              child: Column(
                                children: <Widget>[
                                  Visibility(
                                    visible:
                                        currentSymbolConfig?.stockMarketType == MSXStockMarketType.us,
                                    child: MSXStockTradeUsDepthTopWidget(
                                      stockTicker24h: _stockTicker24h,
                                      currentSymbolConfig: currentSymbolConfig,
                                      askLists: _askLists,
                                      bidLists: _bidLists,
                                      priceClickCallback: (value) {
                                        setLastPriceAmountValue(
                                            value?.price?.removeGroupingSeparator(),
                                            currentSymbolConfig?.symbol,
                                            true);
                                      },
                                      lastPriceOnclick: (value) {
                                        setLastPriceAmountValue(
                                            value, currentSymbolConfig?.symbol, true);
                                        setLastPriceOfAmountValue('0', currentSymbolConfig?.symbol);
                                      },
                                    ),
                                  ),
                                  _mainBody(),
                                  const SizedBox(height: 16),
                                  MSXStockTradeBottomWidget(
                                    tabController: _tabController,
                                    bizType: widget.bizType,
                                    orderingList: orderingList,
                                    profitTrackList: null,
                                    hideOtherSymbol: hideOtherSymbol,
                                    currentSymbol: currentSymbolConfig?.symbol,
                                  )
                                ],
                              ),
                            ),
                            _bottomWidget(),
                            // 底部让出80导航栏高度，避免滑到底部展示不全
                            const SliverToBoxAdapter(child: SizedBox(height: 80)),
                          ]))),
                ],
              ),
            ],
          ))
        ],
      ),
    );
  }

  Future _openStocksDrawer() {
    return showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height - 100),
        builder: (context) {
          return MSXStocksDrawer(
            clickSymbolCallback: (stocksMarketModel) {
              _symbolChangeController.changeSymbol(
                  MSXBizType.stock, stocksMarketModel.symbol.symbol, null);
              context.popHybrid();
            },
          );
        });
  }

  Widget _mainBody() {
    return Column(
      children: [
        const SizedBox(
          height: 12,
        ),
        Padding(
          padding: EdgeInsets.only(
              left: spotOrderLayout == 'left' ? MSXUIConstants.px_16 : MSXUIConstants.px_14,
              right: MSXUIConstants.px_16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: spotOrderLayout == 'left' ? ui.TextDirection.ltr : ui.TextDirection.rtl,
            children: [
              getLeftLayout(),
              Visibility(
                  visible: currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk,
                  child: getRightLayout())
            ],
          ),
        ),
      ],
    );
  }

  Widget _bottomWidget() {
    switch (tabIndex) {
      case 0:
        return _currentOrdering();
      case 1:
        return _stockAssets();
      default:
        return const SizedBox();
    }
  }

  /// 当前委托
  Widget _currentOrdering() {
    return MSXStockTradeCurrentOrderingWidget(
      tradeTypeChanged: (value) {
        //刷新列表数据
        getTradeEntrust();
      },
      listData: orderingList,
      profitTrackListData: null,
      currentSymbolConfig: currentSymbolConfig,
      bizType: widget.bizType,
      assets: _asset,
      initCurrentMarketPrice: _stockTicker24h?.close,
      tickersChangeController: tickersChangeController,
      onHide: (value) {
        setState(() {
          hideOtherSymbol = value;
        });
      },
      undoCallback: (value) {
        //撤单
        cancelOrder(value);
      },
      cancelAllCallback: (value) {
        //撤销全部
        cancelAllOrder(!value);
      },
      symbolCallback: (value) {
        //点击市场名称切换市场
        var etfConfig = MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: value ?? '');
        _scrollController?.jumpTo(0);
        if (etfConfig != null) {
          pushToSpotTrade(symbol: value);
        } else {
          if (value != currentSymbolConfig?.symbol) {
            value?.let((self) {
              setState(() {
                _askLists = [];
                _bidLists = [];
              });
              changeSymbol(self, true);
            });
          }
        }
      },
      availableChangeController: availableChangeController,
    );
  }

  /// 股票资产
  Widget _stockAssets() {
    return MSXStockTradeAssetList(
      stockBalanceList: stockBalanceList,
      currentSymbolConfig: currentSymbolConfig,
    );
  }

  double _headerHeight = 375;

  Widget getLeftLayout() {
    return Expanded(
        flex: 99,
        child: PreferredSize(
          preferredSize: Size.fromHeight(_headerHeight),
          child: MSXStockTradeLeftWidget(
              onRealHeightChange: (height) {
                setState(() {
                  _headerHeight = height;
                });
              },
              countryInfoModel: countryInfoModel,
              assetChangeController: availableChangeController,
              symbolChangeController: widget.symbolChangeController,
              checkKYCController: _checkKYCController,
              // currentTickerSize:
              //     stateController.symbolState?.tickSize?.toDoubleOrNull(),
              stockStateModel: stateController.symbolState,
              widget.bizType,
              depthClickController: depthClickController,
              clearInputController: clearInputController,
              // isOpen: isOpened,
              onChanged: (value) {
                state = value;
                //买入卖出按钮切换变化后需要执行的代码
              },
              orderTypeOnChanged: (value) {
                setState(() {
                  orderType = value;
                });
              },
              stockTicker24h: _stockTicker24h,
              assets: _asset,
              orderLayout: spotOrderLayout,
              currentSymbolConfig: currentSymbolConfig,
              precisionErrorBack: () {},
              stateChangeController: _stateChangeController,
              orderTypeChangeController: _orderTypeChangeController,
              continuouslyPlacingOrders: continuouslyPlacingOrders,
              tickersChangeController: tickersChangeController,
              stockTransferLimit: stockTransferLimit),
        ));
  }

  Widget getRightLayout() {
    return Expanded(
        flex: 73,
        child: Container(
          padding: EdgeInsets.only(
              left: spotOrderLayout == 'left' ? MSXUIConstants.px_8 : 0,
              right: spotOrderLayout == 'left' ? 0 : MSXUIConstants.px_8),
          child: MSXStockTradeRightWidget(
              height: _headerHeight,
              stockTicker24h: _stockTicker24h,
              currentSymbolConfig: currentSymbolConfig,
              askLists: _askLists,
              bidLists: _bidLists,
              priceClickCallback: (value) {
                setLastPriceAmountValue(
                    value?.price?.removeGroupingSeparator(), currentSymbolConfig?.symbol, true);
              },
              lastPriceOnclick: (value) {
                setLastPriceAmountValue(value, currentSymbolConfig?.symbol, true);
                setLastPriceOfAmountValue('0', currentSymbolConfig?.symbol);
              }),
        ));
  }

  bool runEvent = false;

  void _addListen() {
    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录
        _checkKYCController.getAuthModel();
      } else {
        // 用户退出登录
        _checkKYCController.authModel = null;
        stockBalanceList = null;
        _asset = null;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      getCountry();
    });
    stockTradeController = Get.put(MSXStockTradeController());
    stateController =
        Get.put(MSXStockStateController(currentSymbolConfig?.symbol ?? ''), tag: 'stockTradePageTag');

    stocksDataController.addListenerId(
      MSXStocksDataController.stockSymbolsUpdate,
      () {
        if (currentSymbolConfig == null) {
          _getSPMarket();
        } else {
          changeSymbol(currentSymbolConfig?.symbol ?? '', true, isRefresh: true);
        }
        stockTradeController.initSymbol();
      },
    );
    if (MSXUserInfoManager().isLogin()) {
      _checkKYCController.getAuthModel();
    }
    _addListen();
    getSpotOrderLayout();
    getContinuouslyPlacingOrders();
    _getSPMarket();
    _scrollController = ScrollController();
    tickersChangeController = MSXTickersChangeController();
    availableChangeController = MSXAvailableChangeController();
    _stateChangeController = MSXStateChangeController();
    _orderTypeChangeController = MSXOrderTypeChangeController();
    getCanClickInputPrice();
    _depthRepository = MSXStockDepthRepository(
        getAmountPrecision: () {
          return currentSymbolConfig?.quantityPrecision ?? 4;
        },
        getSellOrderListOfOrderId: () {
          return MSXUserInfoManager().isLogin()
              ? orderingList
                      ?.filter((element) =>
                          element.side?.value == 'SELL' &&
                          element.symbol == currentSymbolConfig?.symbol)
                      .map((e) => e.orderId ?? '')
                      .toList() ??
                  []
              : [];
        },
        getBuyOrderListOfOrderId: () {
          return MSXUserInfoManager().isLogin()
              ? orderingList
                      ?.filter((element) =>
                          element.side?.value == 'BUY' &&
                          element.symbol == currentSymbolConfig?.symbol)
                      .map((e) => e.orderId ?? '')
                      .toList() ??
                  []
              : [];
        },
        getSellOrderList: () {
          return MSXUserInfoManager().isLogin()
              ? orderingList
                      ?.filter((element) =>
                          element.side?.value == 'SELL' &&
                          element.symbol == currentSymbolConfig?.symbol)
                      .map((e) => e.price?.toDouble() ?? 0)
                      .toList() ??
                  []
              : [];
        },
        getBuyOrderList: () {
          return MSXUserInfoManager().isLogin()
              ? orderingList
                      ?.filter((element) =>
                          element.side?.value == 'BUY' &&
                          element.symbol == currentSymbolConfig?.symbol)
                      .map((e) => e.price?.toDouble() ?? 0)
                      .toList() ??
                  []
              : [];
        },
        needFormatted: true,
        delegate: this,
        getPricePrecision: () {
          return currentSymbolConfig?.pricePrecision ?? 4;
        });

    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      logger.e("MSXTradeTabSelectEvent 路由通知 $event");

      if (event.tabIndex != null) {
        _tabController.animateTo(event.tabIndex!);
      }
      MSXBizType? eventBizType;
      if (event.type == MSXKlineMarketType.spot) {
        eventBizType = MSXBizType.spot;
      } else if (event.type == MSXKlineMarketType.margin) {
        eventBizType = MSXBizType.lever;
      } else if (event.type == MSXKlineMarketType.stock) {
        eventBizType = MSXBizType.stock;
      }
      if (eventBizType == widget.bizType) {
        var symbol = event.symbol;
        if (symbol == null || symbol.isEmpty || symbol == "") {

          final value = MSXStockTradePrefs.getStockTradeSymbol();
          symbol = value;
          changeSymbol(symbol!, true);
          _stateChangeController?.changeSide(event.side);

        } else {
          MSXStockTradePrefs.setStockTradeSymbol(symbol);
          changeSymbol(symbol, true);
          _stateChangeController?.changeSide(event.side);
        }
      }
    });
    _symbolChangeController = widget.symbolChangeController;
    _symbolChangeController.addListener(() {
      if (_symbolChangeController.bizType == MSXBizType.onChain ||
          _symbolChangeController.bizType == MSXBizType.spot) {
        return;
      }
      var symbol = _symbolChangeController.symbol ?? '00700_hkdj';
      MSXStockTradePrefs.setStockTradeSymbol(symbol);
      clearInputController.clearInput();
      setState(() {
        _askLists = [];
        _bidLists = [];
        _stockTicker24h = null;
      });
      changeSymbol(symbol, true);
    });

    _symbolChangeController.addListener(() {
      if (_symbolChangeController.bizType == MSXBizType.onChain ||
          _symbolChangeController.bizType == MSXBizType.spot) {
        return;
      }
      Scaffold.of(context).closeDrawer();
    });
    WidgetsBinding.instance.addObserver(this);
    _tickerRepository = MSXStockTickerRepository(delegate: this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        tabIndex = _tabController.index;
      });
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        getSpotOrderLayout();
        getStockTransferConfig();
        // stateController.startTask();
        getContinuouslyPlacingOrders();
        Future.value().then((value) {
          currentSymbolConfig?.symbol?.let((self) => changeSymbol(self, false));
          getCanClickInputPrice();
        });
        if (MSXUserInfoManager().isLogin()) {
          final isOpenAccountLast = _checkKYCController.authModel?.isOpenAccount ?? false;
          if (!isOpenAccountLast) {
            _checkKYCController.getAuthModel();
          }
        }
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        stateController.stopTask();
        _stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  ///切换市场后 or 获取到市场之后，请求的接口集合
  void _getCurrentInterface() {
    // _depthRepository.stopDepthFollow();
    currentSymbolConfig?.symbol?.let(((self) {
      _depthRepository.startDepthFollow(
          symbol: self, limit: currentSymbolConfig?.stockMarketType == MSXStockMarketType.us ? 1 : 5);
    }));
    //当前市场的24h ticker的接口请求和订阅
    //资产 balance的接口请求和订阅
    _startWsFollow();
    //获取当前委托列表
    getTradeEntrust();
    //资产列表
    getAssetList();
  }

  /// 获取国家
  void getCountry() {
    MSXCountryCodeRepository().getCountryInfos(userBehaviorEnum: MSXUserBehavior.all).then((value) {
      if (mounted) {
        setState(() {
          countryInfoModel = value;
        });
        if (countryInfoModel?.ipCountryCode == '1') {
          showBasicDialog(
              context: context,
              title: context.l10n().hint,
              content: context.l10n().stock_country_ip_error_tips,
              positiveText: context.l10n().i_know);
        }
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取白名单状态
  void getStockTransferConfig() {
    if (MSXUserInfoManager().isLogin()) {
      MSXStocksApi.getStockTransferLimit().then((value) {
        if (mounted) {
          setState(() {
            stockTransferLimit = value;
          });
          // if (stockTransferLimit?.isNonWhiteListUsers ?? false) {
          //   showBasicDialog(
          //     context: context,
          //     title: context.l10n().stock_apply_white_list_title,
          //     content: context.l10n().stock_apply_white_list_content,
          //     positiveText: context.l10n().partner_jc_apply_now,
          //     positiveOnPressed: () {
          //       context.popHybrid();
          //       var url = 'https://forms.gle/iKNxJnDVt486Pfpz7';
          //       MSXHostAppRepository()
          //           .hostAppInfoApi
          //           .getAppLanguage()
          //           .then((value) {
          //         switch (value) {
          //           case "zh-CN":
          //             url = "https://forms.gle/iKNxJnDVt486Pfpz7";
          //             break;
          //           case "zh-HK":
          //             url = "https://forms.gle/PzveuSZtPqoHv7T17";
          //             break;
          //           default:
          //             url = "https://forms.gle/TbEpxAHxjWn4yQ8E6";
          //             break;
          //         }
          //         pushToWebView(url: url);
          //       });
          //     },
          //   );
        }
        // }
      });
    }
  }

  void _startWsFollow() {
    //24h行情订阅
    currentSymbolConfig?.symbol?.let(((self) {
      _tickerRepository.startTickerFollow(symbol: self);
    }));
    if (MSXUserInfoManager().isLogin()) {
      _stockTradeWsRepository.startAssetFollow();
      _stockTradeWsRepository.startOrderFollow();
    } else {
      setState(() {
        _asset = null;
      });
    }
  }

  // 停止订阅
  void _stopWsFollow() {
    _tickerRepository.stopTickerFollow();
    _depthRepository.stopDepthFollow();
    if (MSXUserInfoManager().isLogin()) {
      _stockTradeWsRepository.stopAssetFollow();
      _stockTradeWsRepository.stopOrderFollow();
    }
  }

  //从sp中获取用户上次存储的市场
  void _getSPMarket() {

    final value = MSXStockTradePrefs.getStockTradeSymbol();
    changeSymbol(value, true);
  }

  //获取当前显示的市场配置
  void _getShowMarketConfig(String symbol, bool forceGetPrecision, {bool isRefresh = false}) async {
    MSXSpotMarketConfig? symbolBean;
    symbolBean = stocksDataController.getStockSymbol(symbol);
    if (symbolBean != null) {
      setState(() {
        currentSymbolConfig = symbolBean;
      });
    }
    stateController.symbol = symbol;
    await stateController.updateSymbolState();
    stateController.startTask();
    getSymbolTicker();
    _getCurrentInterface();
    _trackLoadTime();
  }

  //加入收藏/取消收藏, type:0 -> 存储 ; 1 -> 移除
  void setOption({required int type}) {
    favStockController.setOptional(context, currentSymbolConfig?.symbol ?? '', type == 0);
  }

  //撤单
  void cancelOrder(Pair<MSXSpotDoOrderModel, String?> value) {
    if (MSXUserInfoManager().isLogin()) {
      MSXUserBehaviorTracker().trackButtonClick('stock_cancel_order', screenName: 'stockTradeMain');
      MSXLoading.show();
      _stockTradeRepository.cancelOrder(value).then((value) {
        XCMToast.success(context.l10n().spot_order_canceled); //订单已撤销
        MSXLoading.dismiss();
        // 撤单接口成功不保证收到逐笔 WebSocket 事件，主动刷新当前委托列表。
        getTradeEntrust();
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  //撤销全部委托单
  void cancelAllOrder(bool isAllSymbol) {
    FocusScope.of(context).unfocus();
    showBasicDialog(
        context: context,
        title: context.l10n().spot_cancel_all,
        content: context.l10n().spot_cancel_all_ordering_tip,
        negativeText: context.l10n().no,
        positiveText: context.l10n().yes,
        positiveOnPressed: () {
          MSXLoading.show();
          Navigator.of(context).pop();
          _stockTradeRepository
              .cancelAllOrder(isAllSymbol ? null : currentSymbolConfig?.symbol, widget.bizType)
              .then((value) {
            XCMToast.success(context.l10n().spot_all_order_cancel); //全部订单已撤销
            MSXLoading.dismiss();
            // 批量撤单可能没有逐笔推送，刷新接口结果以同步页面状态。
            getTradeEntrust();
          }).onError((error, stackTrace) {
            MSXLoading.dismiss();
          });
        });
  }

  //当前委托单查询
  void getTradeEntrust() {
    if (MSXUserInfoManager().isLogin()) {
      _stockTradeRepository.getTradeEntrust(bizType: widget.bizType).then((value) {
        setState(() {
          orderingList = value;
        });
      }).onError((error, stackTrace) {});
    } else {
      setState(() {
        orderingList = null;
      });
    }
  }

  //获取资产列表
  void getAssetList() {
    if (MSXUserInfoManager().isLogin()) {
      getStockAssetList();
    } else {
      setState(() {
        stockBalanceList = null;
      });
    }
  }

  //现货币种资产列表获取
  void getStockAssetList() {
    MSXStocksApi.getStockAssetData().then((value) {
      _filtBalance(value);
    }).onError((error, stackTrace) {});
  }

  void _filtBalance(List<MSXStockAsset>? value) {
    List<MSXStockAsset>? assets = value
        ?.filter((element) => element.currency != "hkdj" && element.currency != "usdt")
        .toList();

    // 在筛选和转换为列表后，进行排序
    assets?.sort((a, b) {
      final aTotalAmount = a.totalAmount?.toDouble() ?? 0.0;
      final bTotalAmount = b.totalAmount?.toDouble() ?? 0.0;
      return bTotalAmount.compareTo(aTotalAmount);
    });
    setState(() {
      stockBalanceList = assets;
    });
  }

  /// 更多点击了
  Future<void> moreWidgetOnTap(MSXJCFuturesMoreType moreType) async {
    switch (moreType) {
      case MSXJCFuturesMoreType.recharge: //充值
        pushToDeposit(
            coin: state == 0
                ? currentSymbolConfig?.quoteCurrency
                : currentSymbolConfig?.baseCurrency);
        break;
      case MSXJCFuturesMoreType.transfer: //划转
        if (await _checkKYCController.checkKYC(context)) {
          String path = MSXRouterManifest.transferMain(
              MSXTransferAccountTag.Spot.value, MSXTransferAccountTag.Stock.value, "usdt", "");
          context.push(path);
        }
        break;
      case MSXJCFuturesMoreType.settings: //偏好设置
        context.push(MSXRouterManifest.stockPreferenceSetting);
        break;
      case MSXJCFuturesMoreType.tradeFee: //交易费率
        pushToWebView(url: MSXAppInfoManager().getBaseH5("rate"), title: context.l10n().jc_trade_fee);
        break;
      case MSXJCFuturesMoreType.favorites: //自选
        setOption(type: 0);
        break;
      case MSXJCFuturesMoreType.cancelFavorites: //取消自选
        setOption(type: 1);
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    super.dispose();
    _scrollController?.dispose();
    Get.delete<MSXStockStateController>(tag: 'stockTradePageTag');
    WidgetsBinding.instance.removeObserver(this);
  }

  var hasRecord = false; //是否记录过
  @override
  void didReceiveTickerData(MSXTickerModel data) {
    if (data.symbol == currentSymbolConfig?.symbol) {
      data.close?.let((self) {
        tickersChangeController.updateNewPrice(self);
      });
      setState(() {
        _stockTicker24h = data;
      });
    }
    if (isFirstLoadMarket) {
      setLastPriceAmountValue(_stockTicker24h?.close, _stockTicker24h?.symbol, false);
      isFirstLoadMarket = false;
    }
  }

  // 获取ticker数据
  void getSymbolTicker() {
    stockTradeController.stocksMarketModel.value =
        stocksDataController.getMarketModel(currentSymbolConfig?.symbol ?? '');
    if (mounted) {
      setState(() {
        _stockTicker24h =
            stockTradeController.stocksMarketModel.value!.ticker.value?.toTickerModel();
      });
    }
  }

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance) {
    if (spotBalance.bizType == widget.bizType) {
      setState(() {
        if (widget.bizType == MSXBizType.stock) {
          final currencyConfig =
              stocksDataController.getStockWithCurrencyId(currencyId: spotBalance.currency ?? '');
          _asset?[currencyConfig?.currency ?? ''] = MSXAvailable(
            quotaCurrency: currencyConfig?.currency,
            quoteAvailable: spotBalance.available.toString(),
            baseCurrency: currencyConfig?.currency,
            baseAvailable: spotBalance.available.toString(),
          );
        }
      });
      availableChangeController.updateAsset(_asset);
      getAssetList();
    }
  }

  @override
  void didReceiveTradeAssetChanged(MSXAvailableAsset? data) {
    if (data?.bizType == widget.bizType) {
      setState(() {
        _asset = data?.asset;
      });
      getAssetList();
      availableChangeController.updateAsset(_asset);
    }
  }

  @override
  void didReceiveTradeOrderChanged(List<MSXSpotOrderInfo>? list, List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data, MSXBizType? bizType) {
    if (bizType == widget.bizType) {
      if (list != null) {
        setState(() {
          orderingList = list;
        });
      }
      if (data != null) {
        if (data.type == MSXSpotDoOrderModel.market || data.type == MSXSpotDoOrderModel.limit) {
          var tempList = <MSXSpotOrderInfo>[];
          orderingList?.let((self) => tempList.addAll(self));

          if (data.state == 'NEW') {
            int index = tempList.indexWhere((element) => element.orderId == data.orderId);
            if (index != -1) {
              tempList[index] = data;
            } else {
              tempList.add(data);
            }
            tempList.sort((a, b) {
              if (a.time == null && b.time == null) {
                return 0;
              } else if (a.time == null) {
                return 1;
              } else if (b.time == null) {
                return -1;
              } else {
                return b.time!.compareTo(a.time!);
              }
            });
          } else if (data.state == 'PARTIALLY_FILLED') {
            int index = tempList.indexWhere((element) => element.orderId == data.orderId);
            if (index != -1) {
              index.let((self) => tempList[self] = data);
            } else {
              tempList.add(data);
              tempList.sort((a, b) {
                if (a.time == null && b.time == null) {
                  return 0;
                } else if (a.time == null) {
                  return 1;
                } else if (b.time == null) {
                  return -1;
                } else {
                  return b.time!.compareTo(a.time!);
                }
              });
            }
          } else {
            tempList.removeWhere((element) => element.orderId == data.orderId);
          }
          if (mounted) {
            setState(() {
              orderingList = tempList;
            });
          }
        }
      }
    }
  }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {
    //合约的标记，最新价ws，在现货中无需实现
  }

  @override
  void didReceiveDepthData(
      {required String symbol, required List<MSXDepthItem> asks, required List<MSXDepthItem> bids}) {
    // var seller1stPrice = asks.firstOrNull?.price;
    // var buyer1stPrice = bids.firstOrNull?.price;
  }

  @override
  void didReceiveFormattedDepthData(
      String symbol, List<MSXDepthItemModel> listBuy, List<MSXDepthItemModel> listSell) {
    if (mounted) {
      setState(() {
        _askLists = listSell;
        _bidLists = listBuy;
      });
    }
  }

  ///给价格输入框设置最新值 ,父组件调用子组件的方法
  void setLastPriceAmountValue(String? lastPrice, String? symbol, bool? isUserClick) {
    depthClickController.setLastPrice(lastPrice, symbol, isUserClick);
  }

  ///给数量输入框设置值
  void setLastPriceOfAmountValue(String? amount, String? symbol) {
    depthClickController.setAmountValue(amount, symbol);
  }
}
