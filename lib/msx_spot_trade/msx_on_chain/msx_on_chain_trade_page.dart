import 'dart:async';
import 'dart:ui' as ui;

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/cex_copy_trade/msx_pages/msx_leader/msx_leader_main_page/msx_provider/msx_copy_trade_provider.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_more_dialog.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_drawer/msx_on_chain_drawer_page.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_start_timer_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_fee_setting/msx_on_chain_slippage_setting_dialog.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_asset_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_current_order_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_trade_bottom_tabbar_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_trade_header_market_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_on_chain_trade_left_widegt.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_fee_setting/msx_on_chain_trade_fee_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_right/msx_on_chain_trade_right_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:msx/msx_spot_trade/msx_track/msx_main_trade_tracker.dart';

class MSXOnChainTradePage extends ConsumerStatefulWidget {
  /// 该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆,etf,onchain
  final MSXBizType bizType;

  final int tabIndex; //0:现货，1:ETF,2:杠杆

  const MSXOnChainTradePage(
      {super.key,
      this.bizType = MSXBizType.onChain,
      required this.openSpotDrawer,
      required this.tabIndex,
      required this.symbolChangeController});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  final MSXSymbolChangeController symbolChangeController;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXOnChainTradePageState();
}

class MSXOnChainTradePageState extends ConsumerState<MSXOnChainTradePage>
    with
        WidgetsBindingObserver,
        SingleTickerProviderStateMixin,
        LifecycleAware,
        LifecycleMixin {
  MSXStateChangeController? _stateChangeController;

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  ///下单类型的key，用于计算下单类型弹窗的位置
  // final GlobalKey keyOrderType = GlobalKey();

  int state = 0; //默认为买
  MSXOnChainOrderType orderType = MSXOnChainOrderType.market; //默认为市价单

  late TabController _tabController;

  int tabIndex = 0;

  //是否隐藏其他交易对
  bool hideOtherSymbol = false;

  /// 页面上显示的当前精度
  String? currentPrecision;

  MSXDepthClickController depthClickController = MSXDepthClickController();
  MSXClearInputController clearInputController = MSXClearInputController();
  MSXStartTimerController startTimerController = MSXStartTimerController();

  late MSXSymbolChangeController _symbolChangeController;

  ///下单区是在左侧还是右侧
  String? spotOrderLayout;

  late MSXTickersChangeController tickersChangeController;

  late MSXAvailableChangeController availableChangeController;

  /// 控制器
  late MSXOnChainTradeController onChainTradeController;



  ///是否首次，首次不订阅ws，由controller初始化完成自己订阅
  bool isFirst = true;

  int? _visibleTimestamp;
  bool _hasReportedLoadTime = false;
  Worker? _trackWorker;

  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXMainTradeTracker.trackTradeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'trade_onchain',
      );
      _visibleTimestamp = null;
    }
  }

  /// 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null && onChainTradeController.tokenDetail.value != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXMainTradeTracker.trackTradeLoadTime(
        pageId: 'trade_onchain',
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

  void getSpotOrderLayout() {
    MSXOnchainTradePrefs.getOnChainOrderLayout().then((value) {
      if (value != spotOrderLayout) {
        setState(() {
          spotOrderLayout = value;
        });
      }
    });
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
          _buildRiskTips(),
          const SizedBox(
            height: 12,
          ),
          Obx(() {
            return MSXOnChainHeadMarketWidget(
              chainDetailModel: onChainTradeController.tokenDetail.value,
              callback: () {
                showMoreWidget(
                    context: context,
                    coinType: MSXKlineMarketType.onChainType,
                    isFutures: false,
                    isOptional: onChainTradeController.isFavorite.value,
                    onTapChanged: (value) {
                      moreWidgetOnTap(value);
                    });
              },
              openSpotDrawer: (value) async {
                // widget.openSpotDrawer(value);
                await _openDrawer();
                onChainTradeController.getFavorites();
              },
            );
          }),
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
                            MSXOnChainTracker.trackNormalEvent('OnChain交易页下拉刷新');
                            onChainTradeController.initSymbol();
                            await Future.delayed(const Duration(seconds: 2));
                            _refreshController.refreshCompleted();
                          },
                          child: CustomScrollView(slivers: <Widget>[
                            // 如果不是Sliver家族的Widget，需要使用SliverToBoxAdapter做层包裹
                            SliverToBoxAdapter(
                              child: Column(
                                children: [
                                  _mainBody(),
                                  Obx(() {
                                    return MSXOnChainTradeBottomTabBarWidget(
                                      tabController: _tabController,
                                      currentOrderList: onChainTradeController
                                          .currentOrderList.value,
                                      hideOtherSymbol: hideOtherSymbol,
                                      onChainDetailModel: onChainTradeController
                                          .tokenDetail.value,
                                    );
                                  })
                                ],
                              ),
                            ),
                            _bottomWidget(),
                            // 底部让出80导航栏高度，避免滑到底部展示不全
                            SliverToBoxAdapter(child: SizedBox(height: 80)),
                          ]))),
                  // Offstage(
                  //   offstage: tradePageShowKChart != true,
                  //   child: MSXMiniKlineWidget(
                  //       controller: _miniKlineController,
                  //       marketType: '10',
                  //       symbol: currentSymbolConfig?.symbol ?? 'btc_usdt'),
                  // )
                ],
              ),
            ],
          ))
        ],
      ),
    );
  }

  Widget _mainBody() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: spotOrderLayout == 'left'
                ? MSXUIConstants.px_20
                : MSXUIConstants.px_14,
            right: MSXUIConstants.px_20,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: spotOrderLayout == 'left'
                ? ui.TextDirection.ltr
                : ui.TextDirection.rtl,
            children: [getLeftLayout(), getRightLayout()],
          ),
        ),
        const SizedBox(height: 14),
        MSXOnChainTradeFeeWidget(controller: onChainTradeController),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _bottomWidget() {
    switch (tabIndex) {
      case 0:
        return _currentOrdering();
      case 1:
        return _spotAssets();
      default:
        return const SizedBox();
    }
  }

  /// 当前委托
  Widget _currentOrdering() {
    return Obx(() {
      return MSXOnChainCurrentOrderWidget(
        currentOrderList: onChainTradeController.currentOrderList.value,
        onChainDetailModel: onChainTradeController.tokenDetail.value,
        onHide: (value) {
          setState(() {
            hideOtherSymbol = value;
          });
        },
        symbolCallback: ({String? symbol, String? chain, String? address}) {
          //点击市场名称切换市场
          if (onChainTradeController.symbol == symbol) {
            return;
          }
          onChainTradeController.changeSymbol(
            symbol ?? '',
            chain ?? '',
            address ?? '',
          );
        },
        availableChangeController: availableChangeController,
      );
    });
  }

  /// 链上资产
  Widget _spotAssets() {
    return Obx(() {
      return MSXOnChainAssetWidget(
        onChainAssetList: onChainTradeController.onChainAssetList.value,
        spotAssetList: onChainTradeController.spotAssetList.value,
        onChainDetailModel: onChainTradeController.tokenDetail.value,
        symbolCallback: ({String? symbol, String? chain, String? address}) {
          //点击市场名称切换市场
          MSXOnChainTracker.trackButtonClick(
            'OnChain交易页点击持仓',
            screenName: '交易页面',
            extraData: {
              'symbol': symbol,
              'chain': chain,
              'address': address,
            },
          );
          if (onChainTradeController.symbol == symbol) {
            return;
          }
          onChainTradeController.changeSymbol(
            symbol ?? '',
            chain ?? '',
            address ?? '',
          );
        },
      );
    });
  }

  double _headerHeight = 375;

  Widget getLeftLayout() {
    return Expanded(
        flex: 99,
        child: PreferredSize(
          preferredSize: Size.fromHeight(_headerHeight),
          child: Obx(() {
            return MSXOnChainTradeLeftWidget(
              onRealHeightChange: (height) {
                setState(() {
                  _headerHeight = height;
                });
              },
              assetChangeController: availableChangeController,
              symbolChangeController: widget.symbolChangeController,
              widget.bizType,
              clearInputController: clearInputController,
              orderCreateCallBack: () {
                /// 下单完成
                onChainTradeController.getUserData();
              },
              onChanged: (value) {
                state = value;
                //买入卖出按钮切换变化后需要执行的代码
              },
              orderLayout: spotOrderLayout,
              onChainDetailModel: onChainTradeController.tokenDetail.value,
              stateChangeController: _stateChangeController,
              // orderTypeChangeController: _orderTypeChangeController,
              // continuouslyPlacingOrders: continuouslyPlacingOrders,
              tickersChangeController: tickersChangeController,
              postivePath: '',
              nativePath: '',
            );
          }),
        ));
  }

  Widget getRightLayout() {
    return Expanded(
        flex: 73,
        child: Container(
          padding: EdgeInsets.only(
              left: spotOrderLayout == 'left' ? MSXUIConstants.px_8 : 0,
              right: spotOrderLayout == 'left' ? 0 : MSXUIConstants.px_12),
          child: Obx(() {
            return MSXOnChianTradeRightWidget(
              height: _headerHeight,
              address: onChainTradeController.address,
              chain: onChainTradeController.chain,
              onChainDetailModel: onChainTradeController.tokenDetail.value,
              refreshController: _refreshController,
            );
          }),
        ));
  }

  void _addListen() {
    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      onChainTradeController.getUserData();
    });
  }

  @override
  void initState() {
    MSXOnChainTracker.trackNormalEvent('OnChain交易页初始化');

    super.initState();
    onChainTradeController = Get.put(MSXOnChainTradeController());
    _addListen();
    getSpotOrderLayout();
    // _getOnChainTradeSettings();
    tickersChangeController = MSXTickersChangeController();
    availableChangeController = MSXAvailableChangeController();
    _stateChangeController = MSXStateChangeController();
    eventBus.onSticky<MSXSpotTabSelectEvent>().listen((event) {
      if (widget.bizType == MSXBizType.spot && widget.tabIndex == 0) {
        widget.openSpotDrawer.call(Pair(widget.bizType, widget.tabIndex));
        Scaffold.of(context).openDrawer();
      }
    });
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      logger.e("MSXTradeTabSelectEvent 路由通知 $event");
      MSXBizType? eventBizType;
      if (event.type == MSXKlineMarketType.onChainType) {
        eventBizType = MSXBizType.onChain;
      }
      if (eventBizType == widget.bizType) {
        var symbol = event.symbol;
        var chain = event.chain;
        var address = event.address;
        if (address.isNullOrEmpty) {
          _stateChangeController?.changeSide(event.side);
        } else {
          visibleTask?.cancel();
          visibleTask = null;
          clearInputController.clearInput();
          onChainTradeController.changeSymbol(
              symbol ?? '', chain ?? '', address ?? '');
          _stateChangeController?.changeSide(event.side);
        }
      }
    });
    // _depthPrecisionController = MSXDepthPrecisionController();
    _symbolChangeController = widget.symbolChangeController;
    _symbolChangeController.addListener(() {
      if (widget.symbolChangeController.bizType != MSXBizType.onChain) {
        return;
      }
      if (_symbolChangeController.bizType == widget.bizType) {
        var symbol = _symbolChangeController.symbol ?? '';

        clearInputController.clearInput();
        onChainTradeController.changeSymbol(
            symbol,
            _symbolChangeController.chain ?? '',
            _symbolChangeController.address ?? '');
      }
      Scaffold.of(context).closeDrawer();
    });

    _trackWorker = ever(onChainTradeController.tokenDetail, (value) {
      _trackLoadTime();
    });
    WidgetsBinding.instance.addObserver(this);
    // _tickerRepository = MSXSpotTickerRepository(delegate: this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        tabIndex = _tabController.index;
      });
    });
  }

  Timer? visibleTask;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    MSXOnChainTracker.trackPageView('OnChain交易页生命周期: $event');
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        getSpotOrderLayout();
        if (!isFirst) {
          final tagAddress = onChainTradeController.address;
          //从k线页跳转到行情，会先执行visible
          visibleTask = Timer(const Duration(milliseconds: 50), () {
            if (tagAddress == onChainTradeController.address) {
              onChainTradeController.initSymbol();
            }
          });
        }
        isFirst = false;

        if (MSXUserInfoManager().isLogin()) {
          WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
            ref.read(copyTradeAccountProvider.notifier).state =
                MSXUserInfoManager().userId;
          });
        }
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        onChainTradeController.stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }

    // 风险提示逻辑
    if (event == LifecycleEvent.push ||
        event == LifecycleEvent.visible) {
      if (!Get.isRegistered<MSXOnChainTradeController>()) {
        return;
      }
      onChainTradeController.bRiskTipsShow = true;
      onChainTradeController.updateRiskTipsShowStatus();
    }
  }

  /// 更多点击了
  void moreWidgetOnTap(MSXJCFuturesMoreType moreType) {
    switch (moreType) {
      case MSXJCFuturesMoreType.transfer: //划转
        pushToTransfer(
            to: 'SPOT',
            from: 'ONCHAIN',
            currency: onChainTradeController.symbol);
        break;
      case MSXJCFuturesMoreType.settings: //偏好设置
        context.push(MSXRouterManifest.onChainPreferenceSetting);
        break;
      case MSXJCFuturesMoreType.favorites: //自选
        onChainTradeController.handleFavorite();
        break;
      case MSXJCFuturesMoreType.cancelFavorites: //取消自选
        onChainTradeController.handleFavorite();
        break;
      default:
        break;
    }
  }

  Future _openDrawer() {
    MSXOnChainTracker.trackPageView(
      'OnChain币对选择弹窗',
      isDialog: true,
      extraData: {
        'from': '交易页面',
      },
    );
    return showModalBottomSheet(
      // useSafeArea: true,
      isScrollControlled: true,
      isDismissible: true,
      context: context,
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
              screenName: '交易页面',
              extraData: {
                'symbol': infoItem.symbol ?? '',
                'address': infoItem.contractAddress ?? '',
                'chain': infoItem.chain ?? '',
              },
            );
            widget.symbolChangeController.changeOnChainSymbol(MSXBizType.onChain,
                infoItem.symbol, infoItem.chain, infoItem.contractAddress);
            context.popHybrid();
          },
          fromPageName: 'trade_onchain_sidebar_search',
        );
      },
    );
  }

  /// 代币风险提示tips组件
  Widget _buildRiskTips() {
    if (!Get.isRegistered<MSXOnChainTradeController>()) {
      return const SizedBox.shrink();
    }
    return GetBuilder<MSXOnChainTradeController>(
      id: MSXOnChainTradeController.riskTipsShowId,
      builder: (c) {
        final tokenDetail = c.tokenDetail.value;
        bool bShow = c.bRiskTipsShow;
        return Visibility(
          visible: bShow,
          child: GetBuilder<MSXOnChainTradeController>(
            id: MSXOnChainTradeController.tickerDataUpdate,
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
              return MSXOnChainRiskNoticeManager.getTradePageTips(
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

  @override
  void dispose() {
    MSXOnChainTracker.trackNormalEvent('OnChain交易页销毁');

    super.dispose();
    _trackWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }
}
