import 'dart:io';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_sticky_widget_delegate.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';
import 'package:msx/msx_home_futures/msx_ex/msx_build_context_ex.dart';
import 'package:msx/msx_k_line/msx_coin_introduction_page.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_track/msx_kline_events_tracker.dart';
import 'package:msx/msx_k_line/msx_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
import 'package:msx/msx_k_line/msx_widget/msx_favorite_button.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_loading_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_tab_bar.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_open_quotation_countdown_widget.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_chart_setting_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_drawer_page.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:screenshot/screenshot.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_k_line_information.dart';
import 'package:msx/msx_home_futures/msx_futures_drawer_widget.dart';
import 'package:msx/msx_quota/msx_drawer/msx_spot_drawer_widget.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';

class MSXKLineMainPage extends ConsumerStatefulWidget {
  const MSXKLineMainPage({
    super.key,
    required this.marketType,
    required this.symbol,
    this.klineSymbolController,
    this.initPrice,
    this.enterFrom,
  });

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆、11:股票
  final String marketType;

  /// 市场名
  final String symbol;

  final String? initPrice;

  /// 来源
  final String? enterFrom;

  final MSXKlineSymbolController? klineSymbolController;

  @override
  ConsumerState<MSXKLineMainPage> createState() => MSX_KLineMainPageState();
}

