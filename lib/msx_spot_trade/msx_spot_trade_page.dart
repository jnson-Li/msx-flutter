import 'dart:ui' as ui;

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_pages/msx_leader/msx_leader_main_page/msx_provider/msx_copy_trade_provider.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_financial_product_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_financial_product_data_service.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_more_dialog.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_drawer_page.dart';
import 'package:msx/msx_notifications/msx_utils/msx_notification_popular_activity_utils.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_clear_input_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_precision_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_start_timer_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_state_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_asset.dart' as trade_asset;
import 'package:msx/msx_spot_trade/msx_spot_trade_call_auction_current_order_widget.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_current_ordering.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_spot_repository.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_trade_current_order_repository.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_coin_tips_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart' as depth_type;
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_margin_loan_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_etf_entrance_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_head_market_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_risk_warning_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_bottom_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_left_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_right_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_trade_financial_tips.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_widget/msx_spot_futures_entrance_widget.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_spot_advance_open_widget.dart';
import 'package:msx/msx_untils/msx_trade_page_banner_utils.dart';
import 'package:msx/msx_widgets/msx_trade_announcement_widget.dart';
import 'package:msx/msx_widgets/msx_trade_banner_widget.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_etf_net_asset_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_margin_trade_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_colors_settings/msx_up_down_colors_settings.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_order_widget_model.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_margin_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_available_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_click_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_order_type_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_tickers_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_track/msx_main_trade_tracker.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_main_tips_warning_widget.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_listing_tip_widget.dart';

/// 现货交易入口类型（按优先级排序）
enum MSX_SpotTradeEntranceType {
  riskWarning, // 风险提示（优先级最高）
  futuresEntrance, // 合约推荐币对入口
  computingPowerEntrance, // ju算力入口
  banner, // 交易页面banner位
  financialTips, // 理财小入口
}

class MSXCopyTradeCurrentOrderController extends ChangeNotifier {
  /// 委托数据
  List<MSXCopyTradePositionWidgetModel>? data;

  /// 跟单订单类型
  MSXCopyTradePositionType orderType;

  MSXCopyTradeCurrentOrderController({required this.orderType});

  /// 更新数据
  updateData(List<MSXCopyTradePositionWidgetModel>? list) {
    data = list;
    notifyListeners();
  }

  updateOrderType(MSXCopyTradePositionType type) {
    orderType = type;
    notifyListeners();
  }

  @override
  void dispose() {
    data = null;
    super.dispose();
  }
}

/// 现货交易页面/杠杆交易页面
class MSXSpotTradePage extends ConsumerStatefulWidget {
  /// 该组件是现货还是杠杆：SPOT:现货，LEVER:杠杆,etf
  final MSXBizType bizType;

  final int tabIndex; //0:现货，1:ETF,2:杠杆

  const MSXSpotTradePage(
      {super.key,
      this.bizType = MSXBizType.spot,
      required this.openSpotDrawer,
      required this.tabIndex,
      required this.symbolChangeController});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  final MSXSymbolChangeController symbolChangeController;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXSpotTradePageState();
}

class MSXSpotTradePageState extends ConsumerState<MSXSpotTradePage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin
    implements
        MSXNetAssetListener,
        MSXTickerListener,
        MSXTradeChangedListener,
        MSXDepthListener,
        MSXMarginTradeChangedListener,
        MSXCopyTradeCurrentOrderListener {
  final _spotTradeRepository = MSXSpotTradeRepository();
  final _homeRepository = MSXHomeRepository();
  final _spotRepository = MSXSpotRepository();
  final _quotaRepository = MSXQuotaRepo();

  late MSXDepthRepository _depthRepository;
  late MSXEtfNetAssetRepository _netAssetRepository;
  late MSXTickerRepository _tickerRepository;

  late final MSXTradeRepository _spotTradeWsRepository =
      MSXSpotTradeWsRepository(bizType: widget.bizType, delegate: this);

  late final MSXMarginRepository _marginRepository =
      MSXMarginTradeRepository(delegate: this, symbol: currentSymbolConfig?.symbol);

  //$1JC$2
  MSXTradeDeductionFeeModel? _tradeDeductionFeeModel;

  MSXUserVipInfoModel? _userVipInfoModel;

  ///维护提示
  MSXMaintenanceTips? _maintenanceTips;

  ///风险提示
  MSXTradeRiskWaringItem? _tradeRiskWaringItem;

  ///当前市场和当前市场的配置
  MSXSpotMarketConfig? currentSymbolConfig;

  ///当前杠杆市场的配置
  MSXLeverMarketConfig? _currentMarginSymbolConfig;

  ///当前市场的24h涨跌幅
  MSXTickerModel? _spotTicker24h;

  ///当前市场最新价的折合价
  String? _convertAmount;

  ///所有市场的可用资产
  Map<String, MSXAvailable>? _asset;

  ///当前委托订单列表-市价单，限价单
  List<MSXSpotOrderInfo>? orderingList;

  ///当前委托订单列表-止盈止损，跟踪委托
  List<MSXSpotOrderInfo>? _profitTrackList;

  ///资产列表
  List<MSXWalletUserBalanceModel?>? spotBalanceList;

  ///当前杠杆市场的资产
  MSXMarginCoinAmountBean? _marginCoinAmountBean;

  ///当前的折合币种(符号)
  String? convertCoin;

  ///当前的折合币种单位：ex:CNY
  String? convertUnit;

  ///当前系统时间
  int? systemTime;

  ///杠杆账户数据
  MSXOverviewLeverAccountModel? _leverAccountModel;

  ///收藏列表
  List<MSXSpotSymbolStar>? _optionList;

  MSXStateChangeController? _stateChangeController;
  MSXOrderTypeChangeController? _orderTypeChangeController;

  final RefreshController _refreshController = RefreshController(initialRefresh: false);

  ///下单类型的key，用于计算下单类型弹窗的位置
  final GlobalKey keyOrderType = GlobalKey();

  int state = 0; //默认为买
  MSXSpotDoOrderModel orderType = MSXSpotDoOrderModel.limit; //默认为限价单

  late TabController _tabController;

  int tabIndex = 0;

  // //是否手动关闭了风险提示，控制高度用的
  // bool movement = false;

  //是否未开盘
  bool isOpened = true;

  //是否是第一个加载市场，或者切换了市场，也属于第一次，
  ///用于初次获取到了市场的最新价后，填充到价格输入框中
  bool isFirstLoadMarket = true;

  //是否隐藏其他交易对
  bool hideOtherSymbol = false;

  ///风险率显示文字
  String? riskTx;

  ///爆仓价
  String? liquidationPrice;

  ///用于更新风险率的key
  final GlobalKey<MSXLoanDialogState> _key = GlobalKey();

  ///当前市场的精度列表
  List<String> depthPrecisionList = [];

  /// 页面上显示的当前精度
  String? currentPrecision;

  /// 深度数据
  List<MSXDepthItemModel>? _askLists;
  List<MSXDepthItemModel>? _bidLists;
  var _acivityList = <MSXNotificationPopularActivityModel>[];
  List<MSXHomeBannerModel> bannerList = [];

  MSXDepthClickController depthClickController = MSXDepthClickController();
  MSXClearInputController clearInputController = MSXClearInputController();
  MSXStartTimerController startTimerController = MSXStartTimerController();

  late MSXSymbolChangeController _symbolChangeController;
  late MSXDepthPrecisionController _depthPrecisionController;

  final _miniKlineController = MSXMiniKlineMarketController();

  bool canClickInputPrice = false;

  ///下单区是在左侧还是右侧
  String? spotOrderLayout;

  ///交易页面展示k线图表
  MSXJCMiniKlinePosition _jcMiniKlinePosition = MSXJCMiniKlinePosition.top;
  bool miniKlineExpand = false;

  ///连续下单
  bool? continuouslyPlacingOrders;

  ///点击深度填入输入框
  bool? depthBringAmount;

  /// 是否是集合竞价中
  bool? isListing;

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  ///nft市场的面值
  List<String>? nominalValueList;

  ///市场的手续费率
  MSXVipModel? _vipModel;

  ///nft的券列表
  List<MSXCouponModel>? couponList;

  ///nft的currency ID
  String? nftCurrencyId;

  final _spotMarketConfigRepository = MSXSpotMarketConfigRepository();
  final _currencyConfigRepository = MSXCurrencyConfigRepository();

  late MSXTickersChangeController tickersChangeController;

  /// 跟单
  final _copyTradeRepository = MSXCopySpotRepository();

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 带单员申请状态
  MSXLeaderApplyState? _leaderApplyState;

  MSXCopyTradeCurrentOrderRepository? _orderRepository;

  List<MSXCopyTradePositionWidgetModel>? _orderData;

  /// 跟单订单类型
  MSXCopyTradePositionType _orderType = MSXCopyTradePositionType.collect;

  late MSXCopyTradeCurrentOrderController _orderController;

  // /// 买入卖出背景图
  // String postivePath = '';
  // String nativePath = '';

  double? _currentTickerSize; //当前市场的步进
  late MSXAvailableChangeController availableChangeController;

  //切换深度的图标path
  String depthPath = '';


  List<MSXETFMarketConfig>? _currentMarketEtf;

  String? _netAsset;
  ScrollController? _scrollController;

  /// 交易页面控制器
  late MSXSpotTradeController spotTradeController;

  // /// 是否是集合竞价中
  // bool get _isListing {
  //   final config = currentSymbolConfig;
  //   final currentTime = systemTime ?? DateTime.now().millisecondsSinceEpoch;
  //   if (config == null) return false;
  //   final listingEndTime = config.listingEndTime ?? 0;
  //   // 计算距离开盘的时间（分钟）
  //   final minutesToOpen = (listingEndTime - currentTime) ~/ (1000 * 60);
  //   return minutesToOpen > 0;
  // }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXMainTradeTracker.trackTradeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'trade_spot',
      );
      _visibleTimestamp = null;
    }
  }

  /// 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null && currentSymbolConfig != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXMainTradeTracker.trackTradeLoadTime(
        pageId: 'trade_spot',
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
    MSXSpotTradePrefs.getClickInputPrice().then((value) {
      canClickInputPrice = value;
    });
  }

  void getSpotOrderLayout() {
    MSXSpotTradePrefs.getSpotOrderLayout().then((value) {
      if (value != spotOrderLayout) {
        setState(() {
          spotOrderLayout = value;
        });
      }
    });
  }

  void getDepthBringAmount() {
    MSXSpotTradePrefs.getDepthBringAmount().then((value) {
      setState(() {
        depthBringAmount = value;
      });
    });
  }

  void getTradePageShowKChart() {


    final value = MSXMMKVUtil.getInt(kTradePageShowKchartPosition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted){
        setState(() => _jcMiniKlinePosition =
            MSXJCMiniKlinePosition.fromInt(value ?? 0) ?? MSXJCMiniKlinePosition.top);
      }
    });
  }

  void getContinuouslyPlacingOrders() {
    MSXSpotTradePrefs.getContinuouslyPlacingOrders().then((value) {
      setState(() {
        continuouslyPlacingOrders = value;
      });
    });
  }

  /// 获取跟单申请状态
  void getCopyTradeApplyStatus() {
    MSXCopyFuturesRepository.getLeaderApplyStatus().then((value) {
      setState(() {
        _leaderApplyState = value;
      });
      _loadCopyTradeOrder();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  ///切换市场调用的方法入口
  void changeSymbol(String symbol, bool forceGetPrecision, {bool isRefresh = false}) {
    hasRecord = false;
    String postSymbol = symbol;
    bool isEtf = widget.tabIndex == 1;
    if (symbol.isEmpty) {
      postSymbol = isEtf ? 'btc3l_usdt' : 'btc_usdt';
    }
    if (forceGetPrecision) {
      isFirstLoadMarket = true;
    }
    _getShowMarketConfig(postSymbol, forceGetPrecision, isRefresh: isRefresh);
    //杠杆市场重置风险率初始显示
    if (widget.bizType == MSXBizType.lever) {
      setState(() {
        riskTx = '--';
        liquidationPrice = "--";
      });
    }
    _miniKlineController.changeMiniKChartSymbol(
        widget.bizType == MSXBizType.lever ? '9' : '1', postSymbol);
  }

  //直接用这个方法引入现货交易的页面组件
  Widget _getBody() {
    bool showRisk = _tradeRiskWaringItem == null ||
        _tradeRiskWaringItem?.tipsType == 1 ||
        _tradeRiskWaringItem?.content.isNullOrEmpty == true;
    // bool showRisk = true;
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: Column(
        children: [
          const MSXCommonDividerLine(),
          MSXTradeAnnouncementWidget(
            announcements: _acivityList,
            onClose: () {
              MSXNotificationPopularActivityUtils().closeAllLetterNotice(1, _acivityList);
              _acivityList = [];
              setState(() {});
            },
            onAnnouncementClickCallback: (announce) {
              MSXNotificationPopularActivityUtils().closeLetterNotice(1, announce);
              _acivityList.remove(announce);
              setState(() {});
            },
          ),
          MSXMainTipsWarningWidget(content: _maintenanceTips?.content),
          MSXSpotHeadMarketWidget(
            symbolConfig: currentSymbolConfig,
            tradeRiskWaringItem: _tradeRiskWaringItem,
            bizType: widget.bizType,
            index: widget.tabIndex,
            ratio: _currentMarginSymbolConfig?.maxLeverage,
            spotTicker24h: _spotTicker24h,
            callback: () {
              bool isOptional =
                  _optionList?.any((element) => element.symbol == currentSymbolConfig?.symbol) ??
                      false;
              showMoreWidget(
                  context: context,
                  coinType: MSXKlineMarketType.spot,
                  isFutures: false,
                  isOptional: isOptional,
                  onTapChanged: (value) {
                    moreWidgetOnTap(value);
                  });
            },
            openSpotDrawer: (value) async {
              // widget.openSpotDrawer(value);
              await _openSpotDrawer();
              getOptionList();
            },
            jcMiniKlinePosition: isOpened ? _jcMiniKlinePosition : MSXJCMiniKlinePosition.none,
            miniKlineExpand: miniKlineExpand,
            onMiniKlineClick: (expand) {
              setState(() {
                miniKlineExpand = expand;
              });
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
                            currentSymbolConfig?.symbol
                                ?.let((self) => changeSymbol(self, false, isRefresh: true));
                            await Future.delayed(const Duration(seconds: 2));
                            _refreshController.refreshCompleted();
                          },
                          child: CustomScrollView(controller: _scrollController, slivers: <Widget>[
                            // 如果不是Sliver家族的Widget，需要使用SliverToBoxAdapter做层包裹
                            SliverToBoxAdapter(
                              child: Column(
                                children: <Widget>[
                                  Visibility(
                                    visible: _jcMiniKlinePosition == MSXJCMiniKlinePosition.top &&
                                        miniKlineExpand &&
                                        isOpened,
                                    child: MSXMiniKlineWidget(
                                      controller: _miniKlineController,
                                      onCrossLinePriceChange: (value) {
                                        if (canClickInputPrice && value != null) {
                                          var price = value.toDecimalString(
                                              scale: currentSymbolConfig?.pricePrecision ?? 16,
                                              minDigits: currentSymbolConfig?.pricePrecision ?? 16,
                                              isNeedGroupSeparator: false);
                                          setLastPriceAmountValue(
                                              price, currentSymbolConfig?.symbol, true);
                                        }
                                      },
                                      marketType: widget.bizType == MSXBizType.lever ? '9' : '1',
                                      // symbol: currentSymbolConfig?.symbol ??
                                      //     (tabIndex == 1
                                      //         ? 'btc3l_usdt'
                                      //         : 'btc_usdt'),
                                      symbol: currentSymbolConfig?.symbol ?? 'btc_usdt',
                                      isOpen: true,
                                      isTop: true,
                                      onMiniKlineClose: () {
                                        setState(() {
                                          miniKlineExpand = false;
                                        });
                                      },
                                    ),
                                  ),
                                  _mainBody(showRisk),
                                  // 优先级入口（在 mainBody 下边）
                                  _buildPriorityEntrance(),
                                  MSXSpotTradeBottomWidget(
                                    tabController: _tabController,
                                    bizType: widget.bizType,
                                    leaderApplyState: _leaderApplyState,
                                    orderingList: orderingList,
                                    profitTrackList: _profitTrackList,
                                    copyTradeOrderData: _orderData,
                                    hideOtherSymbol: hideOtherSymbol,
                                    currentSymbol: currentSymbolConfig?.symbol,
                                  )
                                ],
                              ),
                            ),
                            _bottomWidget(),
                            // 底部让出80导航栏高度，避免滑到底部展示不全
                            SliverToBoxAdapter(child: SizedBox(height: 80)),
                          ]))),
                  Visibility(
                    visible: _jcMiniKlinePosition == MSXJCMiniKlinePosition.bottom && isOpened,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 80),
                      child: MSXMiniKlineWidget(
                        controller: _miniKlineController,
                        onCrossLinePriceChange: (value) {
                          if (canClickInputPrice && value != null) {
                            var price = value.toDecimalString(
                                scale: currentSymbolConfig?.pricePrecision ?? 16,
                                minDigits: currentSymbolConfig?.pricePrecision ?? 16,
                                isNeedGroupSeparator: false);
                            setLastPriceAmountValue(price, currentSymbolConfig?.symbol, true);
                          }
                        },
                        marketType: widget.bizType == MSXBizType.lever ? '9' : '1',
                        // symbol: currentSymbolConfig?.symbol ??
                        //     (tabIndex == 1 ? 'btc3l_usdt' : 'btc_usdt'),
                        symbol: currentSymbolConfig?.symbol ?? 'btc_usdt',
                      ),
                    ),
                  )
                ],
              ),
            ],
          ))
        ],
      ),
    );
  }

  Future _openSpotDrawer() {
    return showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height - 100),
        builder: (context) {
          return MSXSpotDrawer(
            clickSymbolCallback: (value) {
              _symbolChangeController.changeSymbol(
                  MSXSymbolCallbackModel().getBizType(value),
                  MSXSymbolCallbackModel().getSymbol(value),
                  MSXSymbolCallbackModel().getEtf(value));
              context.popHybrid();
            },
          );
        });

    // return Navigator.push(
    //   context,
    //   ModalSheetRoute(
    //     swipeDismissible: true,
    //     barrierDismissible: true,
    //     viewportPadding: const EdgeInsets.only(top: 100),
    //     builder: (context) => Sheet(
    //       scrollConfiguration: const SheetScrollConfiguration(),
    //       decoration: MaterialSheetDecoration(
    //         size: SheetSize.stretch,
    //         borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
    //         color: context.cvColors().bgFirst,
    //       ),
    //       child: MSXSpotDrawer(
    //         clickSymbolCallback: (value) {
    //           _symbolChangeController.changeSymbol(
    //               MSXSymbolCallbackModel().getBizType(value),
    //               MSXSymbolCallbackModel().getSymbol(value),
    //               MSXSymbolCallbackModel().getEtf(value));
    //           context.popHybrid();
    //         },
    //       ),
    //     ),
    //   ),
    // );
  }

  /// 检查是否显示风险提示
  /// 逻辑与 _getBody() 中的 showRisk 保持一致
  bool _shouldShowRiskWarning() {
    // 与 _getBody() 中的 showRisk 计算逻辑一致
    bool showRisk = _tradeRiskWaringItem == null ||
        _tradeRiskWaringItem?.tipsType == 1 ||
        _tradeRiskWaringItem?.content.isNullOrEmpty == true;
    // showRisk = true 表示不显示风险提示，所以返回 !showRisk
    return !showRisk;
  }

  /// 检查是否显示合约推荐币对入口
  bool _shouldShowFuturesEntrance() {
    if (currentSymbolConfig?.symbol == null || currentSymbolConfig!.symbol!.isEmpty) {
      return false;
    }
    return true;
  }

  /// 检查是否显示ju算力入口（白名单）
  bool _shouldShowComputingPowerEntrance() {
    // TODO: 实现白名单检查逻辑
    return false;
  }

  /// 检查是否显示交易页面banner位
  bool _shouldShowBanner() {
    return bannerList.isNotEmpty;
  }

  /// 检查是否显示理财小入口
  Future<bool> _shouldShowFinancialTips() async {
    if (!Get.isRegistered<MSXFinancialProductDataService>()) {
      return false;
    }
    final hideUntil = await MSXSpotTradePrefs.getTradeFinancialTipsHideUntil() ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (hideUntil > now) {
      return false;
    }
    final service = Get.find<MSXFinancialProductDataService>();
    final product = _findMatchedFinancialProduct(service.productList);
    return product != null;
  }

  /// 查找匹配当前币种的理财产品
  MSXFinancialProductModel? _findMatchedFinancialProduct(List<MSXFinancialProductModel>? productList) {
    if (productList == null || productList.isEmpty) return null;
    final symbol = currentSymbolConfig?.baseCurrency?.toUpperCase();
    if (symbol == null) return null;
    return productList.firstWhereOrNull(
      (product) => (product.currencyName ?? '').toUpperCase() == symbol,
    );
  }

  /// 根据优先级返回应该展示的入口类型（只展示一个）
  Future<MSX_SpotTradeEntranceType?> _getPriorityEntrance() async {
    // 优先级1: 风险提示（最高优先级）
    if (_shouldShowRiskWarning()) {
      return MSX_SpotTradeEntranceType.riskWarning;
    }

    // 优先级2: 合约推荐币对入口
    if (_shouldShowFuturesEntrance()) {
      return MSX_SpotTradeEntranceType.futuresEntrance;
    }

    // 优先级3: ju算力入口
    if (_shouldShowComputingPowerEntrance()) {
      return MSX_SpotTradeEntranceType.computingPowerEntrance;
    }

    // 优先级4: 交易页面banner位
    if (_shouldShowBanner()) {
      return MSX_SpotTradeEntranceType.banner;
    }

    // 优先级5: 理财小入口
    if (await _shouldShowFinancialTips()) {
      return MSX_SpotTradeEntranceType.financialTips;
    }

    return null;
  }

  /// 构建优先级入口（按优先级只展示一个）
  Widget _buildPriorityEntrance() {
    return FutureBuilder<MSX_SpotTradeEntranceType?>(
      future: _getPriorityEntrance(),
      builder: (context, snapshot) {
        final entranceType = snapshot.data;

        if (entranceType == null) {
          return const SizedBox.shrink();
        }

        switch (entranceType) {
          case MSX_SpotTradeEntranceType.riskWarning:
            return MSXSpotRiskWarningWidget(
              tradeRiskWaringItem: _tradeRiskWaringItem,
              callback: () {},
            );
          case MSX_SpotTradeEntranceType.futuresEntrance:
            return MSXSpotFuturesEntranceWidget(
              currentSymbolConfig: currentSymbolConfig,
            );
          case MSX_SpotTradeEntranceType.computingPowerEntrance:
            // TODO: 实现算力入口组件
            return const SizedBox.shrink();
          case MSX_SpotTradeEntranceType.banner:
            return Column(
              children: [
                MSXTradeBannerWidget(
                  items: bannerList ?? [],
                  bottomMargin: 0,
                  topMargin: 24,
                  trailingClose: () {
                    MSXTradePageBannerUtils().closeAllBanner(1, bannerList);
                    setState(() {
                      bannerList = [];
                    });
                  },
                  onBannerClick: (banner) {
                    MSXTradePageBannerUtils().closeBanner(1, banner);
                    bannerList.remove(banner);
                    setState(() {});
                  },
                ),
                const SizedBox(height: 16),
              ],
            );
          case MSX_SpotTradeEntranceType.financialTips:
            return MSXTradeFinancialTips(
              currentSymbolConfig: currentSymbolConfig,
            );
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }

  Widget _mainBody(bool showRisk) {
    var etfConfig =
        MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: currentSymbolConfig?.symbol ?? '');
    bool hasEtfMarket = _currentMarketEtf != null && _currentMarketEtf?.isNotEmpty == true;
    return Column(
      children: [
        const SizedBox(
          height: 12,
        ),
        Offstage(
          offstage: isOpened,
          child: MSXSpotAdvanceOpenWidget(
            currentTime: DateTime.now().millisecondsSinceEpoch,
            endTime: currentSymbolConfig?.nextStateTime ?? 0,
            complete: () async {
              _spotMarketConfigRepository.getSpotMarketConfigFromApi().then((value) {
                //刷新所有接口和ws
                currentSymbolConfig?.symbol
                    ?.let((self) => changeSymbol(self, false, isRefresh: true));
                _refreshController.refreshCompleted();
              }).onError((error, stackTrace) {
                opening();
              });
            },
            controller: startTimerController,
          ),
        ),
        Visibility(
            visible: hasEtfMarket,
            child: MSXEtfEntranceWidget(
              currentMarketEtf: _currentMarketEtf,
              symbolChanged: (value) {
                var symbol = MSXSymbolCallbackModel().getSymbol(value);
                MSXSpotTradePrefs.setSpotTradeSymbol(symbol ?? '',
                    bizType: widget.bizType, isEtf: true);
                _symbolChangeController.changeSymbol(MSXSymbolCallbackModel().getBizType(value),
                    symbol, MSXSymbolCallbackModel().getEtf(value));
              },
            )),
        // 币种提示语保持原有位置逻辑
        MSXSpotListingTipWidget(
          currentSymbolConfig: currentSymbolConfig,
          systemTime: systemTime,
        ),
        Padding(
          padding: EdgeInsets.only(
              left: spotOrderLayout == 'left' ? MSXUIConstants.px_16 : MSXUIConstants.px_14,
              right: MSXUIConstants.px_16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: spotOrderLayout == 'left' ? ui.TextDirection.ltr : ui.TextDirection.rtl,
            children: [getLeftLayout(), getRightLayout()],
          ),
        ),
        const SizedBox(height: 16), // 到底部委托 tab 的间距
      ],
    );
  }

  Widget _bottomWidget() {
    // TODO 暂时隐藏当前跟单
    switch (tabIndex) {
      case 0:
        return _currentOrdering();
      // case 1:
      //   if (widget.bizType == MSXBizType.spot) {
      //     if (MSXUserInfoManager().isSubAccount()) {
      //       return _spotAssets();
      //     } else {
      //       return _currentCopyTrade();
      //     }
      //   } else {
      //     return _marginAssets();
      //   }
      case 1:
        return _spotAssets();
      default:
        return const SizedBox();
    }
  }

  /// 当前委托
  Widget _currentOrdering() {
    /// 集合竞价
    if (spotTradeController.isListing.value) {
      return MSXSpotTradeCallAuctionCurrentOrdering(
        listData: orderingList,
        currentSymbolConfig: currentSymbolConfig,
        undoCallback: (value) {
          //撤单
          cancelCallAuctionOrder(value);
        },
      );
    }
    return MSXSpotTradeCurrentOrdering(
      tradeTypeChanged: (value) {
        //刷新列表数据
        getTradeEntrust();
      },
      listData: orderingList,
      profitTrackListData: _profitTrackList,
      currentSymbolConfig: currentSymbolConfig,
      bizType: widget.bizType,
      assets: _asset,
      state: state,
      initCurrentMarketPrice: _spotTicker24h?.close,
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
        if (widget.tabIndex == 1) {
          if (etfConfig != null) {
            if (value != currentSymbolConfig?.symbol) {
              value?.let((self) {
                setState(() {
                  _askLists = [];
                  _bidLists = [];
                });
                changeSymbol(self, true);
              });
            }
          } else {
            pushToSpotTrade(symbol: value);
          }
        } else {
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
        }
      },
      availableChangeController: availableChangeController,
      submitCallback: (Map<String, String?> value) {
        _spotTradeRepository.modifyOrder(mapValue: value).then((value) {
          XCMToast.success(context.l10n().jc_operation_successful);
          context.popHybrid();
        });
      },
    );
  }

  /// 现货资产
  Widget _spotAssets() {
    return trade_asset.MSXSpotTradeAsset(
      spotBalanceList: spotBalanceList,
      convertCoin: convertCoin,
      currentSymbolConfig: currentSymbolConfig,
    );
  }

  double _headerHeight = 375;

  Widget getLeftLayout() {
    return Expanded(
        flex: 99,
        child: PreferredSize(
          preferredSize: Size.fromHeight(_headerHeight),
          child: MSXSpotTradeLeftWidget(
            onRealHeightChange: (height) {
              setState(() {
                _headerHeight = height;
              });
            },
            assetChangeController: availableChangeController,
            symbolChangeController: widget.symbolChangeController,
            currentTickerSize: _currentTickerSize,
            widget.bizType,
            nominalValueList: nominalValueList,
            couponList: couponList,
            keyOrderType: keyOrderType,
            depthClickController: depthClickController,
            clearInputController: clearInputController,
            // isOpen: isOpened,
            onChanged: (value) {
              //买入卖出按钮切换变化后需要执行的代码
              setState(() {
                state = value;
              });
            },
            orderTypeOnChanged: (value) {
              setState(() {
                orderType = value;
              });
            },
            doOrderComplete: () {
              if (spotTradeController.isListing.value) {
                getTradeEntrust();
              }
            },
            spotTicker24h: _spotTicker24h,
            convertUnit: convertUnit,
            assets: _asset,
            orderLayout: spotOrderLayout,
            currentSymbolConfig: currentSymbolConfig,
            precisionErrorBack: () {
              changeSymbol(
                  // currentSymbolConfig?.symbol ??
                  //     (tabIndex == 1 ? 'btc3l_usdt' : 'btc_usdt'),
                  currentSymbolConfig?.symbol ?? 'btc_usdt',
                  true,
                  isRefresh: true);
            },
            stateChangeController: _stateChangeController,
            orderTypeChangeController: _orderTypeChangeController,
            continuouslyPlacingOrders: continuouslyPlacingOrders,
            nftCurrencyId: nftCurrencyId,
            tickersChangeController: tickersChangeController,
            tradeDeductionFeeModel: _tradeDeductionFeeModel,
            vipModel: _vipModel,
            userVipInfoModel: _userVipInfoModel,
          ),
        ));
  }

  void _doSetAmount(depth_type.MSXDepthType depthType, MSXDepthItemModel? depthItemModel) {
    var amount = depthItemModel?.totalAmount;
    // switch (depthType) {
    //   case depth_type.MSXDepthType.countBase:
    //   case depth_type.MSXDepthType.accumulateBase:
    //     amount = depthItemModel?.totalAmount;
    //     break;
    //   case depth_type.MSXDepthType.countQuote:
    //   case depth_type.MSXDepthType.accumulateQuote:
    //     var amountDecimal = Decimal.parse(
    //             depthItemModel?.totalAmountInQuote?.doubleSubmit() ?? '0') /
    //         Decimal.parse(depthItemModel?.price ?? '0');
    //     amount = amountDecimal.toDouble().toString();
    //     break;
    // }
    setLastPriceOfAmountValue(amount?.removeGroupingSeparator(), currentSymbolConfig?.symbol);
  }

  Widget getRightLayout() {
    return Expanded(
        flex: 73,
        child: Container(
          padding: EdgeInsets.only(
              left: spotOrderLayout == 'left' ? MSXUIConstants.px_8 : 0,
              right: spotOrderLayout == 'left' ? 0 : MSXUIConstants.px_8),
          child: MSXSpotTradeRightWidget(
            // width: width,
            height: _headerHeight,
            spotTicker24h: _spotTicker24h,
            // coinList: coinList,
            currentSymbolConfig: currentSymbolConfig,
            convertAmount: _convertAmount,
            convertCoin: convertCoin,
            depthPrecisionList: depthPrecisionList,
            depthPrecisionController: _depthPrecisionController,
            askLists: _askLists,
            bidLists: _bidLists,
            // isOpen: isOpened,
            // orderType: orderType,
            systemTime: systemTime,
            // controller: startTimerController,
            priceClickCallback: (value) {
              setLastPriceAmountValue(value.second?.price?.removeGroupingSeparator(),
                  currentSymbolConfig?.symbol, true);
              if (depthBringAmount == true) {
                _doSetAmount(value.first, value.second);
              }
            },
            lastPriceOnclick: (value) {
              setLastPriceAmountValue(value, currentSymbolConfig?.symbol, true);

              setLastPriceOfAmountValue('0', currentSymbolConfig?.symbol);
            },
            precisionCallback: (value) {
              currentPrecision = value;
              _depthRepository.changeDepthStep(value);
            },
            depthPath: depthPath,
          ),
        ));
  }

  bool runEvent = false;

  void _addListen() {
    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 用户登录
      } else {
        // 用户退出登录
        spotBalanceList = null;
        _asset = null;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _initFinancialProductData();
    spotTradeController = Get.put(MSXSpotTradeController());
    _addListen();
    // getMarketConfigList();
    _getIsOpenJCFee();
    _getUserVipInfo();
    getSpotOrderLayout();
    getDepthBringAmount();
    getTradePageShowKChart();
    getContinuouslyPlacingOrders();
    _getSPMarket();
    _scrollController = ScrollController();
    tickersChangeController = MSXTickersChangeController();
    availableChangeController = MSXAvailableChangeController();
    _stateChangeController = MSXStateChangeController();
    _orderTypeChangeController = MSXOrderTypeChangeController();
    getCanClickInputPrice();
    _depthRepository = MSXSpotDepthRepository(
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
    eventBus.onSticky<MSXSpotTabSelectEvent>().listen((event) {
      if (widget.bizType == MSXBizType.spot && widget.tabIndex == 0) {
        widget.openSpotDrawer.call(Pair(widget.bizType, widget.tabIndex));
        Scaffold.of(context).openDrawer();
      }
    });
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      // logger.e("MSXTradeTabSelectEvent 路由通知 $event");
      var etfConfig = MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: event.symbol ?? '');
      if ((etfConfig != null && widget.tabIndex == 0) ||
          (etfConfig == null && widget.tabIndex == 1)) {
        return;
      }

      if (event.tabIndex != null) {
        _tabController.animateTo(event.tabIndex!);
      }
      MSXBizType? eventBizType;
      if (event.type == MSXKlineMarketType.spot) {
        eventBizType = MSXBizType.spot;
      } else if (event.type == MSXKlineMarketType.margin) {
        eventBizType = MSXBizType.lever;
      }
      if (eventBizType == widget.bizType) {
        runEvent = true;
        var symbol = event.symbol;
        bool isEtf = etfConfig != null;
        if (symbol == null || symbol.isEmpty || symbol == "") {
          MSXSpotTradePrefs.getSpotTradeSymbol(bizType: eventBizType, isEtf: isEtf).then((value) {
            if (value == null || value.isEmpty || value == "") {
              symbol = isEtf ? 'btc3l_usdt' : "btc_usdt";
            } else {
              symbol = value;
            }
            changeSymbol(symbol!, true);
            _stateChangeController?.changeSide(event.side);
          });
        } else {
          MSXSpotTradePrefs.setSpotTradeSymbol(symbol, bizType: eventBizType, isEtf: isEtf);
          changeSymbol(symbol, true);
          _stateChangeController?.changeSide(event.side);
        }
      }
    });
    _depthPrecisionController = MSXDepthPrecisionController();
    _symbolChangeController = widget.symbolChangeController;
    _symbolChangeController.addListener(() {
      if (_symbolChangeController.bizType == MSXBizType.onChain) {
        return;
      }
      bool isEtf = _symbolChangeController.isEtf == true;
      bool canIn = isEtf ? widget.tabIndex == 1 : widget.tabIndex != 1;
      if (_symbolChangeController.bizType == widget.bizType && canIn) {
        // var symbol = _symbolChangeController.symbol ??
        //     (isEtf ? 'btc3l_usdt' : 'btc_usdt');
        var symbol = _symbolChangeController.symbol ?? 'btc_usdt';
        MSXSpotTradePrefs.setSpotTradeSymbol(symbol,
            bizType: _symbolChangeController.bizType, isEtf: isEtf);
        clearInputController.clearInput();
        setState(() {
          _askLists = [];
          _bidLists = [];
          _spotTicker24h = null;
          _convertAmount = null;
        });
        changeSymbol(symbol, true);
      }
      Scaffold.of(context).closeDrawer();
    });
    WidgetsBinding.instance.addObserver(this);
    _netAssetRepository = MSXEtfNetAssetRepository(delegate: this);
    _tickerRepository = MSXSpotTickerRepository(delegate: this);
    // _tabController = TabController(
    //     length: widget.bizType == MSXBizType.spot ? 3 : 2, vsync: this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        tabIndex = _tabController.index;
      });
    });
    _getMainTipsData();
    getOptionList();
    getConvertCoin();

    _orderController = MSXCopyTradeCurrentOrderController(orderType: _orderType);
    _refreshCopyTradeData();
  }

  void _initFinancialProductData() {
    try {
      if (!Get.isRegistered<MSXFinancialProductDataService>()) {
        Get.put<MSXFinancialProductDataService>(MSXFinancialProductDataService(), permanent: true);
      }
      Get.find<MSXFinancialProductDataService>().getProductList();
    } catch (e) {
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:


        final value = MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,defaultValue: "")!;
        setState(() {
          if (value.toBool() || value.isEmpty) {
            depthPath = MsximageAsset.assetSvgMsxSpotBuySellLittleIcon;
          } else {
            depthPath = MsximageAsset.assetSvgMsxSpotSellBuyLittleIcon;
          }
        });
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        _getIsOpenJCFee();
        _getUserVipInfo();
        getSpotOrderLayout();
        getTradePageShowKChart();
        getContinuouslyPlacingOrders();
        getDepthBringAmount();
        _getPopularActivitys();
        _getBannerList();
        Future.value().then((value) {
          if (!runEvent) {
            currentSymbolConfig?.symbol?.let((self) => changeSymbol(self, false));
            getOptionList();
            getCanClickInputPrice();
            getConvertCoin();
          }
        });


        final value = MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,defaultValue: "")!;
        setState(() {
          if (value.toBool() || value.isEmpty) {
            depthPath = MsximageAsset.assetSvgMsxSpotBuySellLittleIcon;
          } else {
            depthPath = MsximageAsset.assetSvgMsxSpotSellBuyLittleIcon;
          }
        });

        _refreshCopyTradeData();
        if (MSXUserInfoManager().isLogin()) {
          _getProfileInfo();
          WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
            ref.read(copyTradeAccountProvider.notifier).state = MSXUserInfoManager().userId;
          });
        }
        MSXEventsTrackUtil.track(eventCoinTradeDetaiPageView, properties: {
          'tradepair_name': currentSymbolConfig?.symbol,
        });
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        _stopWsFollow();
        // spotTradeController.dispose();
        if (MSXUserInfoManager().isLogin()) {
          _orderRepository?.stopCurrentOrderObserve();
        }
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _getIsOpenJCFee() {
    _spotTradeRepository.getTradeDeductionFee().then((value) {
      setState(() {
        _tradeDeductionFeeModel = value;
      });
    });
  }

  void _getUserVipInfo() {
    _spotTradeRepository.getUserVipInfo().then((value) {
      setState(() {
        _userVipInfoModel = value;
      });
    });
  }

  //nft市场获取一下vip列表
  void getVipList() {
    _spotTradeRepository.getVipList(symbol: currentSymbolConfig?.symbol).then((value) {
      setState(() {
        _vipModel = value;
      });
    });
  }

  //获取系统时间，判断是否开盘
  void opening() {
    _spotRepository.time().then((value) {
      setState(() {
        value?.let((self) {
          systemTime = self;
          startTimerController.start();
        });
      });
      int? nextStateTime = currentSymbolConfig?.nextStateTime ?? 0;
      bool isReadyOnLine = currentSymbolConfig?.state == MSXSpotMarketState.offline &&
          currentSymbolConfig?.nextState == MSXSpotMarketState.online;
      int currentTime = value ?? DateTime.now().millisecond;
      if (isReadyOnLine && nextStateTime > currentTime) {
        setState(() {
          isOpened = false;
        });
      } else {
        setState(() {
          isOpened = true;
        });
      }
    }).onError((error, stackTrace) {
      setState(() {
        isOpened = true;
      });
    });
  }

  ///切换市场后 or 获取到市场之后，请求的接口集合
  void _getCurrentInterface(bool forceGetPrecision) {
    //计算当前市场的精度列表
    _getPrecisionList(forceGetPrecision);

    if (widget.bizType == MSXBizType.lever) {
      _marginRepository.symbol = currentSymbolConfig?.symbol;
    }

    //当前市场的风险提示
    _getTradeRiskWaringItem();
    //当前市场的24h ticker的接口请求和订阅
    //资产 balance的接口请求和订阅

    spotTradeController.startPreOrderTickerPriceTimer();
    _depthRepository.startDepthFollow(
        symbol: currentSymbolConfig?.symbol ?? 'btc_usdt',
        limit: 1000,
        isCallAuction: spotTradeController.isListing.value);
    _startWsFollow();

    //获取当前委托列表
    getTradeEntrust();
    //资产列表
    getAssetList();
    //获取杠杆账户数据
    getLeverAccount();

    if (widget.bizType == MSXBizType.spot) {
      _getEtfMarketConfig();
    }
  }

  //计算当前市场的精度列表
  void _getPrecisionList(bool forceGetPrecision) {
    //是否强制获取初始精度
    var depthMergePrecision = currentSymbolConfig?.depthMergePrecision ?? 8;
    var pricePrecision = currentSymbolConfig?.pricePrecision ?? 4;
    var list = <String>[];
    for (int i = 0; i < depthMergePrecision; i++) {
      var result = (Decimal.parse('1') /
              Decimal.parse('10').pow(pricePrecision).toDecimal() *
              Decimal.parse('10').pow(i))
          .toDecimal();
      list.add(result.toDouble().toDecimalString()!);
      // .replaceAll(RegExp(r"([.]*0)(?!.*\d)"), ""));
    }
    setState(() {
      depthPrecisionList = list;
      if (currentPrecision == null || forceGetPrecision) {
        currentPrecision = depthPrecisionList[0];
        _depthPrecisionController.setCurrentPrecision(currentPrecision);
        currentPrecision?.let((self) {
          _depthRepository.changeDepthStep(self);
        });
      }
    });
  }

  void _startWsFollow() {
    //24h行情订阅
    currentSymbolConfig?.symbol?.let(((self) {
      _tickerRepository.startTickerFollow(symbol: self);
      if (MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: self) != null) {
        _netAssetRepository.startNetAssetFollow(symbol: self);
      }
    }));
    if (MSXUserInfoManager().isLogin()) {
      _spotTradeWsRepository.startAssetFollow();
      _spotTradeWsRepository.startOrderFollow();
    } else {
      setState(() {
        _asset = null;
      });
    }
  }

  // 停止订阅
  void _stopWsFollow() {
    _netAssetRepository.stopNetAssetFollow();
    _tickerRepository.stopTickerFollow();
    _depthRepository.stopDepthFollow();
    if (MSXUserInfoManager().isLogin()) {
      _spotTradeWsRepository.stopAssetFollow();
      _spotTradeWsRepository.stopOrderFollow();

      if (widget.bizType == MSXBizType.lever) {
        _marginRepository.stopFollow();
      }
    }
  }

  //从sp中获取用户上次存储的市场
  void _getSPMarket() {
    bool isEtf = widget.tabIndex == 1;
    MSXSpotTradePrefs.getSpotTradeSymbol(bizType: widget.bizType, isEtf: isEtf).then((value) {
      changeSymbol(value ?? (isEtf ? 'btc3l_usdt' : 'btc_usdt'), true);
    });
  }

  /// 获取热门活动
  void _getPopularActivitys() {
    MSXNotificationPopularActivityUtils().getPopularActivity(pushPage: 1).then((value) {
      if (value.isNotEmpty) {
        _acivityList = value;
        setState(() {});
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取banner
  void _getBannerList() {
    MSXTradePageBannerUtils().getBannerList(1).then((value) {
      bannerList = value ?? [];
      setState(() {});
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  //获取当前显示的市场配置
  void _getShowMarketConfig(String symbol, bool forceGetPrecision, {bool isRefresh = false}) {
    MSXSpotMarketConfig? symbolBean;
    symbolBean = _spotMarketConfigRepository.getSpotMarketConfig(symbol: symbol);
    if (symbolBean?.state == MSXSpotMarketState.delisted ||
        symbolBean?.displayLevel == MSXSpotMarketDisplayLevel.none) {
      bool isEtf = widget.tabIndex == 1;
      symbolBean = _spotMarketConfigRepository.getSpotMarketConfig(
          symbol: isEtf ? 'btc3l_usdt' : "btc_usdt");
    }
    if (symbolBean != null && isRefresh == false) {
      setState(() {
        _currentTickerSize = _spotMarketConfigRepository.getTickerSize(symbol: symbol);
        currentSymbolConfig = symbolBean;
        spotTradeController.currentSymbolConfig.value = symbolBean;
        spotTradeController.isListing.value = (currentSymbolConfig?.isListing == 1);
        if (spotTradeController.isListing.value) {
          orderType = MSXSpotDoOrderModel.limit;
        }
        // spotTradeController.startPreOrderTickerPriceTimer();
        getSymbolTicker();
      });
      showTipPopup(symbol);
      //用来获取面值
      getVipList();
      if (widget.bizType == MSXBizType.spot) {
        getSpotCoinList();
        opening();
        _getCurrentInterface(forceGetPrecision);
      } else {
        MSXLeverMarketConfig? leverConfig =
            MSXLeverMarketConfigRepository().getLeverMarketConfig(symbol: symbol);
        if (leverConfig != null) {
          setState(() {
            _currentMarginSymbolConfig = leverConfig;
          });
          opening();
          _getCurrentInterface(forceGetPrecision);
        } else {
          MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi().then((value2) {
            setState(() {
              _currentMarginSymbolConfig = value2
                  .firstOrNullWhere((element) => element.symbol == currentSymbolConfig?.symbol);
            });
            opening();
            _getCurrentInterface(forceGetPrecision);
          }).onError((error, stackTrace) {
            XCMToast.error("Please upgrade your app.");
          });
        }
      }
      runEvent = false;
    } else {
      _spotMarketConfigRepository.getSpotMarketConfigFromApi().then((value) {
        var symbolBean = value.firstOrNullWhere((element) => element.symbol == symbol);
        symbolBean ??= value.firstOrNullWhere(
            (element) => element.symbol == (tabIndex == 1 ? 'btc3l_usdt' : 'btc_usdt'));
        if (symbolBean?.state == MSXSpotMarketState.delisted ||
            symbolBean?.displayLevel == MSXSpotMarketDisplayLevel.none) {
          symbolBean = _spotMarketConfigRepository.getSpotMarketConfig(
              symbol: tabIndex == 1 ? 'btc3l_usdt' : 'btc_usdt');
        }
        setState(() {
          _currentTickerSize = _spotMarketConfigRepository.getTickerSize(symbol: symbol);
          currentSymbolConfig = symbolBean;
          spotTradeController.currentSymbolConfig.value = symbolBean;
          spotTradeController.isListing.value = (currentSymbolConfig?.isListing == 1);
          if (spotTradeController.isListing.value) {
            orderType = MSXSpotDoOrderModel.limit;
          }
        });
        spotTradeController.startPreOrderTickerPriceTimer();
        showTipPopup(symbol);
        //用来获取面值
        getVipList();
        if (widget.bizType == MSXBizType.spot) {
          getSpotCoinList();
          opening();
          _getCurrentInterface(forceGetPrecision);
        } else {
          MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi().then((value2) {
            setState(() {
              _currentMarginSymbolConfig = value2
                  .firstOrNullWhere((element) => element.symbol == currentSymbolConfig?.symbol);
            });

            opening();
            _getCurrentInterface(forceGetPrecision);
          });
        }
        runEvent = false;
      });
    }
    _trackLoadTime();
  }

  //auscm,xfr市场需要弹出提示
  void showTipPopup(String symbol) {
    if (symbol.contains('auscm')) {


      final value = MSXSpotTradePrefs.getAuscmTodayNotShow();
      if (value == true) {
        //不展示
        var currentTime = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final value2 = MSXSpotTradePrefs.getAuscmShowTime();
        if (currentTime != value2) {
          MSXSpotTradePrefs.setAuscmTodayNotShow(false);
          showTips('auscm');
        }
      } else {
        showTips('auscm');
      }

    }
    if (symbol.contains('xfr')) {
      //xfr
      final value = MSXSpotTradePrefs.getXfrTodayNotShow();
      if (value == true) {
        //不展示
        var currentTime = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final value2 = MSXSpotTradePrefs.getXfrShowTime();
        if (currentTime != value2) {
          MSXSpotTradePrefs.setXfrTodayNotShow(false);
          showTips('xfr');
        }
      } else {
        showTips('xfr');
      }
    }
  }

  void showTips(String coin) {
    showCoinTips(context, coin);
  }

  //获取收藏列表
  void getOptionList() {
    _quotaRepository.obtainOptionalList().then((value) {
      setState(() {
        _optionList = value;
      });
    });
  }

  //加入收藏/取消收藏, type:0 -> 存储 ; 1 -> 移除
  void setOption({required int type}) {
    _quotaRepository.changeOptional(currentSymbolConfig?.symbol ?? '', type: type).then((value) {
      if (type == 0) {
        XCMToast.success(context.l10n().collect_success);
      } else {
        XCMToast.success(context.l10n().cancel_collect_success);
      }
      eventBus.fire(MSXCollectEvent(page: 'spotList'));
      getOptionList();
    }).onError((error, stackTrace) {
      logger.e('$error');
    });
  }

  //获取维护提示的接口数据
  void _getMainTipsData() {
    _spotTradeRepository.getMaintainTips(widget.bizType == MSXBizType.spot ? 1 : 2).then((value) {
      setState(() {
        _maintenanceTips = value;
      });
    }).onError((error, stackTrace) {
      setState(() {});
    });
  }

  //获取风险提示的接口数据 --切换市场后需要重新调用此方法
  void _getTradeRiskWaringItem() {
    if (widget.bizType == MSXBizType.lever || currentSymbolConfig?.symbol == null) {
      return;
    }
    _spotTradeRepository.getTradeRiskWaringMsg().then((value) {
      if (value?.isNotEmpty == true) {
        _tradeRiskWaringItem =
            value?.firstOrNullWhere((element) => element.marketId == currentSymbolConfig?.id);
      } else {
        _tradeRiskWaringItem = null;
      }
    }).onError((error, stackTrace) {});
  }

  //撤单
  void cancelOrder(Pair<MSXSpotDoOrderModel, String?> value) {
    MSXUserBehaviorTracker().trackButtonClick('spot_cancel_order', screenName: 'spotTradeMain');
    MSXLoading.show();
    _spotTradeRepository.cancelOrder(value, bizType: widget.bizType).then((value) {
      XCMToast.success(context.l10n().spot_order_canceled); //订单已撤销
      MSXLoading.dismiss();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 撤销集合竞价订单
  void cancelCallAuctionOrder(Pair<MSXSpotDoOrderModel, String?> value) {
    MSXUserBehaviorTracker().trackButtonClick('spot_cancel_order', screenName: 'spotTradeMain');
    MSXLoading.show();
    _spotTradeRepository.cancelCallAuctionOrder(value).then((value) {
      if (mounted) {
        XCMToast.success(context.l10n().spot_order_canceled); //订单已撤销
      }
      MSXLoading.dismiss();

      /// 获取当前委托
      getTradeEntrust();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  //撤销全部委托单
  void cancelAllOrder(bool isAllSymbol) {
    FocusScope.of(context).unfocus();

    MSXUserBehaviorTracker().trackButtonClick('spot_cancel_all', screenName: 'spotTradeMain');
    showBasicDialog(
        context: context,
        title: context.l10n().spot_cancel_all,
        content: context.l10n().spot_cancel_all_ordering_tip,
        negativeText: context.l10n().no,
        positiveText: context.l10n().yes,
        iconWidget: SvgPicture.asset(
          width: 44,
          height: 44,
          context.assetNoDark(MsximageAsset.assetSvgMsxQuotaCancelAllOrderIcon),
        ),
        positiveOnPressed: () {
          MSXLoading.show();
          Navigator.of(context).pop();
          _spotTradeRepository
              .cancelAllOrder(isAllSymbol ? null : currentSymbolConfig?.symbol, widget.bizType)
              .then((value) {
            XCMToast.success(context.l10n().spot_all_order_cancel); //全部订单已撤销
            MSXLoading.dismiss();
          }).onError((error, stackTrace) {
            MSXLoading.dismiss();
          });
        });
  }

  //当前委托单查询
  void getTradeEntrust() {
    if (MSXUserInfoManager().isLogin()) {
      //集合竞价
      if (spotTradeController.isListing.value) {
        _spotTradeRepository.getPreOrderTradeEntrust().then((value) {
          setState(() {
            orderingList = value;
          });
        }).onError((error, stackTrace) {
          setState(() {
            orderingList = null;
            _profitTrackList = null;
          });
        });
        return;
      }

      _spotTradeRepository.getTradeEntrust(bizType: widget.bizType).then((value) {
        setState(() {
          orderingList = value;
        });
      }).onError((error, stackTrace) {});
      //止盈止损单，跟踪委托单查询
      _spotTradeRepository.getEntrustOrderProfitTrack(bizType: widget.bizType).then((value) {
        setState(() {
          _profitTrackList = value;
        });
      }).onError((error, stackTrace) {});
    } else {
      setState(() {
        orderingList = null;
        _profitTrackList = null;
      });
    }
  }

  //获取当前的折合币种符号
  void getConvertCoin() {
    _spotTradeRepository.getConvertCoinUnit().then((value) {
      setState(() {
        convertCoin = value.second;
        convertUnit = value.first;
      });
    }).onError((error, stackTrace) {});
  }

  //获取资产列表
  void getAssetList() {
    if (MSXUserInfoManager().isLogin()) {
      if (widget.bizType == MSXBizType.spot) {
        getSpotAssetList();
      } else {
        getLeverAssetList();
      }
    } else {
      setState(() {
        spotBalanceList = null;
        couponList = null;
        _marginCoinAmountBean = null;
      });
    }
  }

  //杠杆获取杠杆账户数据
  void getLeverAccount() {
    if (widget.bizType != MSXBizType.lever || !MSXUserInfoManager().isLogin()) {
      return;
    }
    _spotTradeRepository
        .getLeverAccount(_currentMarginSymbolConfig, currentSymbolConfig?.symbol)
        .then((value) {
      setState(() {
        _leverAccountModel = value;
      });
      if (value?.buyCoin?.hasLoanAmount != '0' || value?.sellCoin?.hasLoanAmount != '0') {
        _marginRepository.startFollow();
      }
    }).onError((error, stackTrace) {});
    getLeverAssetList();
  }

  //现货币种资产列表获取
  void getSpotAssetList() {
    _spotTradeRepository.spotAssetList(currentSymbolConfig).then((value) {
      setState(() {
        spotBalanceList = value;
      });
    }).onError((error, stackTrace) {});
  }

  //获取当前市场是否有对应的ETF市场
  void _getEtfMarketConfig() {
    _homeRepository.etfList(baseCurrency: currentSymbolConfig?.baseCurrency).then((value) {
      List<MSXETFMarketConfig>? list;
      if (value != null) {
        if (value is List) {
          list = value.map((e) => MSXETFMarketConfig.fromJson(e)).toList();
        }
      }
      setState(() {
        _currentMarketEtf = list;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _currentMarketEtf = null;
      });
    });
  }

  //杠杆币种资产列表获取
  void getLeverAssetList() {
    _spotTradeRepository.getMarginCoinAmount(currentSymbolConfig?.symbol).then((value) {
      setState(() {
        _marginCoinAmountBean = value;
        setRiskTv();

        /// 修改爆仓价
        if (_marginCoinAmountBean != null) {
          String price = _marginRepository.computeLeverageStopOutPrice(
              _currentMarginSymbolConfig?.liquidationRate ?? "0",
              _marginCoinAmountBean!,
              currentSymbolConfig?.pricePrecision);
          setState(() {
            liquidationPrice = price;
          });
          _key.currentState?.updateRisk(riskTx, liquidationPrice);
        }
      });
    }).onError((error, stackTrace) {});
  }

  /// 更多点击了
  void moreWidgetOnTap(MSXJCFuturesMoreType moreType) {
    switch (moreType) {
      case MSXJCFuturesMoreType.recharge: //充值
        pushToDeposit(
            coin: state == 0
                ? currentSymbolConfig?.quoteCurrency
                : currentSymbolConfig?.baseCurrency);
        break;
      case MSXJCFuturesMoreType.transfer: //划转
        pushToTransfer(
            to: 'SPOT',
            from: 'FINANCE',
            currency: state == 0
                ? currentSymbolConfig?.quoteCurrency
                : currentSymbolConfig?.baseCurrency);
        break;
      case MSXJCFuturesMoreType.settings: //偏好设置
        context.push('${MSXRouterManifest.spotPreferenceSetting}?bizType=${widget.bizType.value}');
        break;
      case MSXJCFuturesMoreType.tradeFee: //交易费率
        pushToWebView(url: MSXAppInfoManager().getBaseH5("rate"), title: context.l10n().jc_trade_fee);
        break;
      case MSXJCFuturesMoreType.tradingTutorial: //交易教程
        final lang = MSXAppInfoManager().appInfo?.lang ?? "en";
        String zendeskLan = MSXLanguageUtils.getZendeskLanguageCode(lang);
        pushToWebView(
            url:
                'https://jcwork.zendesk.com/hc/$zendeskLan/sections/10528207856793-%E7%8E%B0%E8%B4%A7%E4%BA%A4%E6%98%93%E6%95%99%E7%A8%8B');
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
    WidgetsBinding.instance.removeObserver(this);
  }

  var hasRecord = false; //是否记录过
  @override
  void didReceiveTickerData(MSXTickerModel data) {
    if (data.symbol == currentSymbolConfig?.symbol) {
      data.close?.let((self) {
        //埋点
        if (currentSymbolConfig != null && !hasRecord) {
          FirebaseAnalyticsUtil.logViewItem(
              currency: currentSymbolConfig?.quoteCurrency ?? "",
              price: self,
              itemsName: currentSymbolConfig?.symbol ?? "");
          hasRecord = true;
        }

        var newPrice = double.tryParse(self);
        _miniKlineController.updateNewPrice(newPrice);
        tickersChangeController.updateNewPrice(self);
      });
      setState(() {
        _spotTicker24h = data;
        _convertAmount = _spotTradeRepository.coinConvertAmount(
            currentSymbolConfig?.quoteCurrency, _spotTicker24h?.close);
      });
    }
    if (isFirstLoadMarket) {
      setLastPriceAmountValue(_spotTicker24h?.close, _spotTicker24h?.symbol, false);
      isFirstLoadMarket = false;
    }
    if (MSXUserInfoManager().isLogin() && widget.bizType == MSXBizType.lever) {
      setRiskTv();
      if (_marginCoinAmountBean != null) {
        String price = _marginRepository.computeLeverageStopOutPrice(
            _currentMarginSymbolConfig?.liquidationRate ?? "0",
            _marginCoinAmountBean!,
            currentSymbolConfig?.pricePrecision);
        setState(() {
          liquidationPrice = price;
        });
        _key.currentState?.updateRisk(riskTx, liquidationPrice);
      }
    }
  }

  //K线处理
  void getSymbolTicker() {
    MSXSpotRepository().symbolTicker(symbol: currentSymbolConfig?.symbol ?? '').then((value) {
      setState(() {
        _spotTicker24h = value;
        _convertAmount = _spotTradeRepository.coinConvertAmount(
            currentSymbolConfig?.quoteCurrency, _spotTicker24h?.close);
      });
    });
  }

  @override
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance) {
    if (spotBalance.bizType == widget.bizType) {
      setState(() {
        if (widget.bizType == MSXBizType.spot) {
          _asset?[spotBalance.currency ?? ''] = MSXAvailable(
            quotaCurrency: spotBalance.currency,
            quoteAvailable: spotBalance.available.toString(),
            baseCurrency: spotBalance.currency,
            baseAvailable: spotBalance.available.toString(),
          );
        }
        if (widget.bizType == MSXBizType.lever) {
          var beforeAsset = _asset?[spotBalance.symbol ?? ''];
          if (spotBalance.currency == beforeAsset?.baseCurrency) {
            beforeAsset?.baseAvailable = spotBalance.available?.toString();
          }
          if (spotBalance.currency == beforeAsset?.quotaCurrency) {
            beforeAsset?.quoteAvailable = spotBalance.available?.toString();
          }
          beforeAsset?.let((self) => _asset?[spotBalance.symbol ?? ''] = self);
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
      if (widget.bizType == MSXBizType.lever) {
        getLeverAccount();
      }
    }
  }

  @override
  void didReceiveTradeOrderChanged(List<MSXSpotOrderInfo>? list, List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data, MSXBizType? bizType) {
    /// 如果是集合竞价,不处理
    if (spotTradeController.isListing.value) {
      return;
    }

    if (bizType == widget.bizType) {
      if (list != null) {
        setState(() {
          orderingList = list;
        });
      }
      if (profitTrackList != null) {
        setState(() {
          _profitTrackList = profitTrackList;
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
          setState(() {
            orderingList = tempList;
          });
          _miniKlineController.updateSpotOpenOrders(orderingList);
        }
        if (data.type == MSXSpotDoOrderModel.profitLoss || data.type == MSXSpotDoOrderModel.tracking) {
          var tempList = <MSXSpotOrderInfo>[];
          _profitTrackList?.let((self) => tempList.addAll(self));

          if (data.state == 'NEW') {
            int index = tempList.indexWhere((element) => element.id == data.id);
            if (index != -1) {
              tempList[index] = data;
            } else {
              tempList.add(data);
            }
            tempList.sort((a, b) {
              if (a.createdTime == null && b.createdTime == null) {
                return 0;
              } else if (a.createdTime == null) {
                return 1;
              } else if (b.createdTime == null) {
                return -1;
              } else {
                return b.createdTime!.compareTo(a.createdTime!);
              }
            });
          } else {
            tempList.removeWhere((element) => element.id == data.id);
          }
          setState(() {
            _profitTrackList = tempList;
          });
        }
      }
    }
    if (widget.bizType == MSXBizType.lever) {
      getLeverAssetList();
    }
  }

  void setRiskTv() {
    //如果是杠杆，需要根据最新价试试计算风险率
    if (_marginCoinAmountBean != null && _marginCoinAmountBean?.base?.loanAmount != null ||
        _marginCoinAmountBean?.base?.loanAmount?.decimal != 0.decimal ||
        _marginCoinAmountBean?.quote?.loanAmount != null ||
        _marginCoinAmountBean?.quote?.loanAmount?.decimal != 0.decimal) {
      String rate =
          _marginRepository.computeLeverageRiskRatio(_spotTicker24h?.close, _marginCoinAmountBean);
      setState(() {
        if (rate == "--") {
          riskTx = rate;
        } else if (rate.toDouble() > 150.0) {
          riskTx = context.l10n().no_risk;
        } else {
          riskTx = "$rate%";
        }
      });
      _key.currentState?.updateRisk(riskTx, liquidationPrice);
    }
  }

  //获取所有币种配置，来获取面值
  void getSpotCoinList() {
    var coinBean = _currencyConfigRepository.getCurrencyConfig(
        currency: currentSymbolConfig?.baseCurrency ?? '');
    var list = coinBean?.nominalValue?.split(',');
    setState(() {
      nominalValueList = list;
      nftCurrencyId = coinBean?.id?.toString();
    });
  }

  @override
  void didReceiveNetAssetData(MSXEtfNetAsset data) {
    if (data.symbol == currentSymbolConfig?.symbol) {
      setState(() {
        _netAsset = data.netAsset;
      });
    }
  }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {
    //合约的标记，最新价ws，在现货中无需实现
  }

  @override
  void didReceiveDepthData(
      {required String symbol, required List<MSXDepthItem> asks, required List<MSXDepthItem> bids}) {
    var seller1stPrice = asks.firstOrNull?.price;
    var buyer1stPrice = bids.firstOrNull?.price;
    _miniKlineController.updateFistAskBid(seller1stPrice, buyer1stPrice);
  }

  @override
  void didReceiveFormattedDepthData(
      String symbol, List<MSXDepthItemModel> listBuy, List<MSXDepthItemModel> listSell) {
    setState(() {
      _askLists = listSell;
      _bidLists = listBuy;
    });
  }

  ///给价格输入框设置最新值 ,父组件调用子组件的方法
  void setLastPriceAmountValue(String? lastPrice, String? symbol, bool? isUserClick) {
    depthClickController.setLastPrice(lastPrice, symbol, isUserClick);
  }

  ///给数量输入框设置值
  void setLastPriceOfAmountValue(String? amount, String? symbol) {
    depthClickController.setAmountValue(amount, symbol);
  }

  @override
  void didReceiveRiskRateChanged(MSXMarginBalance balance) {
    var balanceBean = _marginCoinAmountBean;
    if (balance.symbol == currentSymbolConfig?.symbol) {
      ///判断是买方币还是卖方币
      if (balance.currency == currentSymbolConfig?.baseCurrency) {
        balanceBean?.base?.interestAmount = balance.interest;
        balanceBean?.base?.frozenAmount = balance.forzen;
        balanceBean?.base?.totalAmount = balance.balance;
        balanceBean?.base?.loanAmount = balance.loan;
        balanceBean?.base?.capitalAmount = balance.capital;
      } else {
        balanceBean?.quote?.interestAmount = balance.interest;
        balanceBean?.quote?.frozenAmount = balance.forzen;
        balanceBean?.quote?.totalAmount = balance.balance;
        balanceBean?.quote?.loanAmount = balance.loan;
        balanceBean?.quote?.capitalAmount = balance.capital;
      }
    }

    /// 资金更改，爆仓价更新
    _marginCoinAmountBean = balanceBean;
    var leverBean =
        _marginRepository.changeMarginBean(_currentMarginSymbolConfig, _marginCoinAmountBean);
    if (leverBean != null) {
      setState(() {
        _leverAccountModel = leverBean;
      });
    }

    /// 修改爆仓价
    if (_marginCoinAmountBean != null) {
      String price = _marginRepository.computeLeverageStopOutPrice(
          _currentMarginSymbolConfig?.liquidationRate ?? "0",
          _marginCoinAmountBean!,
          currentSymbolConfig?.pricePrecision);
      setState(() {
        liquidationPrice = price;
      });
      _key.currentState?.updateRisk(riskTx, liquidationPrice);
    }
  }

  // MARK: - MSXCopyTradeCurrentOrderListener

  void _refreshCopyTradeData() {
    // if (widget.bizType == MSXBizType.spot) {
    //   if (MSXUserInfoManager().isLogin()) {
    //     getCopyTradeApplyStatus();
    //   } else {
    //     _leaderApplyState = null;
    //   }
    //   _loadCopyTradeOrder();
    // }
  }

  void _loadCopyTradeOrder() {
    if (MSXUserInfoManager().isLogin() && MSXUserInfoManager().isSubAccount() == false) {
      _orderRepository ??= MSXCopyTradeCurrentOrderRepository(
          type: MSXCopyTradeType.spot,
          status: MSXCopyTradeStatus.leader,
          isMainPage: true,
          accountId: MSXUserInfoManager().userId?.toIntOrNull() ?? 0,
          displayPosition: true,
          delegate: this);

      _orderRepository?.stopCurrentOrderObserve();
      final state = _leaderApplyState;
      if (state != null) {
        switch (state) {
          case MSXLeaderApplyState.notOpen:
          case MSXLeaderApplyState.apply:
          case MSXLeaderApplyState.logging:
            _orderRepository?.updateStatus(status: MSXCopyTradeStatus.follower);
            break;
          case MSXLeaderApplyState.audit:
            _orderRepository?.updateStatus(status: MSXCopyTradeStatus.leader);
            break;
        }
        _orderRepository?.startCurrentOrderObserve(orderType: _orderType);
      }
    } else {
      _orderRepository = null;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        setState(() {
          _orderData = [];
        });
        _orderController.updateData([]);
      });
    }
  }

  /// 邀请码
  void _getProfileInfo() {
    if (MSXUserInfoManager().isSubAccount()) {
      return;
    }
    MSXInvitationRepository().getProfileInfo().then((value) {
      ref.read(inviteCodeProvider.notifier).state = value?.inviteCode;
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 订单类型改变
  void _onOrderChange(MSXCopyTradePositionType type) {
    _orderType = type;
    _orderController.updateOrderType(type);
    _loadCopyTradeOrder();
  }

  @override
  void didReceiveCurrentOrder(List<MSXCopyTradePositionWidgetModel> list) {
    setState(() {
      _orderData = list;
    });
    _orderController.updateData(list);
  }

  @override
  void updateUnrealisedProfitTotal(double value) {
    // 总未实现盈亏
  }
}

///动态计算返回一段文字的高度
double getTextRectHeight(BuildContext context, String content) {
  TextSpan textSpan = TextSpan(text: content);
  TextPainter textPainter = TextPainter(textDirection: ui.TextDirection.ltr, text: textSpan);
  textPainter.layout(maxWidth: MediaQuery.of(context).size.width - 78);
  double textHeight = textPainter.size.height;
  return textHeight + 30;
}
