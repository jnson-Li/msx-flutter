import 'dart:io';
import 'package:msx/msx_k_line/msx_widget/msx_kline_page_layout.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_liquidity_pool/msx_liquidity_pool_widget.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_recently_trade/msx_recently_trade_widget.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_token_information_widget.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_user_asset_widget.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_widget/msx_on_chain_header_widget.dart';
import 'package:msx/msx_k_line/msx_track/msx_kline_events_tracker.dart';
import 'package:msx/msx_k_line/msx_widget/msx_favorite_button.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_tab_bar.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_drawer/msx_on_chain_drawer_page.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_sticky_widget_delegate.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_chart_main_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_bottom_action_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_chart_setting_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:screenshot/screenshot.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXOnChainKLineMainPage extends ConsumerStatefulWidget {
  const MSXOnChainKLineMainPage({
    super.key,
    this.enterFrom,
  });

  /// 来源
  final String? enterFrom;

  @override
  ConsumerState<MSXOnChainKLineMainPage> createState() =>
      MSX_OnChainKLineMainPageState();
}

class MSX_OnChainKLineMainPageState extends ConsumerState<MSXOnChainKLineMainPage>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        LifecycleAware,
        LifecycleMixin {
  late TabController _tabController;
  late TabController _topTabController;
  MSXOnChainKLineController controller = Get.find();

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();

  final ScreenshotController _kLineScreenshotController =
  ScreenshotController();


  final MSXKlineMarketType _marketType = MSXKlineMarketType.onChainType;

  List<DepthEntity>? _bidEntitys;
  List<DepthEntity>? _askEntitys;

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
    MSXOnChainTracker.trackNormalEvent('OnChainK线页初始化');

    super.initState();
    _initKlineConfig();
    WidgetsBinding.instance.addObserver(this);

    getSymbolTicker();

    _tabController = TabController(length: 3, vsync: this);
    _topTabController = TabController(length: 2, vsync: this);
    _loadStockNotice();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      MSXKLineEventsTracker.trackKLineMainPageEnter(klineMarketType: _marketType, symbol: controller.symbol.value, enterFrom: widget.enterFrom);
    });
  }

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
    MSXOnChainTracker.trackPageView('OnChainK线页生命周期: $event');

    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        getSymbolTicker();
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

    // 风险提示逻辑
    if (event == LifecycleEvent.push ||
        event == LifecycleEvent.visible) {
      if (!Get.isRegistered<MSXOnChainKLineController>()) {
        return;
      }
      controller.bRiskTipsShow = true;
      controller.updateRiskTipsShowStatus();
    }
  }

  @override
  void dispose() {
    MSXOnChainTracker.trackNormalEvent('OnChainK线页销毁');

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
          backgroundColor: context.cvColors().bgFirst,
          appBar: MSXJCAppBar(
            titleLeft: true,
            titleWidth: msxKlineTitleWidth(context),
            titleWidget: InkWell(
              onTap: _onOpenSymbolDrawer,
              child: Row(
                children: [
                  Obx(() {
                    MSXOnChainTokenDetailModel? detail =
                        controller.tokenDetail.value;
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: MSXOnChainSymbolAvatarWidget(
                        name: detail?.symbol ?? '',
                        chainName: detail?.chain ?? '',
                        symbolImage: detail?.image ?? '',
                        chainImage: detail?.chainImage ?? '',
                        width: 30,
                        height: 30,
                        chainWidth: 14,
                        chainHeight: 14,
                      ),
                    );
                  }),
                  Flexible(child: Obx(() {
                    return Text(
                      controller.symbol.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context
                          .h10()
                          .copyWith(color: context.cvColors().textFirst),
                    );
                  })),
                  const SizedBox(width: 4),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxKLineDownArrow,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                ],
              ),
            ),
            actions: [
              Obx(() {
                bool isFavorite = controller.isFavorite.value;
                return MSXFavoriteButton(
                  onTap: () {
                    MSXOnChainTracker.trackButtonClick('OnChainK线页右上角收藏按钮点击');
                    controller.handleFavorite();
                  },
                  isFavorite: isFavorite,
                );
                // return InkWell(
                //   onTap: () {
                //     controller.handleFavorite();
                //   },
                //   child: Container(
                //     margin: const EdgeInsets.symmetric(horizontal: 16),
                //     child: SvgPicture.asset(MsximageAsset.assetSvgMsxKStar,
                //         width: 20,
                //         height: 20,
                //         colorFilter: ColorFilter.mode(
                //             isFavorite
                //                 ? context.cvColors().orange
                //                 : context.cvColors().iconFillColor,
                //             BlendMode.srcATop)),
                //   ),
                // );
              }),
              InkWell(
                onTap: _share,
                child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxKShare),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop)),
              ),
            ],
          ),
          // drawerEnableOpenDragGesture: false,
          // drawer: Drawer(
          //   width: kJCScreenUtil.screenWidth * 4 / 5,
          //   child: MSXOnChainDrawerPage(
          //     clickSymbolCallback: (infoItem) {
          //       controller.changeSymbol(
          //         newSymbol: infoItem.symbol ?? '',
          //         newAddress: infoItem.contractAddress ?? '',
          //         newChain: infoItem.chain ?? '',
          //       );
          //       context.safePop();
          //     },
          //     fromPageName: 'trade_onchain_kline_sidebar_search',
          //   ),
          // ),
          // onDrawerChanged: (value) {
          //   if (!value) {
          //     controller.getFavorites();
          //   }
          // },
          body: MSXKlinePageLayout(child: Column(
            children: [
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
              _buildTopTab(),
              Expanded(
                child: TabBarView(
                  controller: _topTabController,
                  children: [
                    _buildChartPage(),
                    const MSXTokenInformationWidget(),
                  ],
                ),
              ),
              _bottomWidget(),
            ],
          )),
        ),
      );
    });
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
        unselectedLabelStyle: context
            .cvColors().textThird.s14W500,
        labelStyle: context
            .cvColors().textFirst.s14W500,
        labelPadding:
        const EdgeInsets.fromLTRB(16, 0, 0, 0),
        tabs: tabs,
        onTap: (value) {

        },
      ),
    );
  }
  Widget _buildChartPage() {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    final secondaryCount =
        mKlineDataParamsWatcher?.secondaryStates?.length ?? 0;

    final charHeight = ref
        .watch(klineParamsProvider)
        ?.chartHeight ?? 400;
    double marketCurrentHeight = 102;
    final double headerHeight = (charHeight + secondaryCount * 64 + 66);
    return ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      controller: controller.scrollController,
      pinnedHeaderSliverHeightBuilder: () {
        return 40;
      },
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverPersistentHeader(
            delegate: MSXStickyWidgetDelegate(
              child: PreferredSize(
                preferredSize: Size.fromHeight(marketCurrentHeight),
                child: SizedBox(
                  height: marketCurrentHeight,
                  width: double.infinity,
                  child: MSXOnChainHeaderWidget(
                    height: marketCurrentHeight,
                    quote: 'USDT',
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _buildRiskTips(),
          ),
          SliverPersistentHeader(
            delegate: MSXStickyWidgetDelegate(
              child: PreferredSize(
                preferredSize: Size.fromHeight(headerHeight),
                child: _klineChartWidget(),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXKLineTabBarDelegate(
              controller: _tabController,
              tabs: [
                context.l10n().on_chain_kline_recently_trade,
                context.l10n().on_chain_kline_liquidity_pool_title,
                context.l10n().on_chain_kline_user_asset_title,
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
          //               width: MediaQuery.of(context).size.width,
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
          //                 labelPadding:
          //                 const EdgeInsets.fromLTRB(10, 0, 10, 0),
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
          Obx(() {
            return MSXRecentlyTradeWidget(
              address: controller.tokenDetail.value?.contractAddress,
              chain: controller.tokenDetail.value?.chain,
            );
          }),
          const MSXLiquidityPoolWidget(),
          const XCMUserAssetWidget(),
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
      int? pricePrecision = controller.tokenDetail.value?.displayDecimal;

      return GetBuilder<MSXOnChainKLineController>(
          id: MSXOnChainKLineController.onChainKLineUpdate,
          builder: (controller) {
            // if (controller.isLoadKlineDataFailure) {
            //   return SizedBox(
            //     height: 400,
            //     width: double.infinity,
            //     child: InkWell(
            //       onTap: controller.refresh,
            //       child:
            //       const MSXKLineLoadingWidget(state: MSXKLineLoadingState.failure),
            //     ),
            //   );
            // }
            return SizedBox(
              height: charHeight + secondaryCount * 64 + 64,
              width: double.infinity,
              child: MSXKChartMainWidget(
                marketType: MSXKlineMarketType.onChainType,
                controller: _drawingLineController,
                chartHeight: charHeight,
                secondaryChartCount: secondaryCount,
                isShowKChart: true,
                klineDatas: controller.klineDatas,
                bidEntitys: _bidEntitys,
                askEntitys: _askEntitys,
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
                  paramsState.updateOnChainSelectedInterval(interval);
                },
                priceFormat: (number) {
                  return number.toString().onChainPriceFormat();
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
                  context.push(
                      MSXRouterManifest.kLineIntervalSortPage(marketType: _marketType));
                },
              ),
            );
          });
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
        marketType: MSXKlineMarketType.onChainType,
        symbol: '',
        isEnableWarning: false,
        isLever: false,
        // isLever: _isLever,
        isSpot: false,
        onBuy: () {
          MSXOnChainTracker.trackButtonClick('OnChain点击K线页买入按钮');
          _trade(side: 'BUY');
        },
        onSell: () {
          MSXOnChainTracker.trackButtonClick('OnChain点击K线页卖出按钮');
          _trade(side: 'SELL');
        },
      ),
    );
  }

  /// 选择市场抽屉
  void _onOpenSymbolDrawer() {
    // _scaffoldKey.currentState?.openDrawer();
    MSXOnChainTracker.trackButtonClick('OnChainK线页左上角币对选择按钮点击');
    _openDrawer();
  }

  /// 更新画线相关配置
  void _updateDrawConfig() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
      final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;
      final drawingLines = mKlineDrawParamsWatcher.drawingLines;
      final lines = drawingLines[_marketType.typeKey + controller.address];
      lines?.forEach((element) {
        element.isActive = false;
      });
      _drawingLineController.isHidden = isHiddenDrawingLine;
      _drawingLineController.updateDrawingLines(lines ?? []);
    });
  }

  /// 分享
  void _share() {
    MSXOnChainTracker.trackButtonClick('OnChainK线页右上角分享按钮点击');
    startKlineShare(
      context,
      chartController: _kLineScreenshotController,
    );
  }

  /// 交易 [side] `BUY`为买，`SELL`为卖
  void _trade({required String side}) {
    MSXKLineEventsTracker.trackKLineMainPageClick(klineMarketType: _marketType, symbol: controller.symbol.value, enterFrom: widget.enterFrom,isBtnBuy: side == 'BUY');
    pushToOnChainTrade(symbol: controller.symbol.value, chain: controller.chain, address: controller.address, side: side);

  }

  //K线处理
  void getSymbolTicker() {
    //TODO
  }

  Future _openDrawer() {
    MSXOnChainTracker.trackPageView(
      'OnChain币对选择弹窗',
      isDialog: true,
      extraData: {
        'from': 'K线页面',
      },
    );
    return showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      clipBehavior: Clip.antiAlias,
      constraints:
      BoxConstraints(maxHeight: MediaQuery.of(context).size.height - 100),
      builder: (context) {
        return MSXOnChainDrawerPage(
          sceneType: MSXSceneType.drawer,
          clickSymbolCallback: (infoItem) {
            MSXOnChainTracker.trackButtonClick(
              'OnChain币对选择列表点击代币',
              screenName: 'k线页面',
              extraData: {
                'symbol': infoItem.symbol ?? '',
                'address': infoItem.contractAddress ?? '',
                'chain': infoItem.chain ?? '',
              },
            );
            controller.changeSymbol(
              newSymbol: infoItem.symbol ?? '',
              newAddress: infoItem.contractAddress ?? '',
              newChain: infoItem.chain ?? '',
            );
            context.popHybrid();
          },
          fromPageName: 'trade_onchain_sidebar_search',
        );
      },
    ).then((value) {
      controller.getFavorites();
    });
  }


  /// 代币风险提示tips组件
  Widget _buildRiskTips() {
    if (!Get.isRegistered<MSXOnChainKLineController>()) {
      return const SizedBox.shrink();
    }
    return GetBuilder<MSXOnChainKLineController>(
      id: MSXOnChainKLineController.riskTipsShowId,
      builder: (c) {
        final tokenDetail = c.tokenDetail.value;
        bool bShow = c.bRiskTipsShow;
        return Visibility(
          visible: bShow,
          child: GetBuilder<MSXOnChainKLineController>(
            id: MSXOnChainKLineController.tickerDataUpdate,
            builder: (innerC) {
              MSXOnChainRiskType riskType = tokenDetail?.riskType ?? MSXOnChainRiskType.none;
              bool isLowLiquidity = MSXOnChainRiskNoticeManager.isLowLiquidity(
                tickerModel: c.ticker,
                tokenDetail: c.tokenDetail.value,
              );
              bool higherRisk = MSXOnChainRiskNoticeManager.higherThanLowLiquidity(riskType);
              if (isLowLiquidity && !higherRisk) {
                riskType = MSXOnChainRiskType.lowLiquidity;
              }
              if (riskType == MSXOnChainRiskType.none) {
                return const SizedBox.shrink();
              }
              return MSXOnChainRiskNoticeManager.getKlinePageTips(
                context: context,
                riskType: riskType,
                closeCallback: () {
                  innerC.updateRiskTipsShowStatus(ctlResult: false);
                },
              );
            },
          ),
        );
      },
    );
  }
}