class MSX_KLineMainPageState extends ConsumerState<MSXKLineMainPage>
    with TickerProviderStateMixin, WidgetsBindingObserver, LifecycleAware, LifecycleMixin
    implements MSXKlineDataListener {
  late TabController _tabController;
  late TabController _topTabController;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();

  /// 市场类型
  late MSXKlineMarketType _marketType;

  /// 市场名
  late String _symbol;

  /// 是否开盘
  bool _isOpen = true;

  // 开盘时间
  int? _openTime;

  final ScreenshotController _kLineScreenshotController = ScreenshotController();
  final ScreenshotController _screenshotController = ScreenshotController();

  /// 已加载收藏市场
  bool _isLoadedFavorite = false;

  /// 是否收藏市场
  bool _isFavorite = false;

  /// 现货收藏
  List<MSXSpotSymbolStar> _spotFavorites = [];

  /// 合约收藏
  List<String> _futuresFavorites = [];

  /// 是否支持合约
  bool _isFutures = false;

  /// 是否支持杠杆
  bool _isLever = false;

  /// 是否支持现货
  bool _isSpot = false;

  /// 现货市场配置
  MSXSpotMarketConfig? _spotMarketConfig;

  /// 合约市场配置
  MSXFuturesSymbolModel? _futuresMarketConfig;

  /// 板块
  List<String> _plates = [];

  /// 行情
  MSXMarketCurrentHeaderWidgetModel? _ticker;

  /// 是否显示K线图，否为深度图
  bool _isShowKChart = true;

  /// K线数据
  List<KLineEntity>? _klineDatas;

  /// 是否加载失败
  bool _isLoadKlineDataFailure = false;

  /// 是否正在加载数据
  bool _isLoading = true;

  // tab索引
  int _tabIndex = 0;

  // 价格精度
  int _pricePrecision = 4;

  // 折合深度数量
  int _depthPrecisionMerge = 5;

  // 深度选择的价格精度
  int _selectedPricePrecision = 4;
  int? _lastSelectedPricePrecision;
  List<MSXDepthItemWidgetModel>? _depthDatas;

  List<DepthEntity>? _bidEntitys;
  List<DepthEntity>? _askEntitys;

  /// 最新成交
  List<MSXTradeRecordWidgetModel>? _tradeRecords;

  late MSXKlineDataRepository _klineDataRepository;

  final _hostAppInfoApi = HostAppInfoApi();

  final _coinIntroductionController = MSXCoinIntroductionController();
  final _futuresInformationController = MSXFuturesInformationController();

  // 历史买卖订单
  List<HistoryOrderEntity>? _historyOrders;

  // 当前委托订单
  List<CurrentOrderEntity>? _currentOrders;

  // 当前持仓以及浮盈
  List<PositionEntity>? _currentPositions;
  int? _visibleTimestamp;
  bool _hasReportedLoadTime = false;

  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXKLineEventsTracker.trackTradeStayTime(
          visibleTime: _visibleTimestamp!, leaveTime: leaveTimestamp, klineMarketType: _marketType);
      _visibleTimestamp = null;
    }
  }

  /// 画线控制器
  final _drawingLineController = DrawingLineController();

  /// 市场名
  String get _marketName {
    if (_marketType == MSXKlineMarketType.spot || _marketType == MSXKlineMarketType.margin) {
      return _marketType.getSliderViewShowName(_symbol, spotConfig: _spotMarketConfig);
    } else if ( _marketType == MSXKlineMarketType.uType) {
      final symbolName =
      _marketType.getSliderViewShowName(_symbol, futuresConfig: _futuresMarketConfig);
      return symbolName;
    } else {
      final symbolName =
          _marketType.getSliderViewShowName(_symbol, futuresConfig: _futuresMarketConfig);
      final typeName = _marketType.getPerpetualName(context, _symbol, _futuresMarketConfig);
      return '$symbolName $typeName';
    }
  }

  List<Widget>  _getTag() {
    if( _marketType == MSXKlineMarketType.uType){
      final typeName = _marketType.getPerpetualName(context, _symbol, _futuresMarketConfig);
      return [
       const SizedBox(width: 4),
        Container(
          decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(2)
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4,vertical: 1),
          child: Text(typeName,style: context.cvColors().textFirst.s10W400,),
        )
      ];
    }else{
      return [];
    }
  }

  void _initKlineConfig() {
    //更新缓存里的kline配置信息
    MSXKlineSettingsLocalRepository.initKLineConfiguration();
  }

  @override
  void initState() {
    super.initState();
    _initKlineConfig();
    WidgetsBinding.instance.addObserver(this);
    _marketType = MSXKlineMarketType.fromString(widget.marketType) ?? MSXKlineMarketType.spot;
    _symbol = widget.klineSymbolController?.symbol ?? widget.symbol;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      MSXKLineEventsTracker.trackKLineMainPageEnter(
          klineMarketType: _marketType, symbol: _symbol, enterFrom: widget.enterFrom);
    });

    _getFavorites();
    eventBus.on<MSXCollectEvent>().listen((event) {
      if (!mounted) {
        return;
      }
      bool spot = _marketType == MSXKlineMarketType.spot && event.page == "spotList";
      bool future = _marketType == MSXKlineMarketType.uType && event.page == "futureList";
      if (spot || future) {
        _getFavorites();
      }
    });

    getSymbolTicker();

    _tabController = TabController(length: 2, vsync: this);
    _topTabController = TabController(length: 2, vsync: this);

    _klineDataRepository =
        MSXKlineDataRepository(delegate: this, marketType: _marketType, symbol: _symbol);
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        MSXEventsTrackUtil.track(futuresChartViewEvent, properties: {
          'symbol': _symbol,
          'trade_market_type': _marketType.isSpot ? 'spot' : 'futures',
          'contract_type': _marketType.eventTrackType
        });
        _startWsFollow();
        getSymbolTicker();
        _updateMarketConfig();
        _updateDrawConfig();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        _stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void dispose() {
    _drawingLineController.dispose();
    _tabController.dispose();
    _topTabController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasReportedLoadTime && _visibleTimestamp != null && !_isLoading) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXKLineEventsTracker.trackTradeLoadTime(
        klineMarketType: _marketType,
        loadTimeDiff: loadTimeDiff,
      );
    }

    String base;
    String quote;
    int? pricePrecision;

    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        if (_spotMarketConfig != null) {
          base = _spotMarketConfig?.baseCurrency ?? '-';
          quote = _spotMarketConfig?.quoteCurrency ?? '-';
        } else {
          base = _symbol.split('_').first;
          quote = _symbol.split('_').last;
        }
        pricePrecision = _spotMarketConfig?.pricePrecision;
        break;
      default:
        if (_futuresMarketConfig != null) {
          base = _futuresMarketConfig?.baseCoin ?? '-';
          quote = _futuresMarketConfig?.quoteCoin ?? '-';
        } else {
          base = _symbol.split('_').first;
          quote = _symbol.split('_').last;
        }
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        break;
    }

    List<Widget> contentList = [];

    contentList.add(_buildChartWidget(base, quote, pricePrecision));

    if (_marketType == MSXKlineMarketType.spot || _marketType == MSXKlineMarketType.margin) {
      contentList.add(MSXCoinIntroductionPage(
        coin: base,
        controller: _coinIntroductionController,
      ));
    } else {
      contentList.add(MSXFuturesKLineInformationPage(
        symbol: _symbol,
        futuresTypeApi: _marketType.futuresTypeApi(),
        controller: _futuresInformationController,
      ));
    }
    return Screenshot(
      controller: _kLineScreenshotController,
      child: Scaffold(
        key: _scaffoldKey,
        appBar: MSXJCAppBar(
          titleLeft: true,
          titleWidth: kJCScreenUtil.screenWidth - 140,
          titleWidget: InkWell(
            onTap: _onOpenSymbolDrawer,
            child: Row(
              children: [
                const SizedBox(width: 12),
                Text(
                  _marketName,
                  style: context.h10().copyWith(color: context.cvColors().textFirst),
                ),
                ..._getTag(),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxKLineDownArrow,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop),
                ),
              ],
            ),
          ),
          actions: [
            MSXFavoriteButton(
              onTap: () {
                if (_isLoadedFavorite) {
                  MSXEventsTrackUtil.track(
                      _isFavorite
                          ? futuresFavoriteSymbolAddClick
                          : futuresFavoriteSymbolRemoveClick,
                      properties: {
                        'symbol': _symbol,
                        'trade_market_type': _marketType.isSpot ? 'spot' : 'futures',
                        'contract_type': _marketType.eventTrackType
                      });
                  _isFavorite ? _removeFavorite() : _addFavorite();
                }
              }, isFavorite: _isFavorite,
            ),
            InkWell(
              onTap: _share,
              child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxKShare),
                  width: 24,
                  height: 24,
              ),
            ),
          ],
        ),
        drawerEnableOpenDragGesture: false,
        drawer: _marketType.isSpot
            ? Drawer(
                width: kJCScreenUtil.screenWidth * 4 / 5,
                child: MSXSpotDrawerWidget(
                  bizType: _marketType == MSXKlineMarketType.spot ? MSXBizType.spot : MSXBizType.lever,
                  clickSymbolCallback: (value) {
                    context.safePop();
                    _changeSymbol(symbol: MSXSymbolCallbackModel().getSymbol(value) ?? '');
                  },
                  fromPageName: 'trade_spot_kline_sidebar_search',
                ),
              )
            : Drawer(
                width: kJCScreenUtil.screenWidth * 4 / 5,
                child: MSXJCFuturesDrawerWidget(
                  coinType: _marketType,
                  clickSymbolCallback: (infoItem) {
                    context.safePop();
                    final symbol = infoItem.symbol;
                    _changeSymbol(symbol: symbol);
                  },
                  fromPageName: 'futures_usdt_kline_sidebar_search',
                ),
              ),
        body: Column(
          children: [
            _buildTopTab(),
            Expanded(
              child: TabBarView(
                controller: _topTabController,
                children: contentList,
              ),
            ),
            _bottomWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopTab() {
    List<Tab> tabs = [
      Tab(text: context.l10n().kline_chart_tab_name, height: 40),
      Tab(text: context.l10n().k_line_infomation, height: 40),
    ];
    return Container(
      height: 40,
      width: double.infinity,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 0.5,
          ),
        ),
      ),
      child: TabBar(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        controller: _topTabController,
        padding: EdgeInsets.zero,
        isScrollable: true,
        indicator: const MSXJCCustomIndicator(radius: 1),
        unselectedLabelStyle: context.cvColors().textThird.s14W500,
        labelStyle: context.cvColors().textFirst.s14W500,
        labelPadding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
        tabs: tabs,
        onTap: (value) {},
      ),
    );
  }

  Widget _buildChartWidget(String base, String quote, int? pricePrecision) {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount = mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;

    final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
    double marketCurrentHeight = 102;
    final double headerHeight = marketCurrentHeight +
        (_isOpen
            ? _klineDatas == null
                ? 400
                : _isShowKChart
                    ? (charHeight + secondaryCount * 64 + 64)
                    : 332
            : 400);

    List<Tab> tabs = [
      Tab(text: context.l10n().k_line_entrust_order, height: 38),
      Tab(text: context.l10n().k_line_latest_transaction, height: 38),
    ];
    List<Widget> tabBarViews = [
      MSXDepthPage(
        marketType: _marketType,
        quote: MSXCurrencyConfigRepository().getCurrencyConfig(currency: quote)?.displayName ??
            quote.toUpperCase(),
        base: MSXCurrencyConfigRepository().getCurrencyConfig(currency: base)?.displayName ??
            base.toUpperCase(),
        datas: _depthDatas,
        symbolModel: _futuresMarketConfig,
        precisionWidget: _precisionWidget(),
      ),
      MSXTradeRecordPage(
        datas: _tradeRecords,
        pricePrecision: pricePrecision,
        symbolModel: _futuresMarketConfig,
        marketType: _marketType,
      ),
    ];

    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () {
        return 40;
      },
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverPersistentHeader(
            delegate: MSXStickyWidgetDelegate(
              child: PreferredSize(
                preferredSize: Size.fromHeight(headerHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: marketCurrentHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: MSXMarketCurrentHeaderWidget(
                        model: _ticker,
                        base: base,
                        quote: quote,
                        plates: _plates,
                      ),
                    ),
                    _isOpen
                        ? _isLoadKlineDataFailure
                            ? SizedBox(
                                height: 400,
                                width: double.infinity,
                                child: InkWell(
                                  onTap: _refresh,
                                  child: const MSXKLineLoadingWidget(state: MSXKLineLoadingState.failure),
                                ),
                              )
                            : _klineChartWidget()
                        : SizedBox(
                            height: 400,
                            width: double.infinity,
                            child: MSXOpenQuotationCountdownWidget(
                              endTime: _openTime ?? 0,
                              isCallAuction: _spotMarketConfig?.isCallAuction,
                              complete: () async {
                                setState(() {
                                  _isOpen = true;
                                });
                                _startWsFollow();
                                await _updateMarketConfig();
                              },
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ),
          // SliverPersistentHeader(
          //   delegate: MSXStickyWidgetDelegate(
          //     child: PreferredSize(
          //       child: Container(),
          //     ),
          //   ),
          // ),
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXKLineTabBarDelegate(
              controller: _tabController,
              tabs: [
                context.l10n().k_line_entrust_order,
                context.l10n().k_line_latest_transaction
              ],
              onChanged: (index) {
                setState(() {
                  _tabIndex = index;
                });
              },
            ),
          ),
          // SliverPersistentHeader(
          //   pinned: true,
          //   delegate: MSXStickyWidgetDelegate(
          //     child: PreferredSize(
          //       preferredSize: const Size.fromHeight(44),
          //       child: Container(
          //         decoration: BoxDecoration(
          //           color: context.cvColors().bgFirst,
          //           border: Border(
          //             bottom: BorderSide(
          //               width: 0.5,
          //               color: context.cvColors().borderSubtle,
          //               style: BorderStyle.solid,
          //             ),
          //           ),
          //         ),
          //         child: Row(
          //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //           children: [
          //             Align(
          //               alignment: Alignment.centerLeft,
          //               child: TabBar(
          //                 dividerHeight: 0,
          //                 tabAlignment: TabAlignment.start,
          //                 controller: _tabController,
          //                 padding: EdgeInsets.zero,
          //                 isScrollable: true,
          //                 indicator: MSXJCCustomIndicator(),
          //                 unselectedLabelStyle: context.cvColors().textThird.s14W500,
          //                 labelStyle: context.cvColors().textFirst.s14W500,
          //                 labelPadding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
          //                 tabs: tabs,
          //                 onTap: (value) {
          //                   setState(() {
          //                     _tabIndex = value;
          //                   });
          //                 },
          //               ),
          //             ),
          //             Offstage(
          //               offstage: _tabIndex != 0,
          //               child: _precisionWidget(),
          //             ),
          //           ],
          //         ),
          //       ),
          //     ),
          //   ),
          // ),
        ];
      },
      body: Container(
        color: context.cvColors().bgFirst,
        child: TabBarView(
          controller: _tabController,
          children: tabBarViews,
        ),
      ),
    );
  }

  Widget _klineChartWidget() {
    final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount = mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;
    MSXKlineInterval interval;
    bool isSpot;
    int? pricePrecision;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        isSpot = true;
        interval = mKlineDataParamsWatcher?.spotSelectedInterval ?? MSXKlineInterval.minute15;
        pricePrecision = _spotMarketConfig?.pricePrecision;

        break;
      default:
        isSpot = false;
        interval = mKlineDataParamsWatcher?.futuresSelectedInterval ?? MSXKlineInterval.minute15;
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        break;
    }

    return SizedBox(
      height: _isShowKChart ? (charHeight + secondaryCount * 64 + 64) : 332,
      width: double.infinity,
      child: MSXKChartMainWidget(
        marketType: _marketType,
        controller: _drawingLineController,
        chartHeight: charHeight,
        secondaryChartCount: secondaryCount,
        isShowKChart: _isShowKChart,
        klineDatas: _klineDatas,
        bidEntitys: _bidEntitys,
        askEntitys: _askEntitys,
        selectedInterval: _isShowKChart ? interval : null,
        pricePrecision: pricePrecision,
        isLoading: _isLoading,
        historyOrders: _historyOrders,
        currentOrders: _currentOrders,
        currentPositions: _currentPositions,
        onSelectedInterval: (interval) {
          _isShowKChart = true;
          _klineDataRepository.updateTimeInterval(interval);
          setState(() {
            _isLoading = true;
          });
          final paramsState = ref.read(klineDataParamsProvider.notifier);
          switch (_marketType) {
            case MSXKlineMarketType.spot:
            case MSXKlineMarketType.margin:
              paramsState.updateSpotSelectedInterval(interval);
              break;
            default:
              paramsState.updateFuturesSelectedInterval(interval);
              break;
          }
        },
        onLoadMore: () {
          if (_klineDatas != null && _klineDatas!.isNotEmpty) {
            final endTime = _klineDatas?.first.time;
            if (endTime != null) {
              setState(() {
                _isLoading = true;
              });
              _klineDataRepository.getKlineHistory(interval: interval.key(), endTime: endTime);
            }
          }
        },
        onDepthChart: () {
          setState(() {
            _isShowKChart = false;
          });
        },
        onSetting: () {
          showChartSettingDialog(
            context,
            marketType: _marketType,
            onDrawLine: () {
              final paramsState = ref.read(klineDrawParamsProvider.notifier);
              paramsState.updateDrawState(true);
              _hostAppInfoApi.setApplicationRotation(true).then((value) =>
                  SystemChrome.setPreferredOrientations([
                    Platform.isAndroid
                        ? DeviceOrientation.landscapeLeft
                        : DeviceOrientation.landscapeRight
                  ])
              );
            },
          );
        },
        onFullScreen: () {
          _hostAppInfoApi.setApplicationRotation(true).then((value) =>
              SystemChrome.setPreferredOrientations([
                Platform.isAndroid
                    ? DeviceOrientation.landscapeLeft
                    : DeviceOrientation.landscapeRight
              ])
          );
        },
        onSortIntervals: () {
          context.push(MSXRouterManifest.kLineIntervalSortPage(marketType: _marketType));
        },
      ),
    );
  }

  /// 精度设置
  Widget _precisionWidget() {
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        break;
      default:
        break;
    }

    return InkWell(
      onTap: () {
        _onDepthMarge();
      },
      child: Container(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Container(
          // constraints: BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.only(left: 8,right: 4,top: 5,bottom: 5),
          decoration: ShapeDecoration(shape: const StadiumBorder(),
              color: context.cvColors().bgSecond,),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pow(10, -_selectedPricePrecision).toDecimalString()?.toIndentString() ?? '-',
                style: context.cvColors().textFirst.s10W400,
              ),
             const SizedBox(width: 8),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKPrecisionArrowDown, noDark: true),
                width: 16,
                height: 16,
                fit: BoxFit.scaleDown,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 底部控件
  Widget _bottomWidget() {
    return SizedBox(
      height: 64 + 8 + MediaQuery.of(context).padding.bottom,
      child: MSXKLineBottomActionWidget(
        marketType: _marketType,
        symbol: _symbol,
        isFutures: _isFutures,
        ///杠杆本期暂不支持
        isLever: false,
        isSpot: _isSpot,
        onBuy: () {
          _trade(side: 'BUY');
        },
        onSell: () {
          _trade(side: 'SELL');
        },
        onFutures: () {
          pushToFuturesUsdMTrade(symbol: _symbol);
        },
        onMargin: () {
          pushToMarginTrade(symbol: _symbol);
        },
        onSpot: () {
          pushToSpotTrade(symbol: _symbol);
        },
        onEarlyWarning: () {
          if (MSXUserInfoManager().isLogin()) {
            context.push(MSXRouterManifest.earlyWarningPage(type: _marketType, symbol: _symbol));
          } else {
            pushToLogin();
          }
        },
      ),
    );
  }

  /// 选择市场抽屉
  void _onOpenSymbolDrawer() async {
    if (_marketType == MSXKlineMarketType.spot) {
      _openSymbolDrawer();
    } else {
      final result = await MSXMarketFuture.openSpotDrawer(context: context);
      if (result != null) {
        _changeSymbol(symbol: result.symbol);
      }
    }
  }

  Future _openSymbolDrawer() {
    return Navigator.push(
      context,
      ModalSheetRoute(
        swipeDismissible: true,
        barrierDismissible: true,
        viewportPadding: const EdgeInsets.only(top: 100),
        builder: (context) => Sheet(
          scrollConfiguration: const SheetScrollConfiguration(),
          decoration: MaterialSheetDecoration(
            size: SheetSize.stretch,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            color: context.cvColors().bgFirst,
          ),
          child: MSXSpotDrawer(
            clickSymbolCallback: (value) {
              _changeSymbol(symbol: value['symbol']);
              context.popHybrid();
            },
          ),
        ),
      ),
    );
  }

  /// 改变市场
  void _changeSymbol({required String symbol}) {
    if (_symbol != symbol) {
      _symbol = symbol;
      widget.klineSymbolController?.updateSymbol(symbol: symbol);
      _clearData();
      _refresh();
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          String base;
          if (_spotMarketConfig != null) {
            base = _spotMarketConfig?.baseCurrency ?? '-';
          } else {
            base = _symbol.split('_').first;
          }
          final etfConfig = MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: _symbol);
          _coinIntroductionController.updateCurrency(
            currency: etfConfig != null ? _symbol : base,
          );
          break;
        default:
          _futuresInformationController.updateSymbol(
              data: _symbol, api: _marketType.futuresTypeApi());
          break;
      }
    }
  }

  void _onDepthMarge() {
    var precisions = List.generate(
        _depthPrecisionMerge, (index) => pow(10, index - _pricePrecision).toDecimalString() ?? '-');
    var showList = precisions.map((e) => e.toIndentString() ?? e).toList();

    showItemChooseDialog(context,
            selectedIndex: _pricePrecision - _selectedPricePrecision,
            list: precisions,
            showList: showList)
        .then((value) {
      final index = value['index'];
      if (index is int) {
        setState(() {
          _selectedPricePrecision = _pricePrecision - index;
          _lastSelectedPricePrecision = _selectedPricePrecision;
          _klineDataRepository.changeDepthStep(precisions[index]);
        });
      }
    });
  }

  /// 清理数据
  void _clearData() {
    setState(() {
      _ticker = null;
      _klineDatas = null;
      _bidEntitys = null;
      _askEntitys = null;
      _depthDatas = null;
      _tradeRecords = null;
      _historyOrders = null;
      _currentOrders = null;
      _currentPositions = null;
      _lastSelectedPricePrecision = null;
    });
  }

  /// 刷新
  void _refresh() {
    setState(() {
      _isLoadKlineDataFailure = false;
      _isLoading = true;
    });
    _updateMarketConfig();
    _updateDrawConfig();
    _getFavorites();

    _klineDataRepository.changeSymbol(symbol: _symbol);
  }

  /// 开始订阅
  void _startWsFollow() {
    _klineDataRepository.startWsFollow();
  }

  /// 停止订阅
  void _stopWsFollow() {
    _klineDataRepository.stopWsFollow();
  }

  /// 更新市场配置
  Future<dynamic> _updateMarketConfig() async {
    List<String> plates = [];
    int? pricePrecision;
    int? depthPrecisionMerge;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _spotMarketConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
        pricePrecision = _spotMarketConfig?.pricePrecision;
        depthPrecisionMerge = _spotMarketConfig?.depthMergePrecision;
        final totalPlates = await MSXSpotRepository().plate();

        plates = _spotMarketConfig?.plates?.mapNotNull((e) {
              if (totalPlates != null) {
                return totalPlates
                    .filter((element) => element.id == e.toString())
                    .firstOrNull
                    ?.plate;
              } else {
                return null;
              }
            }).toList() ??
            [];
        break;
      default:
        _futuresMarketConfig = MSXFuturesMarketConfigRepository()
            .getFuturesMarketConfig(symbol: _symbol, isUFutures: _marketType.isFutureU);
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        depthPrecisionMerge = _futuresMarketConfig?.depthPrecisionMerge;

        plates = [];
        break;
    }
    _pricePrecision = pricePrecision ?? 4;
    _depthPrecisionMerge = depthPrecisionMerge ?? 5;

    _lastSelectedPricePrecision ??= _pricePrecision;
    _selectedPricePrecision = _lastSelectedPricePrecision!;
    _klineDataRepository.changeDepthStep(pow(10, -_selectedPricePrecision).toDecimalString() ?? '');
    setState(() {
      _plates = plates.take(3).toList();
    });

    _checkIsOpen();

    switch (_marketType) {
      case MSXKlineMarketType.spot:
        final marginConfig = MSXLeverMarketConfigRepository().getLeverMarketConfig(symbol: _symbol);
        final result = MSXFuturesMarketConfigRepository().isContract(symbol: _symbol);
        _isLever = marginConfig != null;
        _isSpot = true;
        setState(() {
          _isFutures = result == true;
        });
        break;
      case MSXKlineMarketType.margin:
        final result = MSXFuturesMarketConfigRepository().isContract(symbol: _symbol);
        _isLever = true;
        _isSpot = true;
        setState(() {
          _isFutures = result == true;
        });
        break;
      default:
        final spotConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
        final marginConfig = MSXLeverMarketConfigRepository().getLeverMarketConfig(symbol: _symbol);
        _isLever = marginConfig != null;
        _isSpot = spotConfig != null;
        setState(() {
          _isFutures = true;
        });
        break;
    }
    return;
  }

  /// 更新画线相关配置
  void _updateDrawConfig() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
      final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;
      final drawingLines = mKlineDrawParamsWatcher.drawingLines;
      final lines = drawingLines[_marketType.typeKey + _symbol];
      lines?.forEach((element) {
        element.isActive = false;
      });
      _drawingLineController.isHidden = isHiddenDrawingLine;
      _drawingLineController.updateDrawingLines(lines ?? []);
    });
  }

  /// 是否开盘
  void _checkIsOpen() async {
    var isOpen = true;
    int? openTime;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        if (_spotMarketConfig != null &&
            _spotMarketConfig?.state == MSXSpotMarketState.offline &&
            _spotMarketConfig?.nextState == MSXSpotMarketState.online &&
            _spotMarketConfig?.nextStateTime != null) {
          isOpen = false;
          openTime = _spotMarketConfig!.nextStateTime!;
        }
        break;
      default:
        if (_futuresMarketConfig != null && _futuresMarketConfig?.onboardDate != null) {
          isOpen = false;
          openTime = _futuresMarketConfig!.onboardDate;
        }
        break;
    }

    final currentTime = await MSXSpotRepository().time() ?? DateTime.now().millisecondsSinceEpoch;
    if ((openTime ?? 0) < currentTime) {
      isOpen = true;
      eventBus.fire(MSXSystemTimeNotification(currentTime: currentTime));
    }

    /// 修改集合竞价逻辑：state != online && isListing == 1
    if (_marketType == MSXKlineMarketType.spot) {
      if (_spotMarketConfig?.state != MSXSpotMarketState.online &&
          _spotMarketConfig?.isCallAuction == true) {
        isOpen = false;
        openTime = _spotMarketConfig?.listingEndTime;
      }
    }
    setState(() {
      _isOpen = isOpen;
      _openTime = openTime;
    });
  }

  /// 获取收藏
  void _getFavorites() {
    // if (MSXUserInfoManager().isLogin()) {
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        MSXQuotaRepo().obtainOptionalList().then((value) {
          _spotFavorites = value ?? [];
          var filterResult = _spotFavorites.where((element) => element.symbol == _symbol).toList();
          _isLoadedFavorite = true;
          setState(() {
            _isFavorite = filterResult.isNotEmpty;
          });
        }).onError((error, stackTrace) {
          _isLoadedFavorite = true;
        });
        break;
      default:
        if (_marketType.isDemoFutures()) {
          MSXFuturesRepository(type: _marketType).collectionList().then((value) {
            _futuresFavorites = value ?? [];
            _isLoadedFavorite = true;
            setState(() {
              _isFavorite = _futuresFavorites.contains(_symbol);
            });
          }).onError((error, stackTrace) {
            _isLoadedFavorite = true;
          });
        } else {
          MSXFuturesQuotaRepo().getOptionalList().then((value) {
            _futuresFavorites = value?.map((e) => e.symbol ?? '').toList() ?? [];
            _isLoadedFavorite = true;
            setState(() {
              _isFavorite = _futuresFavorites.contains(_symbol);
            });
          }).onError((error, stackTrace) {
            _isLoadedFavorite = true;
          });
        }
        break;
    }
    // }
  }

  /// 添加收藏
  void _addFavorite() {
    // if (!MSXUserInfoManager().isLogin()) {
    //   pushToLogin();
    //   return;
    // }
    if (!_isFavorite) {
      _isLoadedFavorite = false;
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          MSXQuotaRepo().changeOptional(_symbol, type: 0).then((value) {
            _getFavorites();
            eventBus.fire(MSXCollectEvent(page: 'spotList'));
            XCMToast.success(context.l10n().collect_success);
          }).onError((error, stackTrace) {
            _isLoadedFavorite = true;
          });
          break;
        default:
          MSXFuturesQuotaRepo().setOptional(_symbol, type: 0, marketType: _marketType).then((value) {
            _getFavorites();
            eventBus.fire(MSXCollectEvent(page: 'futureList'));
            XCMToast.success(context.l10n().collect_success);
          }).onError((error, stackTrace) {
            _isLoadedFavorite = true;
            logger.e(error.toString());
          });
          break;
      }
    }
  }

  /// 移除收藏
  void _removeFavorite() {
    // if (!MSXUserInfoManager().isLogin()) {
    //   pushToLogin();
    //   return;
    // }
    if (_isFavorite) {
      _isLoadedFavorite = false;
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          var filterResult = _spotFavorites.where((element) => element.symbol == _symbol).toList();
          if (filterResult.isNotEmpty) {
            var favo = filterResult.first;
            MSXQuotaRepo().changeOptional(favo.symbol ?? '', type: 1).then((value) {
              _getFavorites();
              eventBus.fire(MSXCollectEvent(page: 'spotList'));
              XCMToast.success(context.l10n().cancel_collect_success);
            }).onError((error, stackTrace) {});
          }
          break;
        default:
          if (_futuresFavorites.contains(_symbol)) {
            MSXFuturesQuotaRepo().setOptional(_symbol, type: 1, marketType: _marketType).then((value) {
              _getFavorites();
              eventBus.fire(MSXCollectEvent(page: 'futureList'));
              XCMToast.success(context.l10n().cancel_collect_success);
            }).onError((error, stackTrace) {
              logger.e(error.toString());
            });
          }
          break;
      }
    }
  }

  /// 分享
  void _share() {
    MSXLoading.show();
    if (_marketType == MSXKlineMarketType.spot || _marketType == MSXKlineMarketType.margin) {
      //todo 暂时去掉部分埋点
      // FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Trade_Kline_Share_click);
    } else {
      //todo 暂时去掉部分埋点
      // FirebaseAnalyticsUtil.logEvent(
      //     FireBaseEnum.APP_Futures_Kline_Share_click);
    }
    _kLineScreenshotController.capture().then((value) {
      if (value != null) {
        final klineImage = Image.memory(value);

        _screenshotController
            .captureFromWidget(
                klineChartShareWidget(
                  context: context,
                  image: klineImage,
                ),
                delay: const Duration(milliseconds: 50))
            .then((value) {
          MSXLoading.dismiss();

          showKlineShareWidget(context, imageValue: value);
        });
      }
    });
  }

  /// 交易 [side] `BUY`为买，`SELL`为卖
  void _trade({required String side}) {
    MSXKLineEventsTracker.trackKLineMainPageClick(
        klineMarketType: _marketType,
        symbol: _symbol,
        enterFrom: widget.enterFrom,
        isBtnBuy: side == 'BUY');
    switch (_marketType) {
      case MSXKlineMarketType.spot:
        pushToSpotTrade(symbol: _symbol, side: side);
        break;
      case MSXKlineMarketType.margin:
        pushToMarginTrade(symbol: _symbol, side: side);
        break;
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
        pushToFuturesUsdMTrade(symbol: _symbol, side: side);
        break;
      case MSXKlineMarketType.forceType:
        pushToFuturesForceTrade(symbol: _symbol, side: side);
        break;
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
        pushToFuturesCoinMTrade(symbol: _symbol, side: side);
        break;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        MSXHostAppRepository().hostAppInfoApi.sendNotification(
            'kTradeSideChange', {'symbol': _symbol, 'marketType': widget.marketType, 'side': side});
        context.popHybrid();
        break;
    }
  }

  // 行情更新
  @override
  void tickerDataUpdate(MSXMarketCurrentHeaderWidgetModel? ticker) {
    if (mounted) {
      setState(() {
        if (ticker != null) {
          _ticker = ticker;
        }
      });
    }
  }

  // 净值更新
  @override
  void netAssetUpdate(MSXEtfNetAsset netAsset) {}

  // k线更新
  @override
  void klineDataUpdate(List<KLineEntity>? klineData) {
    _isLoadKlineDataFailure = false;
    _isLoading = false;
    if (mounted) {
      setState(() {
        _klineDatas = klineData;
      });
    }
  }

  // k线数据加载失败
  @override
  void loadKlineDataFailure() {
    _klineDatas = null;
    if (mounted) {
      setState(() {
        _isLoadKlineDataFailure = true;
      });
    }
  }

  // 深度更新
  @override
  void depthDataUpdate(List<DepthEntity>? bidEntity, List<DepthEntity>? askEntity) {
    if (mounted) {
      setState(() {
        _bidEntitys = bidEntity;
        _askEntitys = askEntity;
      });
    }
  }

  // 格式化深度数据更新
  @override
  void formattedDepthDataUpdate(List<MSXDepthItemWidgetModel>? depthData) {
    if (mounted) {
      setState(() {
        _depthDatas = depthData;
      });
    }
  }

  // 最新成交更新
  @override
  void tradeRecordsUpdate(List<MSXTradeRecordWidgetModel>? tradeRecords) {
    if (mounted) {
      setState(() {
        _tradeRecords = tradeRecords;
      });
    }
  }

  // 当前委托订单更新
  @override
  void currentOrderUpdate(List<CurrentOrderEntity>? currentOrders) {
    if (mounted) {
      setState(() {
        _currentOrders = currentOrders;
      });
    }
  }

  // 历史买卖订单
  @override
  void historyOrderUpdate(List<HistoryOrderEntity>? historyOrders) {
    if (mounted) {
      setState(() {
        _historyOrders = historyOrders;
      });
    }
  }

  // 当前持仓更新
  @override
  void currentPositionsUpdate(List<PositionEntity>? currentPositions) {
    if (mounted) {
      setState(() {
        _currentPositions = currentPositions;
      });
    }
  }

  //K线处理
  void getSymbolTicker() {
    if (_marketType != MSXKlineMarketType.spot) {
      return;
    }
    MSXSpotRepository().symbolTicker(symbol: _symbol).then((value) {
      String? base;
      String? quote;
      int? quantityPrecision;
      int? pricePrecision;
      int? quotePrecision;
      bool isEnableMarkPrice = false;
      String? quantity;
      String? volume;

      base = _spotMarketConfig?.baseCurrency;
      quote = _spotMarketConfig?.quoteCurrency;
      quantityPrecision = _spotMarketConfig?.quantityPrecision;
      pricePrecision = _spotMarketConfig?.pricePrecision;
      quotePrecision = pricePrecision;
      isEnableMarkPrice = false;
      quantity = value?.quantity;
      volume = value?.volume;

      var unit = MSXConvertRepository().getLegalTenderUnit();
      String? eqPrice;
      if (quote != null && value?.close != null) {
        eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: quote, amount: value!.close ?? '', fiat: MSXConvertRepository().currency);
      }

      int? compare;
      if (_ticker != null) {
        compare = (value?.close?.toDouble() ?? 0).compareTo(_ticker!.price?.toDouble() ?? 0);
      }
      final model = (_ticker ?? MSXMarketCurrentHeaderWidgetModel()).copyWith(
        symbol: value?.symbol,
        base: base,
        quote: quote,
        price: value?.close,
        eqPrice: eqPrice,
        eqUnit: unit,
        priceCompare: compare == 0 ? null : compare,
        changeRate: value?.changeRate,
        isEnableMarkPrice: isEnableMarkPrice,
        low: value?.low,
        high: value?.high,
        quantity: quantity,
        volume: volume,
        pricePrecision: pricePrecision,
        quantityPrecision: quantityPrecision,
        quotePrecision: quotePrecision,
      );
      setState(() {
        _ticker = model;
      });
    });
  }
}
