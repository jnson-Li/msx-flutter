//
//
//
// import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:msx/msx_common/msx_common_export.dart';
// import 'package:msx/msx_extension/msx_color_extensions.dart';
// import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
// import 'package:msx/msx_k_line/msx_widget/msx_k_line_loading_widget.dart';
// import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
// import 'package:msx/msx_k_line/msx_widget/msx_open_quotation_countdown_widget.dart';
//
// import 'package:msx/msx_common/msx_sticky_widget_delegate.dart';
// import 'package:msx/msx_widgets/msx_custom_indicator.dart';
//
// class MSXKlineChartPage extends ConsumerStatefulWidget {
//
//
//   @override
//   ConsumerState<MSXKlineChartPage> createState() => MSX_KlineChartPageState();
// }
//
// class MSX_KlineChartPageState extends ConsumerState<MSXKlineChartPage> with
//     TickerProviderStateMixin,
//     WidgetsBindingObserver,
//     LifecycleAware,
//     LifecycleMixin
//     implements MSXKlineDataListener {
//
//   late TabController _tabController;
//   late TabController _topTabController;
//
//   final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();
//
//   /// 市场类型
//   late MSXKlineMarketType _marketType;
//
//   /// 市场名
//   late String _symbol;
//
//   /// 是否开盘
//   bool _isOpen = true;
//
//   // 开盘时间
//   int? _openTime;
//
//   final ScreenshotController _kLineScreenshotController =
//   ScreenshotController();
//   final ScreenshotController _screenshotController = ScreenshotController();
//
//   /// 已加载收藏市场
//   bool _isLoadedFavorite = false;
//
//   /// 是否收藏市场
//   bool _isFavorite = false;
//
//   /// 现货收藏
//   List<MSXSpotSymbolStar> _spotFavorites = [];
//
//   /// 合约收藏
//   List<String> _futuresFavorites = [];
//
//   /// 是否支持合约
//   bool _isFutures = false;
//
//   /// 是否支持杠杆
//   bool _isLever = false;
//
//   /// 是否支持现货
//   bool _isSpot = false;
//
//   /// 现货市场配置
//   MSXSpotMarketConfig? _spotMarketConfig;
//
//   /// 合约市场配置
//   MSXFuturesSymbolModel? _futuresMarketConfig;
//
//   /// 板块
//   List<String> _plates = [];
//
//   /// 行情
//   MSXMarketCurrentHeaderWidgetModel? _ticker;
//
//   /// 是否显示K线图，否为深度图
//   bool _isShowKChart = true;
//
//   /// K线数据
//   List<KLineEntity>? _klineDatas;
//
//   /// 是否加载失败
//   bool _isLoadKlineDataFailure = false;
//
//   /// 是否正在加载数据
//   bool _isLoading = true;
//
//   // tab索引
//   int _tabIndex = 0;
//
//   // 价格精度
//   int _pricePrecision = 4;
//
//   // 折合深度数量
//   int _depthPrecisionMerge = 5;
//
//   // 深度选择的价格精度
//   int _selectedPricePrecision = 4;
//   int? _lastSelectedPricePrecision;
//   List<MSXDepthItemWidgetModel>? _depthDatas;
//
//   List<DepthEntity>? _bidEntitys;
//   List<DepthEntity>? _askEntitys;
//
//   /// 最新成交
//   List<MSXTradeRecordWidgetModel>? _tradeRecords;
//
//   late MSXKlineDataRepository _klineDataRepository;
//
//   final _hostAppInfoApi = HostAppInfoApi();
//
//   final _etfController = MSXEtfNetAssetController();
//   final _coinIntroductionController = MSXCoinIntroductionController();
//   final _futuresInformationController = MSXFuturesInformationController();
//
//   // 历史买卖订单
//   List<HistoryOrderEntity>? _historyOrders;
//
//   // 当前委托订单
//   List<CurrentOrderEntity>? _currentOrders;
//
//   // 当前持仓以及浮盈
//   List<PositionEntity>? _currentPositions;
//
//   /// 画线控制器
//   final _drawingLineController = DrawingLineController();
//
//   /// 市场名
//   String get _marketName {
//     if (_marketType == MSXKlineMarketType.spot ||
//         _marketType == MSXKlineMarketType.margin) {
//       return _marketType.getSliderViewShowName(_symbol,
//           spotConfig: _spotMarketConfig);
//     } else {
//       final symbolName = _marketType.getSliderViewShowName(_symbol,
//           futuresConfig: _futuresMarketConfig);
//       final typeName =
//       _marketType.getPerpetualName(context, _symbol, _futuresMarketConfig);
//       return '$symbolName $typeName';
//     }
//   }
//
//   void _initKlineConfig() {
//     //更新缓存里的kline配置信息
//     MSXKlineSettingsLocalRepository.initKLineConfiguration();
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     _initKlineConfig();
//     WidgetsBinding.instance.addObserver(this);
//     _marketType =
//         MSXKlineMarketType.fromString(widget.marketType) ?? MSXKlineMarketType.spot;
//     _symbol = widget.klineSymbolController?.symbol ?? widget.symbol;
//     _getFavorites();
//
//     getSymbolTicker();
//
//     _tabController = TabController(length: 3, vsync: this);
//     _topTabController = TabController(length: 2, vsync: this);
//
//     _klineDataRepository = MSXKlineDataRepository(
//         delegate: this, marketType: _marketType, symbol: _symbol);
//   }
//
//   @override
//   void onLifecycleEvent(LifecycleEvent event) {
//     switch (event) {
//       case LifecycleEvent.push:
//         break;
//       case LifecycleEvent.visible:
//         _startWsFollow();
//         getSymbolTicker();
//         _updateMarketConfig();
//         _updateDrawConfig();
//         break;
//       case LifecycleEvent.active:
//         break;
//       case LifecycleEvent.inactive:
//         break;
//       case LifecycleEvent.invisible:
//         _stopWsFollow();
//         break;
//       case LifecycleEvent.pop:
//         break;
//     }
//   }
//
//   @override
//   void dispose() {
//     _drawingLineController.dispose();
//     _tabController.dispose();
//     _topTabController.dispose();
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }
//
//
//   @override
//   Widget build(BuildContext context) {
//
//     String base;
//     String quote;
//     int? pricePrecision;
//     final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
//     final secondaryCount =
//         mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;
//     switch (_marketType) {
//       case MSXKlineMarketType.spot:
//       case MSXKlineMarketType.margin:
//         if (_spotMarketConfig != null) {
//           base = _spotMarketConfig?.baseCurrency ?? '-';
//           quote = _spotMarketConfig?.quoteCurrency ?? '-';
//         } else {
//           base = _symbol.split('_').first;
//           quote = _symbol.split('_').last;
//         }
//         pricePrecision = _spotMarketConfig?.pricePrecision;
//         break;
//       default:
//         if (_futuresMarketConfig != null) {
//           base = _futuresMarketConfig?.baseCoin ?? '-';
//           quote = _futuresMarketConfig?.quoteCoin ?? '-';
//         } else {
//           base = _symbol.split('_').first;
//           quote = _symbol.split('_').last;
//         }
//         pricePrecision = _futuresMarketConfig?.pricePrecision;
//         break;
//     }
//
//     final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
//     double marketCurrentHeight = 102;
//     final double headerHeight = marketCurrentHeight +
//         (_isOpen
//             ? _klineDatas == null
//             ? 400
//             : _isShowKChart
//             ? (charHeight + secondaryCount * 64 + 64)
//             : 332
//             : 400);
//
//     List<Tab> tabs = [
//       Tab(text: context.l10n().k_line_entrust_order, height: 38),
//       Tab(text: context.l10n().k_line_latest_transaction, height: 38),
//     ];
//     List<Widget> tabBarViews = [
//       MSXDepthPage(
//         marketType: _marketType,
//         quote: MSXCurrencyConfigRepository()
//             .getCurrencyConfig(currency: quote)
//             ?.displayName ??
//             quote.toUpperCase(),
//         base: MSXCurrencyConfigRepository()
//             .getCurrencyConfig(currency: base)
//             ?.displayName ??
//             base.toUpperCase(),
//         datas: _depthDatas,
//       ),
//       MSXTradeRecordPage(
//         datas: _tradeRecords,
//         pricePrecision: pricePrecision,
//       ),
//     ];
//     final etfConfig =
//     MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: _symbol);
//     tabs.add(Tab(text: context.l10n().k_line_infomation, height: 38));
//     tabBarViews.add((_marketType == MSXKlineMarketType.spot ||
//         _marketType == MSXKlineMarketType.margin)
//         ? MSXCoinIntroductionPage(
//       coin: etfConfig != null ? _symbol : base,
//       isEtf: etfConfig != null,
//       etfController: _etfController,
//       controller: _coinIntroductionController,
//     )
//         : MSXFuturesKLineInformationPage(
//       symbol: _symbol,
//       futuresTypeApi: _marketType.futuresTypeApi(),
//       controller: _futuresInformationController,
//     ));
//
//
//     return ExtendedNestedScrollView(
//       onlyOneScrollInBody: true,
//       pinnedHeaderSliverHeightBuilder: () {
//         return 40;
//       },
//       headerSliverBuilder: (context, innerBoxIsScrolled) {
//         return [
//           SliverPersistentHeader(
//             delegate: MSXStickyWidgetDelegate(
//               child: PreferredSize(
//                 preferredSize: Size.fromHeight(headerHeight),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Container(
//                       height: marketCurrentHeight,
//                       decoration: BoxDecoration(
//                         border: Border(
//                           bottom: BorderSide(
//                             color: context.cvColors().borderSubtle,
//                             width: 1,
//                           ),
//                         ),
//                       ),
//                       padding: const EdgeInsets.symmetric(horizontal: 16),
//                       child: MSXMarketCurrentHeaderWidget(
//                         model: _ticker,
//                         base: base,
//                         quote: quote,
//                         plates: _plates,
//                       ),
//                     ),
//                     _isOpen
//                         ? _isLoadKlineDataFailure
//                         ? SizedBox(
//                       height: 400,
//                       width: double.infinity,
//                       child: InkWell(
//                         onTap: _refresh,
//                         child: const MSXKLineLoadingWidget(
//                             state:
//                             MSXKLineLoadingState.failure),
//                       ),
//                     )
//                         : _klineChartWidget()
//                         : SizedBox(
//                       height: 400,
//                       width: double.infinity,
//                       child: MSXOpenQuotationCountdownWidget(
//                         endTime: _openTime ?? 0,
//                         complete: () async {
//                           setState(() {
//                             _isOpen = true;
//                           });
//                           _startWsFollow();
//                           await _updateMarketConfig();
//                         },
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//           // SliverPersistentHeader(
//           //   delegate: MSXStickyWidgetDelegate(
//           //     child: PreferredSize(
//           //       child: Container(),
//           //     ),
//           //   ),
//           // ),
//           SliverPersistentHeader(
//             pinned: true,
//             delegate: MSXStickyWidgetDelegate(
//               child: PreferredSize(
//                 preferredSize: const Size.fromHeight(44),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: context.cvColors().bgFirst,
//                     border: Border(
//                       bottom: BorderSide(
//                         width: 1,
//                         color: context.cvColors().borderSubtle,
//                         style: BorderStyle.solid,
//                       ),
//                     ),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Align(
//                         alignment: Alignment.centerLeft,
//                         child: TabBar(
//                           dividerHeight: 0,
//                           tabAlignment: TabAlignment.start,
//                           controller: _tabController,
//                           padding: EdgeInsets.zero,
//                           isScrollable: true,
//                           indicator: MSXJCCustomIndicator(),
//                           unselectedLabelStyle: context
//                               .cvColors().textThird.s14W500,
//                           labelStyle: context
//                               .cvColors().textFirst.s14W500,
//                           labelPadding:
//                           const EdgeInsets.fromLTRB(16, 0, 0, 0),
//                           tabs: tabs,
//                           onTap: (value) {
//                             setState(() {
//                               _tabIndex = value;
//                             });
//                           },
//                         ),
//                       ),
//                       Offstage(
//                         offstage: _tabIndex != 0,
//                         child: _precisionWidget(),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ];
//       },
//       body: Container(
//         color: context.cvColors().bgFirst,
//         child: TabBarView(
//           controller: _tabController,
//           children: tabBarViews,
//         ),
//       ),
//     );
//   }
//
//   Widget _klineChartWidget() {
//     final charHeight = ref.watch(klineParamsProvider)?.chartHeight ?? 300;
//     final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
//     final secondaryCount =
//         mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;
//     MSXKlineInterval interval;
//     bool isSpot;
//     int? pricePrecision;
//     switch (_marketType) {
//       case MSXKlineMarketType.spot:
//       case MSXKlineMarketType.margin:
//         isSpot = true;
//         interval = mKlineDataParamsWatcher?.spotSelectedInterval ??
//             MSXKlineInterval.minute15;
//         pricePrecision = _spotMarketConfig?.pricePrecision;
//
//         break;
//       default:
//         isSpot = false;
//         interval = mKlineDataParamsWatcher?.futuresSelectedInterval ??
//             MSXKlineInterval.minute15;
//         pricePrecision = _futuresMarketConfig?.pricePrecision;
//         break;
//     }
//
//     return SizedBox(
//       height: _isShowKChart ? (charHeight + secondaryCount * 64 + 64) : 332,
//       width: double.infinity,
//       child: MSXKChartMainWidget(
//         marketType: _marketType,
//         controller: _drawingLineController,
//         chartHeight: charHeight,
//         secondaryChartCount: secondaryCount,
//         isShowKChart: _isShowKChart,
//         klineDatas: _klineDatas,
//         bidEntitys: _bidEntitys,
//         askEntitys: _askEntitys,
//         selectedInterval: _isShowKChart ? interval : null,
//         pricePrecision: pricePrecision,
//         isLoading: _isLoading,
//         historyOrders: _historyOrders,
//         currentOrders: _currentOrders,
//         currentPositions: _currentPositions,
//         onSelectedInterval: (interval) {
//           _isShowKChart = true;
//           _klineDataRepository.updateTimeInterval(interval);
//           setState(() {
//             _isLoading = true;
//           });
//           final paramsState = ref.read(klineDataParamsProvider.notifier);
//           switch (_marketType) {
//             case MSXKlineMarketType.spot:
//             case MSXKlineMarketType.margin:
//               paramsState.updateSpotSelectedInterval(interval);
//               break;
//             default:
//               paramsState.updateFuturesSelectedInterval(interval);
//               break;
//           }
//         },
//         onLoadMore: () {
//           if (_klineDatas != null && _klineDatas!.isNotEmpty) {
//             final endTime = _klineDatas?.first.time;
//             if (endTime != null) {
//               setState(() {
//                 _isLoading = true;
//               });
//               _klineDataRepository.getKlineHistory(
//                   interval: interval.key(), endTime: endTime);
//             }
//           }
//         },
//         onDepthChart: () {
//           setState(() {
//             _isShowKChart = false;
//           });
//         },
//         onSetting: () {
//           showChartSettingDialog(
//             context,
//             marketType: _marketType,
//             onDrawLine: () {
//               final paramsState = ref.read(klineDrawParamsProvider.notifier);
//               paramsState.updateDrawState(true);
//
//               _hostAppInfoApi
//                   .setApplicationRotation(true)
//                   .then((value) => SystemChrome.setPreferredOrientations([
//                 Platform.isAndroid
//                     ? DeviceOrientation.landscapeLeft
//                     : DeviceOrientation.landscapeRight
//               ]));
//             },
//           );
//         },
//         onFullScreen: () {
//           _hostAppInfoApi
//               .setApplicationRotation(true)
//               .then((value) => SystemChrome.setPreferredOrientations([
//             Platform.isAndroid
//                 ? DeviceOrientation.landscapeLeft
//                 : DeviceOrientation.landscapeRight
//           ]));
//         },
//         onSortIntervals: () {
//           context.push(
//               MSXRouterManifest.kLineIntervalSortPage(marketType: _marketType));
//         },
//       ),
//     );
//   }
//
//   /// 精度设置
//   Widget _precisionWidget() {
//     switch (_marketType) {
//       case MSXKlineMarketType.spot:
//       case MSXKlineMarketType.margin:
//         break;
//       default:
//         break;
//     }
//
//     return InkWell(
//       onTap: () {
//         _onDepthMarge();
//       },
//       child: Container(
//         height: 40,
//         padding: const EdgeInsets.only(left: 10, right: 16),
//         alignment: Alignment.center,
//         child: Container(
//           padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
//           decoration: BoxDecoration(
//               color: context.cvColors().bgSecond,
//               borderRadius: BorderRadius.circular(2)),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text(
//                 pow(10, -_selectedPricePrecision)
//                     .toDecimalString()
//                     ?.toIndentString() ??
//                     '-',
//                 style: context.cvColors().textFirst.s10W400,
//               ),
//               Padding(
//                 padding: const EdgeInsets.only(left: 20),
//                 child: SvgPicture.asset(
//                   context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
//                   width: 8,
//                   height: 4,
//                   colorFilter: ColorFilter.mode(
//                       context.cvColors().textFirst,
//                       BlendMode.srcATop),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }