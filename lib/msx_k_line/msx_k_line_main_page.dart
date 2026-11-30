import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:msx/msx_k_line/msx_widget/msx_kline_page_layout.dart';
import 'package:dartx/dartx.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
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
import 'package:msx/msx_k_line/msx_kline_perpetual_badge.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_track/msx_kline_events_tracker.dart';
import 'package:msx/msx_k_line/msx_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_chart_slot.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_price_basis_selector.dart';
import 'package:msx/msx_k_line/msx_widget/msx_depth_precision_button.dart';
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
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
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
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_corporate_action_banner.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_page.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_financial_page.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_mock.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_symbol_sheet.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_tabs.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_subtitle.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_title.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';

class MSXKLineMainPage extends ConsumerStatefulWidget {
  const MSXKLineMainPage({
    super.key,
    required this.marketType,
    required this.symbol,
    this.klineSymbolController,
    this.initPrice,
    this.enterFrom,
    this.onEnterFullscreen,
  });

  /// 同一路由内进入全屏，避免以窗口宽高代替用户的显示模式选择。
  final VoidCallback? onEnterFullscreen;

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

  /// 已加载收藏市场
  bool _isLoadedFavorite = false;

  /// 是否收藏市场
  bool _isFavorite = false;

  /// 现货收藏
  List<MSXSpotSymbolStar> _spotFavorites = [];

  /// 合约收藏
  List<String> _futuresFavorites = [];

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

  /// 竖屏价格基准。默认最新价，币币合约和 RWA 合约共用本地记录。全屏不使用。
  MSXKlinePriceBasis _priceBasis = MSXKlinePriceBasis.latest;

  /// RWA 现货交易对配置和 ext_info。
  MSXRwaSpotSymbolSnapshot? _rwaSymbol;

  /// RWA 合约详情的扩展快照。来自 `/public/symbol/detail` 的 ext_info。
  MSXRwaSpotExtInfo? _rwaFuturesExt;

  /// RWA 现货交易时段。标签和弹窗只读 session 接口。
  MSXRwaSpotSession? _rwaSpotSession;

  /// 公司行动停牌提醒（C-4）：只用于 RWA 现货的顶部横幅文案，
  /// 底部交易按钮是否置灰以行情 `ss` 为准，不依赖这个接口。
  final MSXCorporateActionHaltController _haltController =
      MSXCorporateActionHaltController();
  MSXMarketSession? _rwaDisplayedSession;

  /// 打开页面或切换标的后，时段和公司名各自还没回来时显示骨架。
  bool _rwaSessionLoading = false;
  bool _rwaCompanyLoading = false;
  Timer? _rwaSessionTicker;
  int _rwaSessionRequest = 0;
  int? _rwaSessionFlightId;
  int? _rwaSessionSymbolId;
  String? _rwaSessionSymbol;
  DateTime? _rwaSessionNextFetchAt;

  /// K 线顶部休市提醒数据（仅当接口返回有效在线配置时展示标题，点击弹出详情弹窗）。
  MSXKlineStockNoticeItem? _stockNotice;

  /// 用户是否在当前页面手动关闭了休市提醒横幅。
  bool _isStockNoticeDismissed = false;

  /// 是否显示K线图，否为深度图
  bool _isShowKChart = true;

  /// K线数据
  List<KLineEntity>? _klineDatas;

  /// 是否加载失败
  bool _isLoadKlineDataFailure = false;

  /// 是否正在加载数据
  bool _isLoading = true;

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

  /// RWA 现货（stock）和 RWA 合约共用这页的新 Tab，只区分标题写法。
  bool get _isRwaKline =>
      _marketType == MSXKlineMarketType.stock ||
      _marketType == MSXKlineMarketType.rwaFutures;

