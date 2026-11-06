import 'dart:io';

import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_stock/msx_controller/msx_stock_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_stock/msx_page/msx_stock_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_stock/msx_widget/msx_stock_kline_header_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_favorite_button.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_tab_bar.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_chart_setting_dialog.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_stocks_drawer_page.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:screenshot/screenshot.dart';

class MSXStockKLineMainPage extends ConsumerStatefulWidget {
  const MSXStockKLineMainPage({
    super.key,
  });

  @override
  ConsumerState<MSXStockKLineMainPage> createState() => MSX_StockKLineMainPageState();
}

class MSX_StockKLineMainPageState extends ConsumerState<MSXStockKLineMainPage>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        LifecycleAware,
        LifecycleMixin {
  late TabController _tabController;
  late TabController _topTabController;
  MSXStockKLineController controller = Get.find();

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();

  final ScreenshotController _kLineScreenshotController =
  ScreenshotController();

  final MSXKlineMarketType _marketType = MSXKlineMarketType.stock;

  final _hostAppInfoApi = HostAppInfoApi();

  // 历史买卖订单
  List<HistoryOrderEntity>? _historyOrders;

  // 当前委托订单
  List<CurrentOrderEntity>? _currentOrders;

  // 当前持仓以及浮盈
  List<PositionEntity>? _currentPositions;

  /// 画线控制器
  final _drawingLineController = DrawingLineController();

  /// K 线顶部休市提醒数据（仅当接口返回有效在线配置时展示标题，点击弹出详情弹窗）。
  MSXKlineStockNoticeItem? _stockNotice;

  /// 用户是否在当前页面手动关闭了休市提醒横幅。
  bool _isStockNoticeDismissed = false;

  void _initKlineConfig() {
    //更新缓存里的kline配置信息
    MSXKlineSettingsLocalRepository.initKLineConfiguration();
  }

  @override
  void initState() {
    super.initState();
    _initKlineConfig();
    WidgetsBinding.instance.addObserver(this);

    _tabController = TabController(length: 2, vsync: this);
    _topTabController = TabController(length: 1, vsync: this);
    _loadStockNotice();
  }

  // 异步请求新平台休市提醒公开列表接口并更新顶部横幅。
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
        _updateDrawConfig();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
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
    return StreamBuilder(
        stream: MSXKlineSettingsLocalRepository.stream.where((value) {
          return value == "klineParamsProviderUpdate" ||
              value == "klineDataParamsProviderUpdate";
        }), builder: (context, snapshot) {
      return Screenshot(
        controller: _kLineScreenshotController,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: context
              .cvColors()
              .bgFirst,
          // 股票 K 线详情页主干区域：状态栏安全区下方依次展示可关闭休市提醒横幅、交易对导航栏、Tab 栏与图表区
          body: Column(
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
                titleWidth: kJCScreenUtil.screenWidth - 135,
                titleWidget: InkWell(
                  onTap: _onOpenSymbolDrawer,
                  child: Obx(() {
                    MSXStocksMarketModel? marketModel =
                        controller.stocksMarketModel.value;
                    String name = marketModel?.symbol.displayName
                        ?.split("/")[0]
                        .toUpperCase() ??
                        '--';
                    String code = '--';
                    if (marketModel != null) {
                      code =
                      '${marketModel.symbol.baseCurrency?.toUpperCase() ??
                          ''}.${marketModel.symbol.market}';
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                name,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s18W600,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            SvgPicture.asset(
                              MsximageAsset.assetSvgMsxKLineDownArrow,
                              width: 20,
                              height: 20,
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst, BlendMode.srcATop),
                            ),
                            GetBuilder<MSXStockStateController>(
                                tag: 'kline',
                                id: MSXStockStateController.stockStateUpdateId,
                                builder: (controller) {
                                  String tagName = controller.getTagName(context);
                                  return Visibility(
                                    visible: tagName.isNotEmpty,
                                    child: Container(
                                      height: 18,
                                      margin: const EdgeInsets.only(left: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.all(
                                          Radius.circular(4),
                                        ),
                                        border: BoxBorder.all(
                                          color:
                                          controller.getTagBorderColor(context),
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        tagName,
                                        style:
                                        controller
                                            .getTagColor(context)
                                            .s10W500,
                                      ),
                                    ),
                                  );
                                }),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                            code,
                            style: context
                                .cvColors()
                                .textThird
                                .s12W400,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
                actions: [
                  Obx(() {
                    bool isFavorite = controller.isFavorite.value;
                    return MSXFavoriteButton(
                        onTap: () {
                          controller.handleFavorite(context);
                        },
                        isFavorite: isFavorite,
                    );
                  }),
                  InkWell(
                    onTap: _share,
                    child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxKShare),
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                            context
                                .cvColors()
                                .iconFillColor, BlendMode.srcATop)),
                  ),
                ],
              ),
              _buildTopTab(),
              Expanded(
                child: TabBarView(
                  controller: _topTabController,
                  children: [
                    _buildChartPage(),
                  ],
                ),
              ),
              _bottomWidget(),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildTopTab() {
    List<Tab> tabs = [
      Tab(text: context
          .l10n()
          .kline_chart_tab_name, height: 40),
      // Tab(text: context.l10n().k_line_infomation, height: 40),
    ];
    return Container(
      height: 40,
      width: double.infinity,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context
                .cvColors()
                .borderSubtle,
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
        unselectedLabelStyle: context
            .cvColors()
            .textThird
            .s14W500,
        labelStyle: context
            .cvColors()
            .textFirst
            .s14W500,
        labelPadding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
        tabs: tabs,
        onTap: (value) {},
      ),
    );
  }

  Widget _buildChartPage() {
    // 订阅 K 线参数，指标或图表高度变化时重建行情区域。
    ref.watch(klineDataParamsProvider);
    ref.watch(klineParamsProvider);
    double marketCurrentHeight = 102;
    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      controller: controller.scrollController,
      pinnedHeaderSliverHeightBuilder: () {
        return 40;
      },
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MSXStockKlineHeaderWidget(
                  height: marketCurrentHeight,
                ),
                _klineChartWidget()
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXKLineTabBarDelegate(
              controller: _tabController,
              tabs: [
                context.l10n().stock_kline_realtime_tick,
                context.l10n().stock_kline_trade_tick
              ],
              onChanged: (index) {
              },
            ),
          ),
          // SliverPersistentHeader(
          //   pinned: true,
          //   delegate: MSXStickyWidgetDelegate(
          //     child: PreferredSize(
          //       preferredSize: const Size.fromHeight(40),
          //       child: Container(
          //         decoration: BoxDecoration(
          //           color: context
          //               .cvColors()
          //               .bgFirst,
          //           border: Border(
          //             bottom: BorderSide(
          //               width: 0.5,
          //               color: context
          //                   .cvColors()
          //                   .borderSubtle,
          //               style: BorderStyle.solid,
          //             ),
          //           ),
          //         ),
          //         child: Row(
          //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //           children: [
          //             Container(
          //               width: MediaQuery
          //                   .of(context)
          //                   .size
          //                   .width,
          //               alignment: Alignment.centerLeft,
          //               child: TabBar(
          //                 dividerHeight: 0,
          //                 tabAlignment: TabAlignment.start,
          //                 controller: _tabController,
          //                 padding: EdgeInsets.zero,
          //                 isScrollable: true,
          //                 indicator: const MSXJCCustomIndicator(),
          //                 unselectedLabelStyle:
          //                 context
          //                     .cvColors()
          //                     .textThird
          //                     .s14W500,
          //                 labelStyle: context
          //                     .cvColors()
          //                     .textFirst
          //                     .s14W500,
          //                 labelPadding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
          //                 tabs: tabs,
          //                 onTap: (value) {},
          //               ),
          //             ),
          //           ],
          //         ),
          //       ),
          //     ),
          //   ),
          // ),
        ];
      },
      body: TabBarView(
        controller: _tabController,
        children: [
          GetBuilder<MSXStockKLineController>(
              id: MSXStockKLineController.stockKLineDepthUpdate,
              builder: (controller) {
                return MSXDepthPage(
                  marketType: _marketType,
                  quote: controller
                      .stocksMarketModel.value?.symbol.quoteCurrency
                      ?.toUpperCase() ??
                      '',
                  base: '',
                  datas: controller.depthDatas,
                );
              }),
          GetBuilder<MSXStockKLineController>(
              id: MSXStockKLineController.stockKLineRecentTradeUpdate,
              builder: (controller) {
                return MSXStockTradeRecordPage(
                  datas: controller.tradeRecords,
                  quoteToken: controller.stocksMarketModel.value?.symbol
                      .quoteCurrency,
                  pricePrecision: controller.pricePrecision,
                );
              })
        ],
      ),
    );
  }

  Widget _klineChartWidget() {
    final charHeight = ref
        .watch(klineParamsProvider)
        ?.chartHeight ?? 300;
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount =
        mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;
    return Obx(() {
      int pricePrecision = controller.stocksMarketModel.value?.symbol
          .pricePrecision ?? 4;
      return GetBuilder<MSXStockKLineController>(
        id: MSXStockKLineController.stockKLineUpdate,
        builder: (controller) {
          return SizedBox(
            height: charHeight + secondaryCount * 64 + 64,
            width: double.infinity,
            child: MSXKChartMainWidget(
              marketType: _marketType,
              controller: _drawingLineController,
              chartHeight: charHeight,
              secondaryChartCount: secondaryCount,
              isShowKChart: true,
              klineDatas: controller.klineDatas,
              bidEntitys: controller.bidEntity,
              askEntitys: controller.askEntity,
              selectedInterval: controller.currentInterval,
              pricePrecision: pricePrecision,
              isLoading: controller.inLoading,
              showDepthChart: false,
              historyOrders: _historyOrders,
              currentOrders: _currentOrders,
              currentPositions: _currentPositions,
              onSelectedInterval: (interval) {
                controller.updateTimeInterval(interval);
                final paramsState = ref.read(klineDataParamsProvider.notifier);
                paramsState.updateStockSelectedInterval(interval);
              },
              onLoadMore: () {
                controller.getKlineHistory();
              },
              onSetting: () {
                showChartSettingDialog(
                  context,
                  marketType: _marketType,
                  onDrawLine: () {
                    final paramsState =
                    ref.read(klineDrawParamsProvider.notifier);
                    paramsState.updateDrawState(true);
                    _hostAppInfoApi
                        .setApplicationRotation(true)
                        .then((value) =>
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
                _hostAppInfoApi
                    .setApplicationRotation(true)
                    .then((value) =>
                    SystemChrome.setPreferredOrientations([
                      Platform.isAndroid
                          ? DeviceOrientation.landscapeLeft
                          : DeviceOrientation.landscapeRight
                    ])
                );
              },
              onSortIntervals: () {
                context.push(MSXRouterManifest.kLineIntervalSortPage(
                    marketType: _marketType));
              },
            ),
          );
        },
      );
    });
  }

  /// 底部控件
  Widget _bottomWidget() {
    return SizedBox(
      height: 64 + 8 + MediaQuery
          .of(context)
          .padding
          .bottom,
      child: MSXKLineBottomActionWidget(
        marketType: MSXKlineMarketType.stock,
        symbol: '',
        isEnableWarning: false,
        isLever: false,
        // isLever: _isLever,
        isSpot: false,
        onBuy: () {
          _trade(side: 'BUY');
        },
        onSell: () {
          _trade(side: 'SELL');
        },
      ),
    );
  }

  /// 选择市场抽屉
  void _onOpenSymbolDrawer() {
    // _scaffoldKey.currentState?.openDrawer();
    _openDrawer();
  }

  /// 更新画线相关配置
  void _updateDrawConfig() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
      final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;
      final drawingLines = mKlineDrawParamsWatcher.drawingLines;
      final lines = drawingLines[_marketType.typeKey + controller.symbol.value];
      lines?.forEach((element) {
        element.isActive = false;
      });
      _drawingLineController.isHidden = isHiddenDrawingLine;
      _drawingLineController.updateDrawingLines(lines ?? []);
    });
  }

  /// 分享
  void _share() {
    startKlineShare(
      context,
      chartController: _kLineScreenshotController,
    );
  }

  /// 交易 [side] `BUY`为买，`SELL`为卖
  void _trade({required String side}) {
    pushToStockTrade(
        symbol: controller.stocksMarketModel.value?.symbol.symbol, side: side);
  }

  Future _openDrawer() {
    return showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context
          .cvColors()
          .bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      clipBehavior: Clip.antiAlias,
      constraints:
      BoxConstraints(maxHeight: MediaQuery
          .of(context)
          .size
          .height - 100),
      builder: (context) {
        return MSXStocksDrawer(
          clickSymbolCallback: (infoItem) {
            controller.changeSymbol(infoItem.symbol.symbol ?? '');
            context.popHybrid();
          },
        );
      },
    ).then((value) {
      controller.getFavorites();
    });
  }
}