  /// 市场名
  String get _marketName {
    if (_isRwaKline) {
      // 现货标题用交易对 displayName；合约仍按 symbol 去掉斜杠。
      return msxRwaKlineTitle(
        _symbol,
        showSlash: _marketType == MSXKlineMarketType.stock,
        displayName: _spotMarketConfig?.displayName,
      );
    }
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
    // U 本位用合约类型文案；RWA 合约固定用行情列表的永续文案。
    final title = msxKlinePerpetualBadgeTitle(
      marketType: _marketType,
      contractTypeName: _marketType.getPerpetualName(
        context,
        _symbol,
        _futuresMarketConfig,
      ),
      rwaPerpetualName: context.l10n().market_future_swap_short,
    );
    if (title == null) {
      return [];
    }
    return [
      const SizedBox(width: 4),
      MSXPerpetualBadge(title: title),
    ];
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
    _priceBasis = MSXKlinePriceBasisPrefs.read();
    // 第一帧就要占住第二行，避免时段和公司名接口返回后才把标题撑开。
    _rwaSessionLoading = _isRwaKline;
    _rwaCompanyLoading = _isRwaKline;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      MSXKLineEventsTracker.trackKLineMainPageEnter(
          klineMarketType: _marketType, symbol: _symbol, enterFrom: widget.enterFrom);
    });

    _loadCorporateActionHalt();
    _getFavorites();
    eventBus.on<MSXCollectEvent>().listen((event) {
      if (!mounted) {
        return;
      }
      bool spot = _marketType == MSXKlineMarketType.spot && event.page == "spotList";
      bool future = _marketType == MSXKlineMarketType.uType && event.page == "futureList";
      final bool rwa = (_marketType == MSXKlineMarketType.stock &&
              event.page == MSXRwaSpotStarRepository.eventPage) ||
          (_marketType == MSXKlineMarketType.rwaFutures &&
              event.page == MSXRwaFuturesStarRepository.eventPage);
      if (spot || future || rwa) {
        _getFavorites();
      }
    });

    getSymbolTicker();

    _tabController = TabController(length: 2, vsync: this);
    _topTabController = TabController(length: _isRwaKline ? 5 : 2, vsync: this);

    _klineDataRepository =
        MSXKlineDataRepository(delegate: this, marketType: _marketType, symbol: _symbol);
    // 本地若已选标记价，首屏订阅就要用标记价 K 线，不能等用户再切一次。
    _klineDataRepository.updatePriceBasis(_priceBasis);
    _startRwaSessionTicker();
    _loadStockNotice();
  }

  // 异步请求新平台休市提醒公开列表接口；不区分 RWA 与加密货币市场，统一拉取并在顶部横幅展示标题。
  Future<void> _loadStockNotice() async {
    final notice =
        await MSXKlineStockNoticeRepository.instance.fetchActiveNotice(
      marketType: _marketType,
    );
    if (!mounted ||
        (notice?.displayTitle == _stockNotice?.displayTitle &&
            notice?.displayContent == _stockNotice?.displayContent)) {
      return;
    }
    setState(() {
      _stockNotice = notice;
    });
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
        _startRwaSessionTicker();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        _stopWsFollow();
        _stopRwaSessionTicker();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void dispose() {
    _stopRwaSessionTicker();
    _haltController.dispose();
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
      case MSXKlineMarketType.stock:
        if (_spotMarketConfig != null) {
          base = _spotMarketConfig?.baseCurrency ?? '-';
          quote = _spotMarketConfig?.quoteCurrency ?? '-';
        } else {
          base = _symbol.split('_').first;
          quote = _symbol.split('_').last;
        }
        pricePrecision = _spotMarketConfig?.pricePrecision ??
            (_marketType == MSXKlineMarketType.stock ? 2 : null);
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

    if (_isRwaKline) {
      contentList.add(MSXRwaKlineOverviewPage(
        symbol: _symbol,
        ext: _marketType == MSXKlineMarketType.stock
            ? _rwaSymbol?.ext
            : _rwaFuturesExt,
        live: true,
      ));
      // 现货详情走现货内容接口，合约详情走 future-u 内容接口。
      final rwaFutures = _marketType == MSXKlineMarketType.rwaFutures;
      contentList.add(MSXRwaKlineNewsPage(
        key: ValueKey('rwa-news-${_marketType.value}-$_symbol'),
        symbol: _symbol,
        isFutures: rwaFutures,
      ));
      contentList.add(MSXRwaKlineFinancialPage(
        key: ValueKey('rwa-financial-${_marketType.value}-$_symbol'),
        symbol: _symbol,
        isFutures: rwaFutures,
      ));
      contentList.add(MSXRwaKlineResearchPage(
        key: ValueKey('rwa-research-${_marketType.value}-$_symbol'),
        symbol: _symbol,
        isFutures: rwaFutures,
      ));
    } else if (_marketType == MSXKlineMarketType.spot || _marketType == MSXKlineMarketType.margin) {
      contentList.add(MSXCoinIntroductionPage(
        coin: base,
        controller: _coinIntroductionController,
      ));
    } else {
      contentList.add(MSXFuturesKLineInformationPage(
        symbol: _symbol,
        futuresTypeApi: _marketType.futuresMarketKey(),
        controller: _futuresInformationController,
      ));
    }
    return Screenshot(
      controller: _kLineScreenshotController,
      child: Scaffold(
        key: _scaffoldKey,
        drawerEnableOpenDragGesture: false,
        drawer: _isRwaKline
            ? null
            : _marketType.isSpot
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
        // K 线详情页主干区域：状态栏安全区下方依次放置可关闭的休市提醒横幅、顶部交易对导航栏、Tab 栏与 K 线内容区
        body: MSXKlinePageLayout(child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            if (!_isStockNoticeDismissed &&
                (_stockNotice?.displayTitle.isNotEmpty ?? false))
              MSXKlineStockNoticeBanner(
                message: _stockNotice!.displayTitle,
                notice: _stockNotice,
                onClose: () {
                  setState(() {
                    _isStockNoticeDismissed = true;
                  });
                },
              ),
            MSXJCAppBar(
              spaceBar: false,
              titleLeft: true,
              titleWidth: msxKlineTitleWidth(context),
              titleWidget: _buildTitleWidget(),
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
            _buildTopTab(),
            Expanded(
              child: TabBarView(
                controller: _topTabController,
                children: contentList,
              ),
            ),
            _bottomWidget(),
          ],
        )),
      ),
    );
  }

  /// RWA 标题下展示交易时段和公司名；现货、合约保持原来的单行标题。
  Widget _buildTitleWidget() {
    final title = Row(
      children: [
        Flexible(
          child:         Text(
            _marketName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.h10().copyWith(
              color: context.cvColors().textFirst,
              height: _isRwaKline ? 1.05 : null,
            ),
          ),
        ),
        ..._getTag(),
        const SizedBox(width: 4),
        SvgPicture.asset(
          MsximageAsset.assetSvgMsxKLineDownArrow,
          colorFilter: ColorFilter.mode(
            context.cvColors().textFirst,
            BlendMode.srcATop,
          ),
        ),
      ],
    );
    final titleButton = InkWell(onTap: _onOpenSymbolDrawer, child: title);
    if (!_isRwaKline) {
      return titleButton;
    }
    return _buildRwaSpotTitle(titleButton);
  }

  Widget _buildTopTab() {
    final List<Tab> tabs = _isRwaKline
        ? [
            Tab(text: context.l10n().rwa_kline_tab_quote, height: 40),
            Tab(text: context.l10n().rwa_kline_tab_overview, height: 40),
            Tab(text: context.l10n().rwa_kline_tab_news, height: 40),
            Tab(text: context.l10n().rwa_kline_tab_financial, height: 40),
            Tab(text: context.l10n().rwa_kline_tab_research, height: 40),
          ]
        : [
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
    if (_isRwaKline) {
      return _buildRwaQuoteTab(base, quote, pricePrecision);
    }
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount = mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;

    final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
    const marketCurrentHeight = 102.0;
    // 槽高跟实际图表一致。数据为空时如果仍按 400 占位，图表更高会在底部溢出。
    final chartSlotHeight = msxKlineHeaderChartSlotHeight(
      isOpen: _isOpen,
      loadFailed: _isLoadKlineDataFailure,
      showKChart: _isShowKChart,
      chartHeight: charHeight,
      secondaryCount: secondaryCount,
    );
    final headerHeight = marketCurrentHeight + chartSlotHeight;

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
                        // 币本位等 K 线不跟随的市场不展示选择器，头部继续用最新价。
                        enablePriceBasis:
                            msxKlineHeaderEnablesPriceBasis(_marketType),
                        priceBasis: _priceBasis,
                        onPriceBasisChanged: _onPriceBasisChanged,
                      ),
                    ),
                    _isOpen
                        ? _isLoadKlineDataFailure
                            ? SizedBox(
                                height: msxKlineClosedChartSlotHeight,
                                width: double.infinity,
                                child: InkWell(
                                  onTap: _refresh,
                                  child: const MSXKLineLoadingWidget(),
                                ),
                              )
                            : _klineChartWidget()
                        : SizedBox(
                            height: msxKlineClosedChartSlotHeight,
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
              onChanged: (index) {},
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

  /// RWA 行情 Tab：可展开指标、K 线，以及委托订单和最新成交。
  Widget _buildRwaQuoteTab(String base, String quote, int? pricePrecision) {
    final quoteView = _marketType == MSXKlineMarketType.stock
        ? _rwaQuoteView()
        : _marketType == MSXKlineMarketType.rwaFutures
            ? _rwaFuturesQuoteView()
            : null;
    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () => 40,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(
            child: quoteView != null
                ? MSXStockQuoteInfo(
                    data: quoteView.data,
                    extendedQuote: quoteView.extended,
                    priceBasisSelector: _marketType == MSXKlineMarketType.rwaFutures
                        ? _priceBasisSelector()
                        : null,
                  )
                : MSXStockQuoteInfo(
                    data: MSXRwaKlineMock.quote(),
                    extendedQuote: MSXRwaKlineMock.extended,
                  ),
          ),
          // 公司行动提醒横幅（设计稿位置：行情摘要下方、K 线上方）：
          // 仅 RWA 现货和 RWA 合约：C-4 停牌展示「公司行动停牌中」，未停牌但有拆合股预告时，
          // 用 next 的类型、比例、日期加上本页的公司名和 RWA 代码生成本地化文案。
          // RWA 合约不展示现金派息预告（includeDividend: false）。
          if (_showsCorporateActionBanner)
            SliverToBoxAdapter(
              child: MSXKlineCorporateActionBanner(
                controller: _haltController,
                symbol: _symbol,
                companyName: _rwaCompanyLoading ? '' : _rwaCompanyName(),
                symbolCode: (_marketType == MSXKlineMarketType.rwaFutures
                        ? (_futuresMarketConfig?.baseCoin ??
                            _symbol.split('_').first)
                        : (_rwaSymbol?.config.baseCurrency ??
                            _spotMarketConfig?.baseCurrency ??
                            _symbol.split('_').first))
                    .toUpperCase(),
                includeDividend: _marketType != MSXKlineMarketType.rwaFutures,
              ),
            ),
          // K 线仍走现有仓库；失败时点按重试，不挡住上方行情摘要。
          SliverToBoxAdapter(
            child: _isLoadKlineDataFailure
                ? SizedBox(
                    height: 332,
                    width: double.infinity,
                    child: InkWell(
                      onTap: _refresh,
                      child: const MSXKLineLoadingWidget(),
                    ),
                  )
                : _klineChartWidget(),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXKLineTabBarDelegate(
              controller: _tabController,
              tabs: [
                context.l10n().k_line_entrust_order,
                context.l10n().k_line_latest_transaction,
              ],
              onChanged: (index) {},
            ),
          ),
        ];
      },
      body: Container(
        color: context.cvColors().bgFirst,
        child: TabBarView(
          controller: _tabController,
          children: [
            MSXDepthPage(
              marketType: _marketType,
              quote: quote.toUpperCase(),
              base: base.toUpperCase(),
              amountUnit: _marketType == MSXKlineMarketType.stock
                  ? msxRwaSpotDepthUnitName(_spotMarketConfig?.displayName)
                  : null,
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
          ],
        ),
      ),
    );
  }

  Widget _klineChartWidget() {
    final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount = mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;
    MSXKlineInterval interval;
    int? pricePrecision;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        interval = mKlineDataParamsWatcher?.spotSelectedInterval ?? MSXKlineInterval.minute15;
        pricePrecision = _spotMarketConfig?.pricePrecision;

        break;
      case MSXKlineMarketType.stock:
        interval = mKlineDataParamsWatcher?.spotSelectedInterval ?? MSXKlineInterval.minute15;
        pricePrecision = _spotMarketConfig?.pricePrecision ?? 2;
        break;
      default:
        interval = mKlineDataParamsWatcher?.futuresSelectedInterval ?? MSXKlineInterval.minute15;
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        break;
    }

    return SizedBox(
      height: msxKlineChartBlockHeight(
        showKChart: _isShowKChart,
        chartHeight: charHeight,
        secondaryCount: secondaryCount,
      ),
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
            case MSXKlineMarketType.stock:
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
              _enterFullscreen();
            },
          );
        },
        onFullScreen: () {
          _enterFullscreen();
        },
        onSortIntervals: () {
          context.push(MSXRouterManifest.kLineIntervalSortPage(marketType: _marketType));
        },
      ),
    );
  }

  void _enterFullscreen() {
    widget.onEnterFullscreen?.call();
    // 普通手机仍请求横屏；Duo 即使忽略方向请求，也已通过父页面进入全屏。
    _hostAppInfoApi
        .setApplicationRotation(true)
        .then((_) => SystemChrome.setPreferredOrientations([
              Platform.isAndroid
                  ? DeviceOrientation.landscapeLeft
                  : DeviceOrientation.landscapeRight,
            ]))
        .onError((error, stackTrace) {
      logger.w('Kline rotation request failed: ${error.runtimeType}');
    });
  }

  /// 精度设置
  Widget _precisionWidget() {
    return MSXDepthPrecisionButton(
      value: pow(10, -_selectedPricePrecision)
              .toDecimalString()
              ?.toIndentString() ??
          '-',
      onTap: _onDepthMarge,
    );
  }

  /// 底部控件
  Widget _bottomWidget() {
    return SizedBox(
      height: 64 + 8 + MediaQuery.of(context).padding.bottom,
      child: MSXKLineBottomActionWidget(
        marketType: _marketType,
        symbol: _symbol,
        ///杠杆本期暂不支持
        isLever: false,
        isSpot: _isSpot,
        // RWA 现货和 RWA 合约停牌以各自 session 接口的 state=HALTED 为准：按钮置灰为「暂停交易」且禁用点击
        tradeHalted: msxKlineTradeHalted(
          marketType: _marketType,
          session: _rwaDisplayedSession,
        ),
        onBuy: () {
          _trade(side: 'BUY');
        },
        onSell: () {
          _trade(side: 'SELL');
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
    if (_isRwaKline) {
      final symbol = await showMSXRwaKlineSymbolSheet(
        context: context,
        marketType: _marketType,
      );
      if (!mounted || symbol == null || symbol.isEmpty) {
        return;
      }
      _changeSymbol(symbol: symbol);
      return;
    }
    if (_marketType == MSXKlineMarketType.spot) {
      _openSymbolDrawer();
    } else {
      final result = await MSXMarketFuture.openSpotDrawer(
        context: context,
        initialMarketType: _marketType,
      );
      if (result != null) {
        _changeSymbol(symbol: result.symbolModel.symbol);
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
            // 顶部左右圆角 12。默认不裁切时，列表底色会把圆角盖成直角。
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            clipBehavior: Clip.antiAlias,
            color: context.cvColors().layerModel,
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
      _loadCorporateActionHalt();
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
              data: _symbol, api: _marketType.futuresMarketKey());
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

  /// RWA 现货和 RWA 合约详情需要公司行动提醒横幅
  bool get _showsCorporateActionBanner =>
      _marketType == MSXKlineMarketType.stock ||
      _marketType == MSXKlineMarketType.rwaFutures;

  /// RWA 现货和 RWA 合约详情需要公司行动提醒。请求不在 build 中发起；
  /// 切换交易对后重新请求，旧请求晚到会被控制器丢弃。
  void _loadCorporateActionHalt() {
    if (!_showsCorporateActionBanner) return;
    _haltController.load(_symbol);
  }

  /// 清理数据
  void _clearData() {
    _rwaSessionRequest++;
    _rwaSessionFlightId = null;
    _rwaSessionNextFetchAt = null;
    setState(() {
      _ticker = null;
      _rwaSymbol = null;
      _rwaFuturesExt = null;
      if (_marketType == MSXKlineMarketType.rwaFutures) {
        _futuresMarketConfig = null;
      }
      _rwaSpotSession = null;
      _rwaDisplayedSession = null;
      if (_usesRwaSession) {
        _rwaSessionLoading = true;
        _rwaCompanyLoading = true;
      }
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
    _loadRwaSpotSymbol();
    _loadRwaFuturesSymbol();
  }

  /// 开始订阅
  void _startWsFollow() {
    _klineDataRepository.startWsFollow();
    _loadRwaSpotSymbol();
    _loadRwaFuturesSymbol();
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
      case MSXKlineMarketType.stock:
        _spotMarketConfig = _rwaSymbol?.config ??
            MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
        pricePrecision = _spotMarketConfig?.pricePrecision ?? 2;
        depthPrecisionMerge = _spotMarketConfig?.depthMergePrecision ?? 5;
        plates = [];
        _loadRwaSpotSession();
        break;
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
      case MSXKlineMarketType.rwaFutures:
        pricePrecision = _futuresMarketConfig?.pricePrecision ?? 2;
        depthPrecisionMerge = _futuresMarketConfig?.depthPrecisionMerge ?? 5;
        plates = [];
        _loadRwaSpotSession();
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

    // 底部市场入口开关：结果参与 build，统一放进 setState 触发刷新
    switch (_marketType) {
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        setState(() {
          _isSpot = true;
        });
        break;
      default:
        final spotConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
        setState(() {
          _isSpot = spotConfig != null;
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
      case MSXKlineMarketType.stock:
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
      case MSXKlineMarketType.stock:
        MSXRwaSpotStarRepository().symbols().then((symbols) {
          _isLoadedFavorite = true;
          if (!mounted) {
            return;
          }
          setState(() {
            _isFavorite = symbols.contains(msxRwaSpotSymbolKey(_symbol));
          });
        }).catchError((Object error, StackTrace stackTrace) {
          _isLoadedFavorite = true;
          logger.e('RWA现货收藏状态读取失败', error: error, stackTrace: stackTrace);
        });
        break;
      case MSXKlineMarketType.rwaFutures:
        MSXRwaFuturesStarRepository().symbols().then((symbols) {
          _isLoadedFavorite = true;
          if (!mounted) {
            return;
          }
          setState(() {
            _isFavorite = symbols.contains(msxRwaFuturesSymbolKey(_symbol));
          });
        }).catchError((Object error, StackTrace stackTrace) {
          _isLoadedFavorite = true;
          logger.e('RWA合约收藏状态读取失败', error: error, stackTrace: stackTrace);
        });
        break;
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
        case MSXKlineMarketType.stock:
          final addedText = context.l10n().collect_success;
          MSXRwaSpotStarRepository().add(_symbol).then((_) {
            _getFavorites();
            eventBus.fire(
              MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage),
            );
            if (!mounted) {
              return;
            }
            XCMToast.success(addedText);
          }).catchError((Object error, StackTrace stackTrace) {
            _isLoadedFavorite = true;
            logger.e('RWA现货添加收藏失败', error: error, stackTrace: stackTrace);
          });
          break;
        case MSXKlineMarketType.rwaFutures:
          final addedText = context.l10n().collect_success;
          MSXRwaFuturesStarRepository().add(_symbol).then((_) {
            _getFavorites();
            eventBus.fire(
              MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage),
            );
            if (!mounted) {
              return;
            }
            XCMToast.success(addedText);
          }).catchError((Object error, StackTrace stackTrace) {
            _isLoadedFavorite = true;
            logger.e('RWA合约添加收藏失败', error: error, stackTrace: stackTrace);
          });
          break;
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          final addedText = context.l10n().collect_success;
          MSXQuotaRepo().changeOptional(_symbol, type: 0).then((value) {
            _getFavorites();
            eventBus.fire(MSXCollectEvent(page: 'spotList'));
            XCMToast.success(addedText);
          }).onError((error, stackTrace) {
            _isLoadedFavorite = true;
          });
          break;
        default:
          final addedText = context.l10n().collect_success;
          MSXFuturesQuotaRepo().setOptional(_symbol, type: 0, marketType: _marketType).then((value) {
            _getFavorites();
            eventBus.fire(MSXCollectEvent(page: 'futureList'));
            XCMToast.success(addedText);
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
        case MSXKlineMarketType.stock:
          final removedText = context.l10n().cancel_collect_success;
          MSXRwaSpotStarRepository().remove(_symbol).then((_) {
            _getFavorites();
            eventBus.fire(
              MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage),
            );
            if (!mounted) {
              return;
            }
            XCMToast.success(removedText);
          }).catchError((Object error, StackTrace stackTrace) {
            _isLoadedFavorite = true;
            logger.e('RWA现货取消收藏失败', error: error, stackTrace: stackTrace);
          });
          break;
        case MSXKlineMarketType.rwaFutures:
          final removedText = context.l10n().cancel_collect_success;
          MSXRwaFuturesStarRepository().remove(_symbol).then((_) {
            _getFavorites();
            eventBus.fire(
              MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage),
            );
            if (!mounted) {
              return;
            }
            XCMToast.success(removedText);
          }).catchError((Object error, StackTrace stackTrace) {
            _isLoadedFavorite = true;
            logger.e('RWA合约取消收藏失败', error: error, stackTrace: stackTrace);
          });
          break;
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          var filterResult = _spotFavorites.where((element) => element.symbol == _symbol).toList();
          if (filterResult.isNotEmpty) {
            var favo = filterResult.first;
            final removedText = context.l10n().cancel_collect_success;
            MSXQuotaRepo().changeOptional(favo.symbol ?? '', type: 1).then((value) {
              _getFavorites();
              eventBus.fire(MSXCollectEvent(page: 'spotList'));
              XCMToast.success(removedText);
            }).onError((error, stackTrace) {});
          }
          break;
        default:
          if (_futuresFavorites.contains(_symbol)) {
            final removedText = context.l10n().cancel_collect_success;
            MSXFuturesQuotaRepo().setOptional(_symbol, type: 1, marketType: _marketType).then((value) {
              _getFavorites();
              eventBus.fire(MSXCollectEvent(page: 'futureList'));
              XCMToast.success(removedText);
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
    if (_marketType == MSXKlineMarketType.spot || _marketType == MSXKlineMarketType.margin) {
      //todo 暂时去掉部分埋点
      // FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Trade_Kline_Share_click);
    } else {
      //todo 暂时去掉部分埋点
      // FirebaseAnalyticsUtil.logEvent(
      //     FireBaseEnum.APP_Futures_Kline_Share_click);
    }
    startKlineShare(
      context,
      chartController: _kLineScreenshotController,
    );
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
      case MSXKlineMarketType.stock:
        // RWA 现货详情的交易按钮进入 RWA 现货 Tab，并带上当前交易对。
        pushToSpotTrade(symbol: _symbol, side: side, rwa: true);
        break;
      case MSXKlineMarketType.rwaFutures:
        // RWA 合约详情的交易按钮进入 RWA 合约 Tab，并带上当前交易对。
        pushToRwaFuturesTrade(symbol: _symbol, side: side);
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
      default:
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

  /// 股票详情标题下的时段标签来自 session 接口，公司名只读交易对配置。
  Widget _buildRwaSpotTitle(Widget titleButton) {
    final session = _rwaDisplayedSession;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titleButton,
        // 时段和公司名分开占位。某一项先回来就先显示，另一项继续骨架。
        MSXRwaKlineSubtitleRow(
          sessionLoading: _rwaSessionLoading && session == null,
          session: session == null ? null : _buildRwaSpotSessionTag(session),
          nameLoading: _rwaCompanyLoading,
          name: _rwaCompanyLoading ? '' : _rwaCompanyName(),
        ),
      ],
    );
  }

  Widget _buildRwaSpotSessionTag(MSXMarketSession session) {
    final data = _rwaSpotSession;
    if (data == null) {
      return const SizedBox.shrink();
    }
    return MSXMarketSessionTag(
      session: session,
      schedule: data.toSchedule(),
      clock: _rwaSessionClock,
      scheduleOf: _rwaSessionSchedule,
      currentIndexOf: _rwaSessionCurrentIndex,
      statusOverrideOf: _rwaSessionStatusOverride,
    );
  }

  void _startRwaSessionTicker() {
    if (!_usesRwaSession || _rwaSessionTicker != null) {
      return;
    }
    // 只在时段变化时刷新页面；弹窗自己每秒走回调，不跟着整页重建。
    _rwaSessionTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      _onRwaSessionTick();
    });
  }

  void _stopRwaSessionTicker() {
    _rwaSessionTicker?.cancel();
    _rwaSessionTicker = null;
  }

  void _onRwaSessionTick() {
    if (!mounted || !_usesRwaSession) {
      return;
    }
    final data = _rwaSpotSession;
    final now = data?.now() ?? DateTime.now().toUtc();
    if (data != null) {
      final resolved = resolveRwaSpotSession(data, now);
      if (resolved != _rwaDisplayedSession) {
        setState(() {
          _rwaDisplayedSession = resolved;
        });
      }
    }
    final due = _rwaSessionNextFetchAt;
    if (due != null && !now.isBefore(due)) {
      _loadRwaSpotSession();
    }
  }

  DateTime _rwaSessionClock() {
    return _rwaSpotSession?.now() ?? DateTime.now().toUtc();
  }

  MSXMarketSessionSchedule? _rwaSessionSchedule() {
    return _rwaSpotSession?.toSchedule();
  }

  /// 停牌时返回 null，弹窗时间轴仍按时钟定位，状态文案另走停牌覆盖。
  int? _rwaSessionCurrentIndex() {
    final data = _rwaSpotSession;
    if (data == null || data.isHalted) {
      return null;
    }
    final window = currentRwaSpotSessionWindow(data, data.now());
    if (window == null) {
      return -1;
    }
    final index = data.sessions.indexOf(window);
    return index < 0 ? -1 : index;
  }

  /// 停牌弹窗显示「停牌中」。非交易时段显示「非交易时段」。两者都隐藏倒计时。
  MSXMarketSession? _rwaSessionStatusOverride() {
    final data = _rwaSpotSession;
    if (data == null) {
      return null;
    }
    if (data.isHalted) {
      return MSXMarketSession.halted;
    }
    if (_rwaDisplayedSession == MSXMarketSession.nonTrading) {
      return MSXMarketSession.nonTrading;
    }
    return null;
  }

  bool get _usesRwaSession =>
      _marketType == MSXKlineMarketType.stock ||
      _marketType == MSXKlineMarketType.rwaFutures;

  /// 按交易对 id 拉交易时段。现货和合约共用解析，只是接口路径不同。
  void _loadRwaSpotSession() {
    if (!mounted || !_usesRwaSession) {
      return;
    }
    final symbolId = _marketType == MSXKlineMarketType.rwaFutures
        ? _futuresMarketConfig?.id
        : _rwaSymbol?.config.id ?? _spotMarketConfig?.id;
    // 交易对 id 还没到时继续等详情；详情已经结束却没有 id，就收起时段骨架。
    if (symbolId == null || symbolId <= 0) {
      if (!_rwaCompanyLoading) {
        _setRwaSessionLoading(false);
      }
      return;
    }
    if (_rwaSessionFlightId != null &&
        _rwaSessionSymbolId == symbolId &&
        _rwaSessionSymbol == _symbol) {
      return;
    }
    final requestId = ++_rwaSessionRequest;
    final requestSymbol = _symbol;
    _rwaSessionFlightId = requestId;
    _rwaSessionSymbolId = symbolId;
    _rwaSessionSymbol = requestSymbol;
    _rwaSessionNextFetchAt = _rwaSessionClock().add(rwaSpotSessionRetryDelay);
    // 已经有时段时后台刷新不再盖回骨架，只在这一行还是空的时候占位。
    if (_rwaDisplayedSession == null) {
      _setRwaSessionLoading(true);
    }
    final loading = _marketType == MSXKlineMarketType.rwaFutures
        ? MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures)
            .rwaContractSession(symbolId: symbolId)
        : MSXSpotRepository().rwaSpotSession(symbolId: symbolId);
    loading.then((session) {
      if (!mounted ||
          requestId != _rwaSessionRequest ||
          requestSymbol.toLowerCase() != _symbol.toLowerCase()) {
        return;
      }
      if (session == null) {
        _rwaSessionNextFetchAt = _rwaSessionClock().add(rwaSpotSessionRetryDelay);
        _setRwaSessionLoading(false);
        return;
      }
      final now = session.now();
      setState(() {
        _rwaSpotSession = session;
        _rwaDisplayedSession = resolveRwaSpotSession(session, now);
        _rwaSessionNextFetchAt = nextRwaSpotSessionFetchAt(session, now);
        _rwaSessionLoading = false;
      });
    }).onError((error, stackTrace) {
      logger.e(
        'rwa session failed: market=$_marketType symbolId=$symbolId ${error.runtimeType}',
      );
      if (!mounted || requestId != _rwaSessionRequest) {
        return;
      }
      _rwaSessionNextFetchAt = _rwaSessionClock().add(rwaSpotSessionRetryDelay);
      _setRwaSessionLoading(false);
    }).whenComplete(() {
      if (_rwaSessionFlightId == requestId) {
        _rwaSessionFlightId = null;
      }
    });
  }

  /// 拉取 RWA 合约交易对配置和 ext_info。换交易对后旧响应直接丢掉。
  void _loadRwaFuturesSymbol() {
    if (_marketType != MSXKlineMarketType.rwaFutures) {
      return;
    }
    final requestSymbol = _symbol;
    MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures)
        .symbolDetail(symbol: requestSymbol)
        .then((snapshot) {
      if (!mounted ||
          msxRwaFuturesSymbolKey(requestSymbol) !=
              msxRwaFuturesSymbolKey(_symbol)) {
        return;
      }
      if (snapshot == null ||
          msxRwaFuturesSymbolKey(snapshot.symbol.symbol) !=
              msxRwaFuturesSymbolKey(_symbol)) {
        _finishRwaCompanyLoad(sessionIdle: _rwaDisplayedSession == null);
        return;
      }
      setState(() {
        _futuresMarketConfig = snapshot.symbol;
        _rwaFuturesExt = snapshot.ext;
        _rwaCompanyLoading = false;
      });
      _klineDataRepository.updateFuturesMarketConfig(snapshot.symbol);
      _loadRwaSpotSession();
    }).onError((error, stackTrace) {
      logger.e('rwa futures symbol detail failed: ${error.runtimeType}');
      if (!mounted ||
          msxRwaFuturesSymbolKey(requestSymbol) !=
              msxRwaFuturesSymbolKey(_symbol)) {
        return;
      }
      _finishRwaCompanyLoad(sessionIdle: _rwaDisplayedSession == null);
    });
  }

  /// 公司名请求结束。详情失败且时段也没在飞时，把两段骨架一起收掉。
  void _finishRwaCompanyLoad({required bool sessionIdle}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _rwaCompanyLoading = false;
      if (sessionIdle && _rwaSessionFlightId == null) {
        _rwaSessionLoading = false;
      }
    });
  }

  void _setRwaSessionLoading(bool loading) {
    if (!mounted || _rwaSessionLoading == loading) {
      return;
    }
    setState(() {
      _rwaSessionLoading = loading;
    });
  }

  /// 最新价和涨跌用 ticker，交易时段用合约 session 接口，扩展指标用 ext_info。
  /// 切到标记价时，只替换左上角价格、涨跌幅和约等于，盘前摘要仍用最新价。
  MSXRwaSpotQuoteView _rwaFuturesQuoteView() {
    final ticker = _ticker;
    final fiat = ticker?.eqPrice;
    final unit = ticker?.eqUnit;
    final quote = ticker?.quote ?? _futuresMarketConfig?.quoteCoin;
    final displayed = msxKlineDisplayedPrice(
      basis: _priceBasis,
      latestPrice: ticker?.price,
      markPrice: ticker?.markPrice,
      latestChangeRate: ticker?.changeRate,
      openPrice: ticker?.open,
      rawOpen: ticker?.rawOpen,
      latestPriceCompare: ticker?.priceCompare,
      markPriceCompare: ticker?.markPriceCompare,
      markEqPrice: ticker?.markEqPrice,
    );
    final useMark = _priceBasis == MSXKlinePriceBasis.mark;
    return buildRwaSpotQuote(
      live: MSXRwaSpotLiveQuote(
        close: ticker?.price,
        changeRate: ticker?.changeRate,
        changeValue: ticker?.changeValue,
        open: ticker?.rawOpen,
        high: ticker?.high,
        low: ticker?.low,
        quantity: ticker?.quantity,
        turnover: ticker?.volume,
        session: msxRwaSessionCode(_rwaDisplayedSession),
        quote: quote,
        fiatPrice: fiat == null || fiat.isEmpty ? null : '≈${unit ?? ''}$fiat',
        pricePrecision:
            ticker?.pricePrecision ?? _futuresMarketConfig?.pricePrecision ?? 2,
      ),
      ext: _rwaFuturesExt,
      chinese: MSXAppInfoManager().languageIsChinese(),
      mainPrice: useMark
          ? MSXRwaQuoteMainPrice(
              close: displayed.price,
              changeRate: displayed.changeRate,
              fiatPrice: msxKlineFormatEquivalent(
                converted: displayed.equivalentConverted,
                unit: unit,
              ),
            )
          : null,
    );
  }

  Widget _priceBasisSelector() {
    return MSXKlinePriceBasisSelector(
      basis: _priceBasis,
      onChanged: _onPriceBasisChanged,
    );
  }

  void _onPriceBasisChanged(MSXKlinePriceBasis basis) {
    // 不跟随的市场没有选择器。再挡一次，避免把标记价写进 U 本位和 RWA 共用的记录。
    if (_priceBasis == basis ||
        !msxKlineHeaderEnablesPriceBasis(_marketType)) {
      return;
    }
    MSXKlinePriceBasisPrefs.write(basis);
    if (!mounted) {
      return;
    }
    setState(() {
      _priceBasis = basis;
      // 币币 U 本位和 RWA 合约同时换 K 线，先清掉上一套价格的柱。
      if (msxKlineSeriesFollowsPriceBasis(_marketType)) {
        _isLoading = true;
        _klineDatas = null;
      }
    });
    _klineDataRepository.updatePriceBasis(basis);
  }

  /// 拉取 RWA 交易对配置和 ext_info。旧请求返回时如果已经换了交易对，直接丢掉。
  void _loadRwaSpotSymbol() {
    if (_marketType != MSXKlineMarketType.stock) {
      return;
    }
    final requestSymbol = _symbol;
    MSXSpotRepository().rwaSpotSymbol(symbol: requestSymbol).then((snapshot) {
      final symbol = snapshot?.config.symbol;
      if (!mounted || requestSymbol.toLowerCase() != _symbol.toLowerCase()) {
        return;
      }
      if (snapshot == null || symbol?.toLowerCase() != _symbol.toLowerCase()) {
        _finishRwaCompanyLoad(sessionIdle: _rwaDisplayedSession == null);
        return;
      }
      setState(() {
        _rwaSymbol = snapshot;
        _rwaCompanyLoading = false;
      });
      _klineDataRepository.updateSpotMarketConfig(snapshot.config);
      _updateMarketConfig();
    }).onError((error, stackTrace) {
      logger.e('rwa spot symbol failed: ${error.runtimeType}');
      if (!mounted || requestSymbol.toLowerCase() != _symbol.toLowerCase()) {
        return;
      }
      _finishRwaCompanyLoad(sessionIdle: _rwaDisplayedSession == null);
    });
  }

  /// 标题下的公司名和行情列表相同。中文、繁体用 company_name_zh，否则用 company_name_en。
  /// 选中的字段为空时显示大写标的币，标的币也没有时显示 --。
  String _rwaCompanyName() {
    final futures = _marketType == MSXKlineMarketType.rwaFutures;
    final ext = futures ? _rwaFuturesExt : _rwaSymbol?.ext;
    final base = futures
        ? _futuresMarketConfig?.baseCoin
        : (_rwaSymbol?.config.baseCurrency ?? _spotMarketConfig?.baseCurrency);
    return msxRwaCompanyLabel(
      chinese: MSXAppInfoManager().languageIsChinese(),
      companyNameZh: ext?.companyNameZh,
      companyNameEn: ext?.companyNameEn,
      baseCurrency: base,
    );
  }

  /// 最新价和涨跌用 ticker，交易时段用 session 接口，扩展指标用 ext_info。
  MSXRwaSpotQuoteView _rwaQuoteView() {
    final ticker = _ticker;
    final fiat = ticker?.eqPrice;
    final unit = ticker?.eqUnit;
    return buildRwaSpotQuote(
      live: MSXRwaSpotLiveQuote(
        close: ticker?.price,
        changeRate: ticker?.changeRate,
        changeValue: ticker?.changeValue,
        open: ticker?.rawOpen,
        high: ticker?.high,
        low: ticker?.low,
        quantity: ticker?.quantity,
        turnover: ticker?.volume,
        session: msxRwaSessionCode(_rwaDisplayedSession),
        quote: ticker?.quote ?? _spotMarketConfig?.quoteCurrency,
        fiatPrice: fiat == null || fiat.isEmpty ? null : '≈${unit ?? ''}$fiat',
        pricePrecision: ticker?.pricePrecision ?? _spotMarketConfig?.pricePrecision ?? 2,
      ),
      ext: _rwaSymbol?.ext,
      chinese: MSXAppInfoManager().languageIsChinese(),
    );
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
