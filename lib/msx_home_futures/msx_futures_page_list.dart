import 'dart:async';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_ws_repository.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_order_dialog.dart';
import 'package:msx/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_confirm_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_open_soon_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_settlement_view.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_book_stack.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_futures_subsidy_view.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_utils/msx_notification_popular_activity_utils.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_main_tips_warning_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_untils/msx_trade_page_banner_utils.dart';
import 'package:msx/msx_widgets/msx_trade_announcement_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_banner.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_ct_symbol_provide.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_pre_share.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_futures_current_delegation_page.dart';
import 'package:msx/msx_home_futures/msx_futures_position_page.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_track/msx_futures_trade_tracker.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_header_market.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_form_stack.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart';

import 'msx_widgets/msx_futures_coupons_tab.dart';

class MSXJCHomeFuturesPageList extends ConsumerStatefulWidget {
  const MSXJCHomeFuturesPageList({
    super.key,
    required this.coinType,
    required this.openFuturesDrawer,
    required this.symbolChangeController,
  });

  // 币种类型
  final MSXKlineMarketType coinType;

  // 左边的菜单栏
  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;

  // 顶部菜单栏
  final MSXSymbolChangeController symbolChangeController;

  @override
  ConsumerState<MSXJCHomeFuturesPageList> createState() =>
      MSX_JCHomeFuturesPageListState();
}

/// 页面子widget获取coinType
class MSXJCHomeFuturesPageState extends InheritedWidget {
  const MSXJCHomeFuturesPageState(
      {super.key, required this.coinType, required Widget child})
      : super(child: child);

  ///
  final MSXKlineMarketType coinType;

  /// 创建of方法从子树中的widget获取共享数据
  static MSXJCHomeFuturesPageState? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MSXJCHomeFuturesPageState>();
  }

  @override
  bool updateShouldNotify(covariant MSXJCHomeFuturesPageState oldWidget) {
    return coinType != oldWidget.coinType;
  }
}

class MSX_JCHomeFuturesPageListState
    extends ConsumerState<MSXJCHomeFuturesPageList>
    with
        // SingleTickerProviderStateMixin,
        TickerProviderStateMixin,
        LifecycleAware,
        LifecycleMixin,
        MSXFuturesCopyTradeListener
    implements
        MSXFuturesUserListener,
        MSXFuturesHomeListener {
  // 结算时间定时器
  Timer? _settleTimer;

  // 用户ws数据
  MSXFuturesUserRepository? _futuresUserRepository;

  // 非用户ws数据
  MSXFuturesHomeWSRepository? _futuresHomeWs;

  // 刷新组件
  RefreshController? _refreshController;
  ScrollController? _scrollController;

  // 顶部菜单栏
  late TabController _tabController;

  // 是否选择了止盈止损
  late bool _isSelectedTpSl = false;

  // 是否选择了激活价格
  late bool _isSelectedActivatePrice = false;

  // 侧边栏交易对
  late MSXSymbolChangeController _symbolChangeController;

  // 小K线
  MSXMiniKlineMarketController? _miniKlineController;

  // 交易对数据model
  MSXFuturesSymbolModel? _symbolM;

  // 接口
  MSXFuturesRepository? _apiServer;

  // 获取自选的
  MSXFuturesQuotaRepo? _quotaServer;

  // 获取自选的
  MSXInvitationRepository? _invitationRepository;

  // 现货
  MSXSpotRepository? _spotRepository;

  // 状态通知中心
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: widget.coinType).notifier);
  }

  // 获取维护提示的接口数据
  MSXSpotTradeRepository? _spotTradeRepository;

  // 获取本地缓存

  // 头部的网络和系统提示
  MSXJCFuturesTopViewType _topViewType = MSXJCFuturesTopViewType.none;

  // 维护提示
  MSXMaintenanceTips? _maintenanceTips;

  // 开仓和平仓的选中状态
  late MSXPositionDirection _orderSide = MSXPositionDirection.OPEN;

  // 是否交割结算中
  late bool _isInSettlement = false;

  // 是否显示禁止开仓提示
  late bool _isShowForbid = false;

  // 是否开仓
  late bool _isOpenSoon = true;

  // 当前系统时间
  late int _currentTime = 0;

  // 开盘时间
  late int _openTime = 0;

  // 获取点击k线填充价格
  late bool _canClickInputPrice = false;

  // 交易页展示K线图表
  MSXJCMiniKlinePosition _jcMiniKlinePosition = MSXJCMiniKlinePosition.top;
  bool miniKlineExpand = false;

  // 交易对
  String get _symbol {
    String? symbol = _symbolM?.symbol;
    if (symbol.isNullOrEmpty || symbol == null) {
      symbol = widget.coinType.isUBased ? "btc_usdt" : "btc_usd";
    }
    return symbol;
  }

  var _acivityList = <MSXNotificationPopularActivityModel>[];
  List<MSXHomeBannerModel> bannerList = [];

  //
  int _tabIndex = 0;

  // 是否显示可用体验金券
  bool _isShowValidCoupons = false;

  // 是否显示合约补贴计划
  bool _isShowFutureSubsidy = false;

  // 下单布局
  MSXJCOrderLayoutType _orderLayoutType = MSXJCOrderLayoutType.left;

  // 用户信息
  MSXUserInfoManager? _userInfoManager;

  // 是否登录
  bool get _isLogin {
    return _userInfoManager?.isLogin() ?? false;
  }

  // 是否是主账户
  bool get _isMasterAccount {
    return _userInfoManager?.isMasterAccount() ?? false;
  }

  // 收到登录成功的事件后, 会先弹窗通行秘钥, 需要延迟判断是否开通合约
  bool _needValidOpen = false;

  // 是否为路由打开交易对
  bool _isRouteOpenSymbol = false;

  // 是否显示市场提示内容
  bool _isShowMarketTips = true;

  // 当为 true 时，_loadSymbolModel 仅更新本地状态，不触发符号级网络请求与订阅
  bool _suppressSymbolAutoFetch = false;

  // Provider 订阅句柄（使用全局 kGlobalRef.listen 在 init 中注册）
  var _subOpenFuture;
  var _subUSymbolM;
  var _subUAllPositionList;
  var _subGetHttpPositions;
  var _subCouponNum;
  var _subIsShowLiqPrice;
  var _subIsEnabledProfitLoss;
  var _subHideOtherSymbol;

  List<MSXFuturesPositionModel> closeList = [];
  int closeNum = 0;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// build
  @override
  Widget build(BuildContext context) {
    // ref.listen 已迁移到 initState 中通过 kGlobalRef.listen 注册
    _trackLoadTime();

    return MSXJCHomeFuturesPageState(
      coinType: widget.coinType,
      child: GestureDetector(
        child: Container(
          // padding: const EdgeInsets.only(top: 0),
          color: context.cvColors().bgFirst,
          child: _getBody(),
        ),
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        onPanDown: (_) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
      ),
    );
  }

  void _createTabController({required int length}) {
    if (!mounted) {
      return;
    }
    if (_tabController.length == length) {
      return;
    }

    final currentIndex = _tabController.index;
    final savedIndex = currentIndex < length ? currentIndex : 0;

    _tabController.dispose();

    _tabController = TabController(
      length: length,
      vsync: this,
      initialIndex: savedIndex,
    );

    _tabIndex = savedIndex;

    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _tabIndex = _tabController.index;
        });
      }
    });

    if (mounted) {
      setState(() {});
    }
  }

  void _ensureTabControllerForPages(List<MSXJCFuturesPageType> pageTypes) {
    final visiblePages = List<MSXJCFuturesPageType>.from(pageTypes);
    //visiblePages.remove(MSXJCFuturesPageType.coupons);
    if (widget.coinType.isCBased || widget.coinType.isDemoFutures()) {
      visiblePages.remove(MSXJCFuturesPageType.leader);
    } else {
      final isLeader = isLeaderFromleaderApplyState();
      if (!isLeader) {
        visiblePages.remove(MSXJCFuturesPageType.leader);
      }
    }
    final targetLength = visiblePages.isEmpty ? 1 : visiblePages.length;
    _ensureTabControllerLength(targetLength);
  }

  void _ensureTabControllerLength(int targetLength) {
    final length = targetLength <= 0 ? 1 : targetLength;
    if (_tabController.length != length) {
      _createTabController(length: length);
    }
  }

  @override
  void initState() {
    super.initState();
    _initData();
    _initAddListeners();
    _initRefListeners();
    // 分阶段加载：先确定 symbol，再并行拉取其余数据
    _initPageData();

    /// 获取本地是否支持止盈止损
    _getPLStatus();
  }

  /// 分阶段加载入口：
  /// 阶段A（串行）：确定/加载 symbolM
  /// 阶段B（并行）：基于 symbolM 的符号级接口 + 全量/用户态数据
  Future<void> _initPageData() async {
    try {
      _suppressSymbolAutoFetch = true;
      await _refreshAllSymbolList(noCache: true);
    } finally {
      _suppressSymbolAutoFetch = false;
    }
    _runPhaseBParallelFetches();
  }

  /// 阶段B：在 symbolM 确定后并行触发网络请求，降低首屏等待时间
  void _runPhaseBParallelFetches() {
    fetchCoinSymbolList();
    _checkIsOpen();
    _fetchStepRate();
    _fetchFundRate();
    _fetchIndexPrice();
    _fetchMarkPrice();
    _fetchTicker();
    _getMainTipsData();
    _fetchMarketTipsConfig();
    _fetchPositionAdlList();
    _fetchSymbolLeverList();
    _fetchCoinBalance();
    _getOptionalList();
    // 启动 symbol 订阅
    _futuresHomeWs?.startSymbolFollow(symbol: _symbol);

    // 全量市场/配置（可后台并行）
    _fetchAllCoinTicker();
    _fetchAllIndexPrice();
    _fetchAllMarkPrice();
    _fetchAllLeverList();

    // 用户态（需登录）
    if (_isLogin) {
      _fetchUserBalance();
      _fetchAllPositionList();
      _fetchAllEntrustList();
      refreshFuturesCopyTradeProvider();
      _getProfileInfo();
      _fetchUserBonusConfig();
      _fetchUserValidCoupon();
    }

    // 其他
    _fetchBannerAd();
    _getPowerInfo();
    _getOpenFutures();
    _validOpenFutures();
  }

  void _initData() {
    // 本地数据
    // _localDataStore = LocalDataStore();
    // 用户信息
    _userInfoManager = MSXUserInfoManager();
    // 现货
    _spotRepository = MSXSpotRepository();
    //
    _invitationRepository = MSXInvitationRepository();
    // 交易
    _quotaServer = MSXFuturesQuotaRepo();
    // 刷新
    _refreshController = RefreshController(initialRefresh: false);
    // 小K线
    _miniKlineController = MSXMiniKlineMarketController();
    // 交易
    _spotTradeRepository = MSXSpotTradeRepository();

    // 用户ws数据
    _futuresUserRepository = MSXFuturesUserRepository(
        type: widget.coinType, delegate: this, copyTradeDelegate: this);
    // 非用户ws数据
    _futuresHomeWs =
        MSXFuturesHomeWSRepository(type: widget.coinType, delegate: this);
    // 接口数据
    _apiServer = MSXFuturesRepository(type: widget.coinType);

    _scrollController = ScrollController();

    final defaultPageTypes = MSXJCFuturesPageType.none.defaultSort;
    _tabController =
        TabController(length: defaultPageTypes.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
      });
    });
  }

  /// 获取本地止盈止损状态
  void _getPLStatus() {
    if (widget.coinType == MSXKlineMarketType.uType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseUType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseUType);
      bool result = value ?? false;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.cType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseCType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseCType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.simUType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseSimUType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseSimUType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.simCType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseSimCType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseSimCType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else {
      // _stateNotifier.updateIsEnabledProfitLoss(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(false);
        }
      });
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    _tabController.dispose();
    _scrollController?.dispose();
    // 释放 Provider 订阅
    _subOpenFuture?.close();
    _subUSymbolM?.close();
    _subUAllPositionList?.close();
    _subGetHttpPositions?.close();
    _subCouponNum?.close();
    _subIsShowLiqPrice?.close();
    _subIsEnabledProfitLoss?.close();
    _subHideOtherSymbol?.close();
    super.dispose();
  }

  /// 将原先 build 中的 ref.listen
  void _initRefListeners() {
    _subOpenFuture = ref.listenManual(
        openFutureProvider.select(
            (v) => widget.coinType.isDemoFutures() ? v.simIsOpen : v.isOpen),
        (previous, next) {
      // 开通合约后刷新数据
      if (previous != true && next == true) {
        _futuresUserRepository?.startUserFollow();
        _loadDataOfAllSymbols();
        _refreshAllSymbolList();
      }
    }, fireImmediately: false);

    _subUSymbolM = ref.listenManual(
        futuresStateProvider(type: MSXKlineMarketType.uType)
            .select((v) => v.symbolM), (previous, next) {
      _startTimer();
    }, fireImmediately: false);

    _subUAllPositionList = ref.listenManual(
        futuresStateProvider(type: MSXKlineMarketType.uType)
            .select((v) => v.allPositionList), (previous, next) {
      final symbolList = next.map((e) => e.symbol).toList();
      _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
    }, fireImmediately: false);

    _subGetHttpPositions =
        ref.listenManual(getHttpPositionsProvoider, (previous, next) {
      if (next == true) {
        _fetchAllPositionList();
      }
    }, fireImmediately: false);

    _subCouponNum = ref.listenManual(couponNumProvider, (previous, next) {
      if (next == true) {
        Future.delayed(const Duration(seconds: 1)).then((value) {
          _fetchUserValidCoupon();
          _fetchUserBonusConfig();
        });
      }
    }, fireImmediately: false);

    _subIsShowLiqPrice = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.isShowLiqPrice), (previous, next) {
      if (!mounted) return;
      setState(() {});
    }, fireImmediately: false);

    _subIsEnabledProfitLoss = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.isEnabledProfitLoss), (previous, next) {
      if (!mounted) return;
      setState(() {
        _isSelectedTpSl = next;
      });
    }, fireImmediately: false);

    _subHideOtherSymbol =
        ref.listenManual(hideOtherSymbolProvider, (previous, next) {
      _fetchAllPositionList();
    }, fireImmediately: false);
  }

  /// 获取热门活动
  void _getPopularActivitys() {
    MSXNotificationPopularActivityUtils()
        .getPopularActivity(pushPage: 2)
        .then((value) {
      if (value.isNotEmpty) {
        _acivityList = value;
        setState(() {});
      }
    }).onError((error, stackTrace) {});
  }

  /// 获取热门活动
  void _getBannerList() {
    MSXTradePageBannerUtils().getBannerList(2).then((value) {
      bannerList = value ?? [];
      setState(() {});
    }).onError((error, stackTrace) {});
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXFuturesTradeTracker.trackFuturesStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'USDT_M_futures',
      );
      _visibleTimestamp = null;
    }
  }

  void _trackLoadTime() {
    // 仅上报一次加载时长
    if (!_hasReportedLoadTime &&
        _visibleTimestamp != null &&
        _symbolM != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXFuturesTradeTracker.trackFuturesLoadTime(
        pageId: 'USDT_M_futures',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (_symbol.isNullOrEmpty) return;
    // 在 onLifecycleEvent 中要使用 kGlobalRef, onLifecycleEvent 的 pop 在 disposed 后面

    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        _localAllDataStore();

        /// ---- 页面出来了 ----
        // 从后台返回时恢复订阅，避免久置或后台回来后 WS 未恢复
        _dealPositionList();
        // _postiveNativePathConfig(title: "LifecycleEvent.visible");

        MSXEventsTrackUtil.track(eventContractDetailsPageView, properties: {
          'contract_name': _symbol,
          'contract_type': 'USDT本位',
        });
        _validOpenFutures();
        _getPopularActivitys();
        _getBannerList();
        _fetchUserBalance();
        _fetchUserValidCoupon();
        MSXUserBehaviorTracker().trackPageView('合约主页面显示');
        // _getOpenFutures();
        refreshFuturesCopyTradeProvider();
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();

        /// ---- 页面消失了 ----
        final allPositionList = kGlobalRef
            .read(futuresStateProvider(type: widget.coinType))
            .allPositionList;
        final symbolList = allPositionList.map((e) => e.symbol).toList();
        _stopAllFollow(symbolList: symbolList);
        break;
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.active:
        break;
      default:
        break;
    }
  }

  // 开始所有的订阅
  void _startAllFollow({required List<String> symbolList}) {
    if (_isLogin) {
      _futuresUserRepository?.startUserFollow();
    }
    _futuresHomeWs?.removeListener();
    _futuresHomeWs?.addListener();
    _futuresHomeWs?.startSymbolFollow(symbol: _symbol);
    _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
  }

  // 停止所有的订阅
  void _stopAllFollow({required List<String> symbolList}) {
    if (_isLogin) {
      _futuresUserRepository?.stopUserFollow();
    }
    _futuresHomeWs?.removeListener();
    _futuresHomeWs?.stopSymbolFollow(symbol: _symbol);
    _futuresHomeWs?.stopAllPositionFollow(list: symbolList);
  }

  /// 所有的监听 写在 initState
  void _initAddListeners() {
    /// 监听网络变化
    Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final ConnectivityResult result = results.isNotEmpty
          ? results.firstWhere(
              (result) => result != ConnectivityResult.none,
              orElse: () => ConnectivityResult.none,
            )
          : ConnectivityResult.none;
      _updateTopViewType(connectivityResult: result);
    });
    Connectivity()
        .checkConnectivity()
        .then(((List<ConnectivityResult> results) {
      final ConnectivityResult result = results.isNotEmpty
          ? results.firstWhere(
              (result) => result != ConnectivityResult.none,
              orElse: () => ConnectivityResult.none,
            )
          : ConnectivityResult.none;
      _updateTopViewType(connectivityResult: result);
    }));
    eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'futureList') {
        _getOptionalList();
      }
    });

    //
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      if (event.type == kCopyTradeFutures) {
        // 跟单广场点击发起带单的通知
        _tabController.animateTo(2);
      }
    });

    eventBus.on<MSXJCFuturesPositionNotification>().listen((event) {
      if (mounted && event.isSuccess == true) {
        _dealPositionList();
      }
    });

    /// 用户登录状态
    // 监听切换到合约tab的事件，自动切换到「我的卡券」tab
    eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      if (event.type == 'futures' && event.index == 3) {
        // 切换到合约tab
        // 如果气泡之前正在显示，自动切换到「我的卡券」tab
        if (event.shouldAutoSwitchToCoupons == true) {
          // 延迟一下，确保页面已经切换到合约tab
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) {
              final futuresPageTypes = List<MSXJCFuturesPageType>.from(
                ref
                    .read(futuresStateProvider(type: widget.coinType))
                    .futuresPageTypes,
              );
              final couponsIndex =
                  futuresPageTypes.indexOf(MSXJCFuturesPageType.coupons);
              if (couponsIndex >= 0 && couponsIndex < _tabController.length) {
                _tabController.animateTo(couponsIndex);
              }
            }
          });
        }
      }
    });

    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      _fetchLeaderApplyState();
      if (event.isLogin) {
        // 用户登录
        _refreshData();
        Future.delayed(const Duration(milliseconds: 1000)).then((value) {
          _needValidOpen = true;
        });
      } else {
        // 用户退出登录
        widget.coinType.setIsOpenFuture(false);
        widget.coinType.setIsRefuseOpenFuture(false);
        if (mounted) {
          setState(() {
            _isShowFutureSubsidy = false;
          });
        }
        // 清空持仓区用户数据
        _clearUserData();
      }
    });

    /// 路由跳转进来的
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      final isUBased = event.type == kFuturesU ? true : false;
      if (isUBased != widget.coinType.isUBased) {
        return;
      }

      /// 开仓还是平仓
      final String? side = event.side;
      MSXPositionDirection orderSide = side!.toLowerCase() == "close"
          ? MSXPositionDirection.CLOSE
          : MSXPositionDirection.OPEN;
      _stateNotifier.updateOrderSide(orderSide);
      setState(() {
        _orderSide = orderSide;
      });

      ///
      String symbol = event.symbol.isNullOrEmpty ? _symbol : event.symbol!;
      _isRouteOpenSymbol = true;

      Future.delayed(const Duration(milliseconds: 200), () {
        final allPositionList = kGlobalRef
            .read(futuresStateProvider(type: widget.coinType))
            .allPositionList;
        _changeSymbolData(symbol: symbol);
        final symbolList = allPositionList.map((e) => e.symbol).toList();
        _startAllFollow(symbolList: symbolList);
      });
    });

    /// 侧边栏交易对切换了
    _symbolChangeController = widget.symbolChangeController;
    _symbolChangeController.addListener(() {
      late MSXFuturesSymbolModel? infoItem = _symbolChangeController.infoItem;
      // 抽屉会同时触发U本位和币本位，判断页面是否可见
      if (currentLifecycleState == LifecycleEvent.invisible) {
        return;
      }
      // 缓存选中的交易对名字
      // _localDataStore!.setString(keyFuturesSymbolName(widget.coinType), infoItem?.symbol ?? "");
      MSXMMKVUtil.setString(
          keyFuturesSymbolName(widget.coinType), infoItem?.symbol ?? "");
      MSXUserBehaviorTracker().trackButtonClick('侧边栏选中点击',
          screenName: '底部侧边栏页面', extraData: {'symbol': infoItem?.symbol});
      _clearDataWhenChangeSymbol();
      // 校验开通合约的相关弹窗
      _validOpenFutures();
      Future.delayed(const Duration(milliseconds: 200), () {
        //  _changeSymbolData(symbol: symbol);
        // 加载交易对数据
        _loadSymbolData(infoItem: infoItem);
        final allPositionList = kGlobalRef
            .read(futuresStateProvider(type: widget.coinType))
            .allPositionList;
        final symbolList = allPositionList.map((e) => e.symbol).toList();
        _stopAllFollow(symbolList: symbolList);
        _startAllFollow(symbolList: symbolList);
      });
    });
  }

  void _clearUserData() {
    // 清空持仓和当前委托列表
    // 清空所有缓存数据, 仅保留当前交易对数据
    ref.invalidate(futuresStateProvider(type: widget.coinType));
    if (_symbolM != null) {
      _stateNotifier.updateSymbol(_symbolM!);
    }
    // 清空跟单/带单列表
    ref.read(leaderListProvider.notifier).update((state) => []);
    ref.read(leaderSummaryListProvider.notifier).update((state) => []);
    ref.read(followerListProvider.notifier).update((state) => []);
    ref.read(followerSummaryListProvider.notifier).update((state) => []);
    // 清空杠杆模式数据
    ref.read(leverModelProvider.notifier).clearData();
    // 清空余额提示状态
    ref.invalidate(uFuturesBalanceNeedAlertProvider);
    ref.invalidate(cFuturesBalanceNeedAlertProvider);
    ref.invalidate(futuresBalanceTipsValidProvider);
    // 重置开通合约状态
    ref.invalidate(openFutureProvider);
  }

  /// 加载本地数据
  void _localAllDataStore() {
    /// 获取下单布局的配置
    ref.read(leverModelProvider.notifier).getLeverageMode();
    final kJCOrderLayoutValue = MSXMMKVUtil.getInt(kJCOrderLayoutType);
    _orderLayoutType = MSXJCOrderLayoutType.fromInt(kJCOrderLayoutValue) ??
        MSXJCOrderLayoutType.left;

    /// 获取数量单位类型

    final coinTypeValue = MSXMMKVUtil.getInt(widget.coinType.appLocalKey);
    final defaultUnit =
        widget.coinType.isUBased ? MSXUnitType.amount : MSXUnitType.cont;
    final unitType =
        MSXUnitType.fromInt(coinTypeValue, defaultUnit: defaultUnit);
    _stateNotifier.updateUnitType(unitType);

    /// 价格类型

    final kJCCoinSelectedPriceValue = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
    final priceType =
        MSXJCCoinSelectedPrice.fromInt(kJCCoinSelectedPriceValue) ??
            MSXJCCoinSelectedPrice.NEW;
    ref.read(priceTypeProvider.notifier).update((state) => priceType);

    /// 获取点击k线填充价格

    /// 获取点击k线填充价格
    final KlineValue = MSXMMKVUtil.getBool(kFuturesSettingsKlineIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _canClickInputPrice = KlineValue ?? true);
      }
    });

    /// 交易页展示K线图表

    final kTradePageShowKchartValue =
        MSXMMKVUtil.getInt(kTradePageShowKchartPosition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _jcMiniKlinePosition =
            MSXJCMiniKlinePosition.fromInt(kTradePageShowKchartValue ?? 0) ??
                MSXJCMiniKlinePosition.top);
      }
    });

    // 获取持仓、当前委托、当前跟单的排序
    // _localDataStore!
    //     .getStringList(kFuturesPositionOrdersLeaderSort)
    //     .then((values) {
    //   List<MSXJCFuturesPageType> pageValues = [];
    //   if (values == null || values.isEmpty || values.length != 3) {
    //     pageValues = MSXJCFuturesPageType.none.defaultSort;
    //   } else {
    //     for (var value in values) {
    //       final pageType = MSXJCFuturesPageType.fromValue(value);
    //       pageValues.add(pageType);
    //     }
    //   }
    //   if (pageValues.length != 3) {
    //     pageValues = MSXJCFuturesPageType.none.defaultSort;
    //   }
    //   _stateNotifier.updateFuturesPageTypes(pageValues);
    // });
  }

  // 切换交易对时清空数据
  void _clearDataWhenChangeSymbol() {
    /// 清空止盈止损数据并弹窗
    ref
        .read(stopPLProvider(
                coinType: widget.coinType,
                stopPLType: MSXFuturesStopPLSettingsTabType.order)
            .notifier)
        .state = MSXFuturesStopPLState.init();
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_settleTimer != null) {
      _settleTimer?.cancel();
      _settleTimer = null;
    }
  }

  /// 开启定时器
  void _startTimer() {
    _cancelTimer();
    _settleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // 抽屉会同时触发U本位和币本位，判断页面是否可见
      if (currentLifecycleState == LifecycleEvent.invisible) {
        return;
      }

      /// 显示交割结算中(交割时间小于<0)
      int time = _symbolM!.deliveryDate ~/ 1000;
      int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      int diffTime = time - timestamp;
      bool isInSettlement = _symbolM!.isDelivery && diffTime < 0;
      if (_isInSettlement != isInSettlement) {
        setState(() {
          _isInSettlement = isInSettlement;
        });
      }

      /// 结算中是不可以下单的，没有开盘也是不可以下单的
      _stateNotifier.updateIsCanPlaceOrder(!_isInSettlement && _isOpenSoon);

      /// 显示/隐藏禁止开仓提示 (交割) 交割时间小于<=10分钟
      bool showForbid = _symbolM!.isDelivery && (diffTime <= (10 * 60));
      if (_isShowForbid != showForbid) {
        setState(() {
          _isShowForbid = showForbid;
        });
      }

      /// 更新交易区的高度，已结算,刷新数据
      if (isInSettlement) {
        _refreshAllSymbolList();
      }
    });
  }

  /// 更新头部状态
  void _updateTopViewType({
    ConnectivityResult? connectivityResult,
    MSXMaintenanceTips? maintenanceTips,
  }) {
    if (connectivityResult == ConnectivityResult.none) {
      _topViewType = MSXJCFuturesTopViewType.noNetwork;
      _maintenanceTips = MSXMaintenanceTips(
          content: context.l10n().futures_contract_error);
    } else if (maintenanceTips != null && maintenanceTips.isEmpty == false) {
      _maintenanceTips = maintenanceTips;
      _topViewType = MSXJCFuturesTopViewType.sysTips;
    } else {
      _maintenanceTips = null;
      _topViewType = MSXJCFuturesTopViewType.none;
    }
    setState(() {});
  }

  /// 加载数据 (所有交易对)
  Future<void> _loadDataOfAllSymbols() async {
    _fetchUserBalance();
    _fetchAllCoinTicker();
    _fetchAllIndexPrice();
    _fetchAllMarkPrice();
    _fetchAllLeverList();
    _loadPositionAreaData();
  }

  /// 加载持仓区数据
  Future<void> _loadPositionAreaData({
    int delayMS = 0,
    bool getPosition = true,
    bool getEntrust = true,
    bool getCopyTrade = true,
  }) async {
    Future.delayed(Duration(milliseconds: delayMS)).then((_) {
      if (getPosition) {
        _fetchAllPositionList();
      }
      if (getEntrust) {
        _fetchAllEntrustList();
      }
      if (getCopyTrade) {
        /// 跟单数据
        refreshFuturesCopyTradeProvider();
      }
      // 体验金券
      _fetchUserValidCoupon();
      _fetchUserBonusConfig();
    });
  }

  /// symbol改变了加载数据
  void _changeSymbolData({required String symbol}) async {
    if (symbol == _symbol) {
      return;
    }
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: widget.coinType, symbol: symbol);
    // 缓存选中的交易对名字
    // await _localDataStore!.setString(keyFuturesSymbolName(widget.coinType), symbol);
    MSXMMKVUtil.setString(keyFuturesSymbolName(widget.coinType), symbol);
    _loadSymbolModel(symbolM: symbolM);
    // 校验开通合约的相关弹窗
    _validOpenFutures();
  }

  /// 刷新所有交易对列表
  Future<void> _refreshAllSymbolList({bool noCache = true}) async {
    // 模拟盘数据
    if (widget.coinType.isDemoFutures()) {
      var list = await _apiServer!.allSymbolList();
      if (list.isEmpty) {
        return;
      }
      // 查询是否包含本地缓存过的交易对

      final cacheSymbol =
          MSXMMKVUtil.getString(keyFuturesSymbolName(widget.coinType));
      var symbolM = list.firstWhereOrNull((e) => e.symbol == cacheSymbol);
      symbolM ??=
          list.firstWhereOrNull((e) => e.symbol.contains("btc_")) ?? list[0];
      _loadSymbolModel(symbolM: symbolM);
      try {
        _stateNotifier.updateAllSymbolList(list);
      } catch (e) {
        if (kDebugMode) {}
      }
      return;
    }
    // 实盘数据
    var list = await (widget.coinType.isUBased
        ? MSXFuturesCoreRepository()
            .getFuturesUMarketConfigList(noCache: noCache)
        : MSXFuturesCoreRepository()
            .getFuturesBMarketConfigList(noCache: noCache));

    if (list == null) {
      if (_symbolM != null) {
        _loadSymbolModel(symbolM: _symbolM!);
      }
      return;
    }
    _stateNotifier.updateAllSymbolList(list);
    // 查询是否包含本地缓存过的交易对

    final cacheSymbol =
        MSXMMKVUtil.getString(keyFuturesSymbolName(widget.coinType));
    MSXFuturesSymbolModel? infoItem;
    if (cacheSymbol != null && cacheSymbol.isNotEmpty) {
      infoItem = list.firstWhereOrNull((e) => e.symbol == cacheSymbol);
    }
    // 如果是交割合约, 显示可交易未交割的合约
    if (infoItem?.isDisplay == true && infoItem?.isDelivery == true) {
      final m = infoItem!;
      final time = m.deliveryDate.timeIntervalSinceNow;
      // 结算后获取新的交易对
      if (time <= 0) {
        final next = list.firstWhereOrNull((e) {
          return e.pair == infoItem?.pair &&
              e.contractType == "CURRENT_WEEK" &&
              e.isDisplay == true;
        });
        if (next != null) {
          infoItem = null;
        }
      }
    }
    // 默认取永续btc, 否则取第一个永续合约
    infoItem ??= list.firstWhereOrNull(
        (e) => e.contractType == "PERPETUAL" && e.symbol.contains("btc"));
    infoItem ??= list.firstWhereOrNull(
        (e) => e.contractType == "PERPETUAL" && e.isDisplay == true);
    infoItem ??= list.first;
    _loadSymbolData(infoItem: infoItem);
  }

  /// 加载交易对数据(桥接类FutureInfoItem)
  void _loadSymbolData({
    required MSXFuturesSymbolModel? infoItem,
  }) {
    if (infoItem == null) {
      return;
    }
    // 路由打开交易对时，不重复更新
    if (_isRouteOpenSymbol) {
      _isRouteOpenSymbol = false;
      if (_symbolM != null) {
        return;
      }
    }
    var symbolM = MSXFuturesSymbolModel.fromNativeModel(infoItem);
    _loadSymbolModel(symbolM: symbolM);
  }

  /// 加载交易对数据(MSXFuturesSymbolModel)
  void _loadSymbolModel({
    required MSXFuturesSymbolModel symbolM,
  }) {
    // 清空上个交易对数据
    _stateNotifier.clearLastSymbolData(symbolM);
    _stateNotifier.updateSymbol(symbolM);
    _stateNotifier.updateOrderSide(_orderSide);
    _symbolM = symbolM;

    if (!_suppressSymbolAutoFetch) {
      _checkIsOpen();
      _fetchStepRate();
      _fetchFundRate();
      _fetchIndexPrice();
      _fetchMarkPrice();
      _fetchTicker();
      _getMainTipsData();
      _fetchMarketTipsConfig();

      _fetchPositionAdlList();
      _fetchLeaderApplyState();
      _fetchSymbolLeverList();
      _fetchCoinBalance();
      _fetchUserBonusConfig();
      _fetchUserValidCoupon();
      _getProfileInfo();
      _getOptionalList();
      // 开始交易对订阅
      _futuresHomeWs?.startSymbolFollow(symbol: symbolM.symbol);
    }
    // 更新底部K线视图
    _miniKlineController!
        .changeMiniKChartSymbol(widget.coinType.value, _symbol);
    //
    setState(() {
      // _isSelectedTpSl = false;
    });
  }

  /// 需要下拉刷新的数据都写在这里
  void _refreshData() {
    EasyDebounce.cancelAll();
    ref.read(leverModelProvider.notifier).getLeverageMode();
    // 为当前页面时, 验证是否已开通合约
    // Future.delayed(const Duration(milliseconds: 500)).then((value) {
    //   if (currentLifecycleState == LifecycleEvent.visible ||
    //       currentLifecycleState == LifecycleEvent.active) {
    //     //减少多次重复请求
    //     //_validOpenFutures();
    //   }
    // });
    _getPowerInfo();
    _fetchBannerAd();
    _checkIsOpen();
    _fetchIndexPrice();
    _fetchMarkPrice();
    _fetchTicker();
    _fetchFundRate();
    if (_isLogin) {
      _fetchUserBalance();
      _fetchAllPositionList();
      _fetchAllEntrustList();
      refreshFuturesCopyTradeProvider();
    }

    /// 下拉刷新重新订阅
    final allPositionList = kGlobalRef
        .read(futuresStateProvider(type: widget.coinType))
        .allPositionList;
    final symbolList = allPositionList.map((e) => e.symbol).toList();
    _startAllFollow(symbolList: symbolList);
    eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: widget.coinType));
  }

  // 校验是否开通合约
  void _getOpenFutures() {
    if (_isLogin) {
      _apiServer!.isOpenFutures().then((value) {
        if (value == true) {
          widget.coinType.setIsOpenFuture(true);
          // _futuresUserRepository?.startUserFollow();
          // /// 获取跟单数据
          // refreshFuturesCopyTradeProvider();
        }
      });
    }
  }

  /// 是否是特邀用户
  void _getPowerInfo() {
    if (_isLogin) {
      _apiServer!.getPowInfo().then((value) {
        setState(() {
          _isShowFutureSubsidy = value?.status ?? false;
        });
      });
    }
  }

  /// 校验开通合约的相关弹窗
  Future _validOpenFutures() async {
    if (_symbolM != null && widget.coinType.isRefuseOpenFuture == false) {
      validIsOpenFutures(context, _symbolM!, coinType: widget.coinType);
    }
  }

  /// 获取系统时间，判断是否开盘
  Future<void> _checkIsOpen() async {
    final MSXFuturesSymbolModel symbolM =
        ref.read(futuresStateProvider(type: widget.coinType)).symbolM;
    var isOpen = false;
    int openTime = symbolM.onboardDate;
    final currentTime =
        await _spotRepository!.time() ?? DateTime.now().millisecondsSinceEpoch;
    if (openTime < currentTime) {
      isOpen = true;
    }
    setState(() {
      _isOpenSoon = isOpen;
      _openTime = openTime;
      _currentTime = currentTime;
    });

    /// 结算中是不可以下单的，没有开盘也是不可以下单的
    _stateNotifier.updateIsCanPlaceOrder(!_isInSettlement && _isOpenSoon);
  }

  // 获取维护提示的接口数据
  void _getMainTipsData() {
    _spotTradeRepository!.getMaintainTips(widget.coinType.module).then((value) {
      _updateTopViewType(maintenanceTips: value);
    }).onError((error, stackTrace) {});
  }

  //
  void _fetchMarketTipsConfig() {
    _apiServer?.marketTipsConfig(symbol: _symbol).then((value) {
      _stateNotifier.updateMarketTipsConfig(value);
    });
  }

  /// 合约广告
  Future<void> _fetchBannerAd() async {
    MSXHomeRepository().getAppFloatAd(code: "1005").then((value) {
      ref.read(futuresAdProvider.notifier).update((state) => value);
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  /// 用户阶梯费率
  void _fetchStepRate() {
    if (_isLogin) {
      _apiServer!.userStepRate().then((value) {
        _stateNotifier.updateStepRateM(value);
      });
    }
  }

  /// 资金费率
  void _fetchFundRate() {
    _apiServer!.symbolFundRate(symbol: _symbol).then((value) {
      _stateNotifier.updateFundRateM(value);
    });
  }

  /// 体验金配置
  void _fetchUserBonusConfig() {
    final isSimType = (widget.coinType == MSXKlineMarketType.simUType ||
        widget.coinType == MSXKlineMarketType.simCType);
    if (isSimType &&
        MSXUserInfoManager().isLogin() &&
        ref.read(openFutureProvider).simIsOpen == true) {
      // if (MSXUserInfoManager().isLogin() && widget.coinType.isOpenFuture == true) {
      _apiServer!.getMockBonusConfig().then((value) {
        _stateNotifier.updateBonusConfigList(value);
      });
    }
  }

  /// 可用体验金券
  void _fetchUserValidCoupon() {
    if (_isLogin) {
      _apiServer!.validCoupons(symbol: _symbol).then((value) {
        _stateNotifier.updateValidCouponList(value);
        bool flag = value.isNotEmpty;
        setState(() {
          _isShowValidCoupons = flag;
        });
      });
    }
  }

  /// 指数价格
  void _fetchIndexPrice() {
    _apiServer!.oneIndexPrice(symbol: _symbol).then((value) {
      _stateNotifier.updateIndexPrice(value);
    });
  }

  /// 所有标记价格
  void _fetchAllMarkPrice() {
    _apiServer!.allMarkPrice().then((value) {
      _stateNotifier.updateAllMarkPriceList(value);
    });
  }

  /// 标记价格
  void _fetchMarkPrice() {
    _apiServer!.oneMarkPrice(symbol: _symbol).then((value) {
      _stateNotifier.updateMarkPrice(value);
    });
  }

  /// 单个交易对的行情(最新价)
  void _fetchTicker() {
    _apiServer!.symbolTicker(symbol: _symbol).then((value) {
      if (value == null) {
        return;
      }
      _stateNotifier.updateTicker(value);
      final price = value.c.decimal
          .formatString(digits: _symbolM?.pricePrecision ?? 1)
          .removeGroupingSeparator()
          .toString();
      MSXFuturesState state =
          ref.read(futuresStateProvider(type: widget.coinType));
      if (state.priceInputFillValue.isNullOrEmpty) {
        _stateNotifier.updatePriceInputFillValue(price, false);
      }
    });
  }

  /// 单个币种余额
  void _fetchCoinBalance() {
    if (_isLogin) {
      final coin =
          widget.coinType.isUBased ? _symbolM!.quoteCoin : _symbolM!.baseCoin;
      _apiServer!.coinBanlance(coin: coin).then((value) {
        _stateNotifier.updateBalanceM(value);
      });
    }
  }

  /// 交易对的杠杆分层
  void _fetchSymbolLeverList() {
    _apiServer!.symbolLeverBracket(symbol: _symbol).then((value) {
      _stateNotifier.updateSymbolLeverList(value.leverageBrackets);
    });
  }

  /// 所有交易对的杠杆分层
  void _fetchAllLeverList() {
    _apiServer!.allSymbolLeverList().then((value) {
      _stateNotifier.updateAllLeverList(value);
    });
  }

  /// 持仓列表
  Future<void> _fetchAllPositionList() async {
    if (!_isLogin) {
      _stateNotifier.updateAllPositionList([]);
      return;
    }
    // final isHide = ref.read(hideOtherSymbolProvider);
    // final symbol = isHide ? _symbol : null;
    _apiServer!.allPositionList().then((value) {
      // List<MSXFuturesPositionModel> moreData = [];
      // for(int index = 0; index < 10; index ++) {
      //   moreData.addAll(value);
      // }
      final symbolList = value.map((e) => e.symbol).toList();

      /// 获取到所有持仓，订阅持仓ticker
      _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
      _stateNotifier.updateAllPositionList(value);
    });
  }

  /// 处理持仓列表优化
  Future<void> _dealPositionList() async {
    final allPositionList = kGlobalRef
        .read(futuresStateProvider(type: widget.coinType))
        .allPositionList;
    final symbolList = allPositionList.map((e) => e.symbol).toList();
    _startAllFollow(symbolList: symbolList);
    print("重新处理持仓列表  WS");
    // 延迟300毫秒请求持仓接口
    await Future.delayed(const Duration(milliseconds: 600));
    print("重新处理持仓列表  接口请求");
    _fetchAllPositionList();
  }

  /// 当前委托列表数据
  Future<void> _fetchAllEntrustList() async {
    if (!_isLogin) {
      _stateNotifier.updateAllLimitMarketEntrustList([]);
      _stateNotifier.updateAllStopPLEntrustList([]);
      _stateNotifier.updateAllPlanEntrustList([]);
      _stateNotifier.updateAllTrackOrdersList([]);
      return;
    }
    _fetchAllLimitMarketEntrustList();
    _fetchAllStopPLEntrustList();
    _fetchAllPlanEntrustList();
    _fetchAllTrackOrdersList();
  }

  /// 限价|市价列表
  void _fetchAllLimitMarketEntrustList() {
    _apiServer!.entrustList(state: "UNFINISHED", type: "ORDER").then((value) {
      _stateNotifier.updateAllLimitMarketEntrustList(value);
    });
  }

  /// 止盈止损列表
  void _fetchAllStopPLEntrustList() {
    _apiServer!.stopProfitLossList(state: "UNFINISHED").then((value) {
      _stateNotifier.updateAllStopPLEntrustList(value);
    });
  }

  /// 计划委托列表
  void _fetchAllPlanEntrustList() {
    _apiServer!.entrustList(state: "UNFINISHED", type: "ENTRUST").then((value) {
      _stateNotifier.updateAllPlanEntrustList(value);
    }).onError((error, stackTrace) {});
  }

  /// 踪委托列列表
  void _fetchAllTrackOrdersList() {
    _apiServer!.trackList(state: "UNFINISHED").then((value) {
      _stateNotifier.updateAllTrackOrdersList(value);
    }).onError((error, stackTrace) {});
  }

  /// 跟单员申请状态
  void _fetchLeaderApplyState() {
    if (!_isLogin) {
      var pageValues = MSXJCFuturesPageType.none.defaultSort;
      _stateNotifier.updateFuturesPageTypes(pageValues);
      _ensureTabControllerForPages(pageValues);
      return;
    }
    MSXCopyFuturesRepository.getLeaderApplyStatus().then((value) {
      final isLeader = value?.isLeader ?? false;
      ref.read(leaderApplyStateProvider.notifier).state = value?.value;
      var pageValues = MSXJCFuturesPageType.none.defaultSort;
      if (isLeader) {
        pageValues.add(MSXJCFuturesPageType.leader);
      }
      _stateNotifier.updateFuturesPageTypes(pageValues);
      _ensureTabControllerForPages(pageValues);
    });
  }

  /// 获取ADL信息（自动减仓）
  void _fetchPositionAdlList() {
    if (_isLogin) {
      _apiServer!
          .getPositionAdl(symbol: _symbol, welfareAccountVersion: true)
          .then((value) {
        _stateNotifier.updatePositionAdlList(value);
      });
    }
  }

  /// 接口获取当前用户返佣信息
  void _getProfileInfo() {
    if (_isLogin && _isMasterAccount) {
      _invitationRepository!.getProfileInfo().then((value) {
        _stateNotifier.updateProfileInfo(value!);
      }).onError((error, stackTrace) {});
    }
  }

  /// 请求所有余额
  void _fetchUserBalance() {
    if (_isLogin) {
      _apiServer!.allBanlanceList().then((value) {
        _stateNotifier.updateBalanceModelList(value);
      }).onError((error, stackTrace) {});
    }
  }

  /// 请求行情列表-用来获取最新价的
  void _fetchAllCoinTicker() {
    _apiServer!.allCoinTicker().then((value) {
      _stateNotifier.updateAllCoinTickerList(value);
    });
  }

  /// 获取所有的指数价格
  void _fetchAllIndexPrice() {
    _apiServer!.allIndexPrice().then((value) {
      _stateNotifier.updateAllIndexPriceList(value);
    });
  }

  /// 获取收藏列表
  void _getOptionalList() {
    if (widget.coinType.isDemoFutures()) {
      _apiServer!.collectionList().then((value) {
        _stateNotifier.updateOptionalList(value ?? []);
      });
    } else {
      _quotaServer!.getOptionalList().then((value) {
        final optionalSymbols =
            value?.map((e) => e.symbol ?? '').toList() ?? [];
        _stateNotifier.updateOptionalList(optionalSymbols);
      });
    }
  }

  // 点击高级按钮 设置止盈止损
  void _onTapSenior() {
    // 限价和只做maker委托，校验价格是否输入。价格未输入，弹出提示：请输入价格；
    final state = ref.read(futuresStateProvider(type: widget.coinType));
    final orderType = state.orderType;
    if (orderType == MSXFuturesOrderType.LIMIT ||
        orderType == MSXFuturesOrderType.POST_ONLY ||
        (orderType == MSXFuturesOrderType.TRIGGER &&
            state.isPlanMarketPrice == false)) {
      if (state.priceInputValue.decimal <= 0.decimal) {
        XCMToast.error(context.l10n().jc_enter_price);
        return;
      }
    }
    // 计划委托, 校验触发价
    if (orderType == MSXFuturesOrderType.TRIGGER &&
        state.triggerPriceInputValue.decimal <= 0.decimal) {
      XCMToast.error(context.l10n().jc_enter_trigger_price);
      return;
    }

    // 校验数量是否输入。数量若未输入，弹出提示：请输入数量；
    if (state.isCountValid(context) == false) {
      return;
    }
    // 当用户在下单页面输入止盈止损触发价后点击高级,在止盈止损弹窗中回显交易页面设置的止盈止损触发价
    final stopProvider = stopPLProvider(
        coinType: widget.coinType,
        stopPLType: MSXFuturesStopPLSettingsTabType.order);
    final stopPL = ref.read(stopProvider);
    if (stopPL.pTriggerNormalPrice.decimal > 0.decimal) {
      ref.read(stopProvider.notifier).update(
          (state) => state.copyWith(pTriggerPrice: stopPL.pTriggerNormalPrice));
    }
    if (stopPL.lTriggerNormalPrice.decimal > 0.decimal) {
      ref.read(stopProvider.notifier).update(
          (state) => state.copyWith(lTriggerPrice: stopPL.lTriggerNormalPrice));
    }
    // 未设置高级数据时，初始化价格类型
    if (stopPL.isHighSettings == false) {
      stopPL.initPriceType();
      ref
          .read(stopProvider.notifier)
          .update((state) => state.copyWith(isBuyLong: true));
    }
    showStopPLSettingDialog(context: context, coinType: widget.coinType);
  }

  /// 下单确认弹窗
  void _onTapAddOrder(bool isBuy) async {
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: context.l10n().creat_password_tips,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().go_create,
          positiveOnPressed: () {
            context.popHybrid();
            MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
          });
      return;
    }

    MSXFuturesState state =
        ref.read(futuresStateProvider(type: widget.coinType));
    // 是否开通合约
    if (widget.coinType.isOpenFuture != true) {
      validIsOpenFutures(context, state.symbolM, coinType: widget.coinType);
      return;
    } else if (_symbolM?.isInnovation == true) {
      // 创新区的校验是否同意风险协议
      final res = await validIsOpenFutures(context, state.symbolM,
          coinType: widget.coinType);
      if (res == false) {
        return;
      }
    }
    if (!mounted) {
      return;
    }
    // 校验价格、数量、保证金
    if (state.isPriceValid(context, isBuy: isBuy) == false) {
      return;
    }
    if (state.isCountValid(context) == false) {
      return;
    }
    if (state.isCostMarginsValid(context,
            isBuy: isBuy, coinType: widget.coinType) ==
        false) {
      return;
    }
    if (state.isNominalValid(context, isBuy: isBuy) == false) {
      return;
    }
    // 校验止盈止损
    if (state.isStopPLValid(context, isBuy: isBuy, coinType: widget.coinType) ==
        false) {
      return;
    }
    // 校验跟踪委托
    if (state.trackOrderValid(context) == false) {
      return;
    }
    // 判断是否弹确认窗口
    if (state.orderType == MSXFuturesOrderType.LIMIT ||
        state.orderType == MSXFuturesOrderType.POST_ONLY) {
      final isOn = MSXMMKVUtil.getBool(kFuturesSettingsLimitOrderIsOn);

      if (isOn == false) {
        _fetchAddOrder(isBuy);
        return;
      }
    }
    if (state.orderType == MSXFuturesOrderType.MARKET) {
      final isOn = MSXMMKVUtil.getBool(kFuturesSettingsMarketOrderIsOn);
      if (isOn == false) {
        _fetchAddOrder(isBuy);
        return;
      }
    }
    if (state.orderType == MSXFuturesOrderType.TRIGGER) {
      final isOn = MSXMMKVUtil.getBool(kFuturesSettingsPlanOrderIsOn);

      if (isOn == false) {
        _fetchAddOrder(isBuy);
        return;
      }
    }
    if (state.orderType == MSXFuturesOrderType.TRACKING) {
      final isOn = MSXMMKVUtil.getBool(kFuturesSettingsTrackOrderIsOn);
      if (isOn == false) {
        _fetchAddOrder(isBuy);
        return;
      }
    }
    if (!mounted) return;
    showOrderConfirmSheet(
      context,
      coinType: widget.coinType,
      isBuy: isBuy,
      confirmTap: () {
        Navigator.of(context).pop();
        _fetchAddOrder(isBuy);
      },
    );
  }

  /// 请求下单接口
  void _fetchAddOrder(bool isBuy) {
    MSXAdjustManager().setAdjustEvent(MSXAdjustCode().trade, MSXAdEventType.Other);
    MSXFuturesState state =
        ref.read(futuresStateProvider(type: widget.coinType));
    final sideType = state.orderSide;
    final orderType = state.orderType;
    final strategyType = state.strategyType;
    final newestPrice = state.tickerM.c;
    final price = state.priceInputValue.decimal.toString();

    if (!_isLogin) {
      pushToLogin();
      return;
    }
    // 买卖方向
    String orderSide = isBuy ? "BUY" : "SELL";
    // 仓位方向和类型
    String positionSide = "";
    String positionEventSide = "";
    var longShortType = MSXLongShortDirection.LONG;
    if (sideType == MSXPositionDirection.OPEN && isBuy) {
      positionSide = "LONG";
      positionEventSide = '买入开多';
    } else if (sideType == MSXPositionDirection.OPEN && !isBuy) {
      positionSide = "SHORT";
      longShortType = MSXLongShortDirection.SHORT;
      positionEventSide = '卖出开空';
    } else if (sideType == MSXPositionDirection.CLOSE && isBuy) {
      positionSide = "SHORT";
      longShortType = MSXLongShortDirection.SHORT;
      positionEventSide = '买入平空';
    } else if (sideType == MSXPositionDirection.CLOSE && !isBuy) {
      positionSide = "LONG";
      positionEventSide = '卖出平多';
    }
    // 订单生效方式
    var timeInForce = strategyType.title;
    if (orderType == MSXFuturesOrderType.MARKET) {
      timeInForce = "IOC";
    } else if (orderType == MSXFuturesOrderType.POST_ONLY) {
      timeInForce = "GTX";
    }
    // 跟踪委托
    MSXLongShortDirection direction =
        isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    MSXLeverageType leverType = state.getLeverType(direction);
    // count转为张数
    final zhang = ref
        .read(futuresStateProvider(type: widget.coinType))
        .getZhang(longShortType);
    // 止盈止损数据
    final isEnabledStopPL = _isSelectedTpSl;
    final stopState = ref.read(stopPLProvider(
        coinType: widget.coinType,
        stopPLType: MSXFuturesStopPLSettingsTabType.order));
    MSXEventsTrackUtil.track(futuresOrderSubmitClick, properties: {
      'contract_type': widget.coinType.eventTrackType,
      'symbol': _symbol,
      'order_type': orderType.eventName(),
      'trade_direction': positionEventSide,
      'position_type': leverType.positionEventType,
      'trade_rate': state.sliderValue,
      'price': price,
      'quantity': zhang.toInt(),
      'is_profit_loss': isEnabledStopPL,
      'loss_trigger_price':
          isEnabledStopPL ? stopState.orderTabParams['triggerStopPrice'] : null,
      'profit_trigger_price': isEnabledStopPL
          ? stopState.orderTabParams['triggerProfitPrice']
          : null,
    });

    MSXUserBehaviorTracker().trackButtonClick('合约下单按钮点击，买入开多，卖出开空',
        screenName: '合约主页面',
        extraData: {
          'contract_name': _symbol,
          'trade_mode': orderType.eventName(),
          'trade_direction': positionEventSide,
          'position_type': leverType.positionEventType,
          'trade_rate': state.sliderValue,
          'commission_price': price,
          'commission_number': zhang.toInt(),
          'is_profit_loss': isEnabledStopPL,
          'loss_trigger_price': isEnabledStopPL
              ? stopState.orderTabParams['triggerStopPrice']
              : null,
          'profit_trigger_price': isEnabledStopPL
              ? stopState.orderTabParams['triggerProfitPrice']
              : null,
          'activationPrice': state.activationPrice.decimal == 0.decimal
              ? null
              : state.activationPrice,
        });
    // 下单接口
    if (orderType == MSXFuturesOrderType.TRIGGER) {
      // 计划委托
      final triggerPrice = state.triggerPriceInputValue.decimal;
      final lastPrice = newestPrice.decimal;
      /* 委托类型：
      TAKE_PROFIT(止盈限价单)；STOP(止损限价单)；TAKE_PROFIT_MARKET（止盈市价单）；
      STOP_MARKET（止损市价单）；TRAILING_STOP_MARKET（跟踪止损单）
      */
      var entrustType = "";
      if (state.isPlanMarketPrice && isBuy) {
        entrustType =
            (triggerPrice < lastPrice) ? "TAKE_PROFIT_MARKET" : "STOP_MARKET";
      } else if (state.isPlanMarketPrice && !isBuy) {
        entrustType =
            (triggerPrice < lastPrice) ? "STOP_MARKET" : "TAKE_PROFIT_MARKET";
      } else if (!state.isPlanMarketPrice && isBuy) {
        entrustType = (triggerPrice < lastPrice) ? "TAKE_PROFIT" : "STOP";
      } else if (!state.isPlanMarketPrice && !isBuy) {
        entrustType = (triggerPrice < lastPrice) ? "STOP" : "TAKE_PROFIT";
      }
      // 触发价类型
      final triggerPriceType = state.priceType.triggerPriceType;
      // 止盈止损参数
      var stopPLParams = stopState.orderTabParams;
      final stopPLTriggerPriceType = stopPLParams["triggerPriceType"];
      if (stopPLTriggerPriceType.isNotNullOrEmpty) {
        stopPLParams.remove("triggerPriceType");
        stopPLParams["delegateTriggerPriceType"] = stopPLTriggerPriceType ?? "";
      }
      MSXLoading.show();
      _apiServer!
          .createPlanOrder(
        symbol: _symbol,
        entrustType: entrustType,
        orderSide: orderSide,
        origQty: "$zhang",
        positionSide: positionSide,
        timeInForce: state.isPlanMarketPrice ? "IOC" : "GTC",
        stopPrice: state.triggerPriceInputValue,
        triggerPriceType: triggerPriceType,
        price: state.isPlanMarketPrice ? null : price,
        stopPLParams: (isEnabledStopPL && sideType == MSXPositionDirection.OPEN)
            ? stopPLParams
            : null,
      )
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().delegated_successfully);
        _dealPositionList();
        // _loadPositionAreaData(delayMS: 1000); //不调http，处理ws逻辑
        /// 下单成功
        eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      }).onError((error, stackTrace) {
        _dealPositionList();
        MSXLoading.dismiss();
      });
    } else if (orderType == MSXFuturesOrderType.TRACKING) {
      // 触发价类型
      final triggerPriceType = state.activationPriceType.triggerPriceType;

      Decimal callbackVal = state.callbackVal.decimal;
      Decimal activationPrice = state.activationPrice.decimal;
      MSXLoading.show();
      _apiServer!
          .createTrackOrder(
        symbol: _symbol,
        callback: state.trackType.callbackType,
        orderSide: orderSide,
        origQty: "$zhang",
        positionSide: positionSide,
        positionType: leverType.positionType,
        triggerPriceType: triggerPriceType,
        callbackVal: "$callbackVal",
        activationPrice:
            activationPrice == 0.decimal ? null : "$activationPrice",
      )
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().delegated_successfully);
        _dealPositionList();

        /// 下单成功
        eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      }).onError((error, stackTrace) {
        _dealPositionList();
        MSXLoading.dismiss();
      });
    } else {
      // 接口: 限价单/市价单/maker
      MSXLoading.show();
      print("平仓 position_page_list");
      _apiServer!
          .createOrder(
        symbol: _symbol,
        orderSide: orderSide,
        orderType: orderType == MSXFuturesOrderType.MARKET ? "MARKET" : "LIMIT",
        price: price,
        origQty: "$zhang",
        positionSide: positionSide,
        timeInForce: timeInForce,
        stopPLParams: (isEnabledStopPL && sideType == MSXPositionDirection.OPEN)
            ? stopState.orderTabParams
            : null,
      )
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().delegated_successfully);
        _dealPositionList();

        /// 下单成功
        eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      }).onError((error, stackTrace) {
        _dealPositionList();
        MSXLoading.dismiss();
      });
    }
  }

  /// 直接用这个方法引入现货交易的页面组件
  Widget _getBody() {
    final safeAreaPadding = MediaQuery.of(context).padding;
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: Column(
        children: [
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          MSXTradeAnnouncementWidget(
            announcements: _acivityList,
            onClose: () {
              MSXNotificationPopularActivityUtils()
                  .closeAllLetterNotice(2, _acivityList);
              _acivityList = [];
              setState(() {});
            },
            onAnnouncementClickCallback: (announce) {
              MSXNotificationPopularActivityUtils()
                  .closeLetterNotice(2, announce);
              _acivityList.remove(announce);
              MSXEventsTrackUtil.track(futuresAnnouncementClick, properties: {
                'announcement_id': announce.id,
                'contract_type': MSXKlineMarketType.uType.eventTrackType
              });
              setState(() {});
            },
          ),
          MSXMainTipsWarningWidget(content: _maintenanceTips?.content),
          // 币种 K线 更多
          MSXJCFuturesHeadMarketWidget(
              coinType: widget.coinType,
              isShowPowerSubsidy: _isShowFutureSubsidy,
              openFuturesDrawer: (coinType) async {
                /// 显示侧边栏
                widget.openFuturesDrawer(coinType);
                MSXFuturesSymbolModel? result =
                    await MSXMarketFuture.openSpotDrawer(
                  context: context,
                );
                if (result != null) {
                  _symbolChangeController.changeFuturesSymbol(result);
                }
              },
              jcMiniKlinePosition: _jcMiniKlinePosition,
              miniKlineExpand: miniKlineExpand,
              onMiniKlineClick: (expand) {
                MSXUserBehaviorTracker()
                    .trackButtonClick('MineKline按钮点击', screenName: '合约主页面');
                setState(() {
                  miniKlineExpand = expand;
                });
              }),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  children: [
                    // 交易区和列表
                    Expanded(
                      child: Stack(
                        children: [
                          SmartRefresher(
                            controller: _refreshController!,
                            enablePullUp: false,
                            enablePullDown: true,
                            onRefresh: () async {
                              //重置暂未开通合约状态
                              widget.coinType.setIsRefuseOpenFuture(false);
                              _refreshData();
                              await Future.delayed(const Duration(seconds: 2));
                              _refreshController!.refreshCompleted();
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      Visibility(
                                        visible: _jcMiniKlinePosition ==
                                                MSXJCMiniKlinePosition.top &&
                                            miniKlineExpand,
                                        child: MSXMiniKlineWidget(
                                          controller: _miniKlineController!,
                                          marketType: widget.coinType.value,
                                          symbol: _symbol,
                                          isOpen: true,
                                          isTop: true,
                                          onCrossLinePriceChange: (value) {
                                            if (_canClickInputPrice &&
                                                value != null) {
                                              Future.delayed(const Duration(
                                                      milliseconds: 100))
                                                  .then((_) {
                                                String price = value.decimal
                                                    .formatString(
                                                        digits: _symbolM
                                                                ?.pricePrecision ??
                                                            1)
                                                    .removeGroupingSeparator()
                                                    .toString();
                                                _stateNotifier
                                                    .updatePriceInputFillValue(
                                                        price, true);
                                              });
                                            }
                                          },
                                          onMiniKlineClose: () {
                                            setState(() {
                                              miniKlineExpand = false;
                                            });
                                          },
                                        ),
                                      ),
                                      // 交易区
                                      _getOrderFormAndBookStackView(),
                                      // 市场提示
                                      _getMarketTipsView(),
                                      // 合约广告位
                                      const MSXFuturesBannerWidget(),

                                      /// 合约补贴计划
                                      MSXFuturesSubisidyView(
                                        isShowFutureSubsidy:
                                            _isShowFutureSubsidy,
                                        bannerList: bannerList,
                                        trailingClose: () {
                                          MSXTradePageBannerUtils()
                                              .closeAllBanner(2, bannerList);
                                          setState(() {
                                            bannerList = [];
                                          });
                                        },
                                        onBannerClick: (banner) {
                                          MSXTradePageBannerUtils()
                                              .closeBanner(2, banner);
                                          bannerList.remove(banner);
                                          setState(() {});
                                        },
                                      ),
                                      // TabBar头部
                                      MSXJCFuturesTradeTabWidget(
                                        tabController: _tabController,
                                      ),
                                    ],
                                  ),
                                ),
                                _getTabBarView(),
                                // 底部让出80导航栏高度，避免滑到底部展示不全
                                SliverToBoxAdapter(child: SizedBox(height: 80)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 底部K线浮窗
          _jcMiniKlinePosition == MSXJCMiniKlinePosition.bottom
              ? Padding(
                  padding: EdgeInsets.only(
                      bottom: widget.coinType.isDemoFutures()
                          ? safeAreaPadding.bottom
                          : 80),
                  child: MSXMiniKlineWidget(
                    controller: _miniKlineController!,
                    marketType: widget.coinType.value,
                    symbol: _symbol,
                    onCrossLinePriceChange: (value) {
                      if (_canClickInputPrice && value != null) {
                        Future.delayed(const Duration(milliseconds: 100))
                            .then((_) {
                          String price = value.decimal
                              .formatString(
                                  digits: _symbolM?.pricePrecision ?? 1)
                              .removeGroupingSeparator()
                              .toString();
                          _stateNotifier.updatePriceInputFillValue(price, true);
                        });
                      }
                    },
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  /// 获取合约下面的列表
  Widget _getTabBarView() {
    final futuresPageTypes = List<MSXJCFuturesPageType>.from(
      ref.read(futuresStateProvider(type: widget.coinType)).futuresPageTypes,
    );
    // 币本位只有持仓和委托
    if (widget.coinType.isCBased || widget.coinType.isDemoFutures()) {
      if (futuresPageTypes.contains(MSXJCFuturesPageType.leader)) {
        // 如果包含，删除 MSXJCFuturesPageType.leader
        futuresPageTypes.remove(MSXJCFuturesPageType.leader);
      }
    }
    final isLeader = isLeaderFromleaderApplyState();
    if (!isLeader) {
      // 如果包含，删除 MSXJCFuturesPageType.leader
      futuresPageTypes.remove(MSXJCFuturesPageType.leader);
    }
    if (_tabIndex >= _tabController.length) {
      _tabIndex = 0;
    }
    _ensureTabControllerLength(futuresPageTypes.length);
    if (futuresPageTypes.isEmpty) {
      return const SizedBox();
    }
    if (_tabIndex >= futuresPageTypes.length || _tabIndex < 0) {
      _tabIndex = 0;
      if (mounted && _tabController.index != _tabIndex) {
        _tabController.index = _tabIndex;
      }
    }
    final MSXJCFuturesPageType pageType = futuresPageTypes[_tabIndex];

    if (pageType == MSXJCFuturesPageType.position) {
      /// 持仓
      return MSXJCFuturesPositionPageWidget(
        coinType: widget.coinType,
        symbolChangeCallBack: (symbol) {
          _changeSymbolData(symbol: symbol);
          _scrollController?.jumpTo(0);
        },
        closePositionCallback: (symbol, side) {
          /// 平仓按钮
          if (symbol == null) {
            // 全部平仓
            closeList.clear();
            closeList.addAll(ref
                .read(futuresStateProvider(type: widget.coinType))
                .allPositionList
                .filter((item) => item.positionSize.decimal > Decimal.zero));
          } else {
            // 单个平仓
            closeList.clear();
            var position = ref
                .read(futuresStateProvider(type: widget.coinType))
                .allPositionList
                .firstWhereOrNull((item) =>
                    item.symbol == symbol && // 交易对匹配
                    item.positionSide == side && // 多空匹配
                    item.positionSize.decimal > 0.decimal); // 仓位>0
            if (position != null) {
              closeList.add(position);
            }
          }
          closeNum = 0;
          _dealPositionList();
        },
        dealPosition: () async {
          final allPositionList = kGlobalRef
              .read(futuresStateProvider(type: widget.coinType))
              .allPositionList;
          final symbolList = allPositionList.map((e) => e.symbol).toList();
          _startAllFollow(symbolList: symbolList);
          print("重新处理持仓列表  WS");
          // 延迟300毫秒请求持仓接口
          await Future.delayed(const Duration(milliseconds: 600));
          print("重新处理持仓列表  接口请求");
          _fetchAllPositionList();
        },
      );
    } else if (pageType == MSXJCFuturesPageType.orders) {
      /// 当前委托
      return MSXJCFuturesCurrentDelegationPageWidget(
        coinType: widget.coinType,
        symbolChangeCallBack: (symbol) {
          _changeSymbolData(symbol: symbol);
          _scrollController?.jumpTo(0);
        },
      );
    }
    else if (pageType == MSXJCFuturesPageType.coupons) {
      return MSXFuturesCouponsTabSliver(
        key: ValueKey('futures_coupons_tab_${widget.coinType.value}'),
        coinType: widget.coinType,
        symbol: ref
            .read(futuresStateProvider(type: widget.coinType))
            .symbolM
            .symbol,
      );
    }
    // else if (pageType == MSXJCFuturesPageType.leader) {
    //   /// 当前带单
    //   return MSXJCFuturesCurrentTrackingPageWidget(
    //     copyTradeStatus: MSXCopyTradeStatus.leader,
    //     coinType: widget.coinType,
    //     symbolChangeCallBack: (symbol) {
    //       _changeSymbolData(symbol: symbol);
    //     },
    //   );
    // }
    else {
      return const SizedBox();
    }
  }

  // 市场提示内容
  Widget _getMarketTipsView() {
    return Consumer(builder: (context, ref, child) {
      final config = ref.watch(futuresStateProvider(type: widget.coinType)
          .select((v) => v.marketTipsConfig));
      bool isShow =
          _isShowMarketTips && (config.tipsType == 2 || config.tipsType == 3);
      bool isMore = config.link.isNotNullOrEmpty;
      // if (kDebugMode) {
      //   isShow = true;
      // }
      return Visibility(
        visible: isShow,
        child: Container(
          padding:
              const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 12),
          decoration: BoxDecoration(
            color: context.cvColors().mainA10,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsMainAlert,
                height: 20,
                width: 20,
              ),
              const SizedBox(
                width: 7,
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: context.h4().copyWith(
                          color: context.cvColors().main,
                          fontWeight: FontWeight.w400,
                          height: 15.24 / 12,
                        ),
                    children: [
                      TextSpan(
                        text: config.content ?? "",
                      ),
                      if (isMore)
                        TextSpan(
                          text: context.l10n().learn_more,
                          style: const TextStyle(
                            fontWeight: MSXFontWeightXT.medium,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              pushToWebView(url: config.link);
                            },
                        ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _isShowMarketTips = false;
                  });
                },
                child: Image.asset(
                  width: 14,
                  height: 14,
                  context.asset(
                      MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // 下单区和盘口区
  Widget _getOrderFormAndBookStackView() {
    const double spaceSize = 16;
    final screenWidth = MediaQuery.of(context).size.width;
    // double tradeFormStackWidth = (screenWidth * 198) / 375;
    // double tradeFormBookWidth =
    //     screenWidth - spaceSize * 3 - tradeFormStackWidth;
    double tradeFormStackWidth = (screenWidth * 198) / 375;
    double tradeFormBookWidth =
        screenWidth - spaceSize * 3 - tradeFormStackWidth;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Row(
        textDirection: _orderLayoutType == MSXJCOrderLayoutType.left
            ? ui.TextDirection.ltr
            : ui.TextDirection.rtl,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: spaceSize,
          ),
          Expanded(
              flex: 99,
              child:
                  _orderLeftWidget(tradeFormStackWidth: tradeFormStackWidth)),
          const SizedBox(width: 16),
          Expanded(
              flex: 73,
              child: _orderRightWidget(tradeFormBookWidth: tradeFormBookWidth)),
          const SizedBox(
            width: spaceSize,
          ),
        ],
      ),
    );
  }

  /// 面板高度
  double _panelHeight = 375;

  /// 左边下单的区域
  Widget _orderLeftWidget({
    required double tradeFormStackWidth,
  }) {
    return SizedBox(
      width: tradeFormStackWidth,
      child: PreferredSize(
        preferredSize: Size.fromHeight(_panelHeight),
        child: MSXJCFuturesTradeFormStackWidget(
          onRealHeightChange: (height) {
            setState(() {
              _panelHeight = height;
            });
          },
          width: tradeFormStackWidth,
          coinType: widget.coinType,
          isShowForbid: _isShowForbid,
          isShowValidCoupons: _isShowValidCoupons,
          orderLayoutType: _orderLayoutType,
          tpSlCallBack: (isSelected) {
            setState(() {
              // 关闭止盈止损时清空数据
              if (!isSelected) {
                ref
                    .read(stopPLProvider(
                            coinType: widget.coinType,
                            stopPLType: MSXFuturesStopPLSettingsTabType.order)
                        .notifier)
                    .state = MSXFuturesStopPLState.init();
              }
              _stateNotifier.updateIsEnabledProfitLoss(isSelected);
              _isSelectedTpSl = isSelected;
            });
          },
          activatePriceBack: (isSelected) {
            setState(() {
              _stateNotifier.updateIsSelectedActivatePrice(isSelected);
              _isSelectedActivatePrice = isSelected;
              _isSelectedTpSl = false;
            });
          },
          orderTypeCallback: (orderType) {
            setState(() {
              _isSelectedTpSl = false;
              _stateNotifier.updateIsEnabledProfitLoss(false);
            });
          },
          unitCallBack: () {
            showUnitSettingDialog(context: context, coinType: widget.coinType);
          },
          longShortCallBack: (v) {
            if (!_isLogin) {
              pushToLogin();
              return;
            }
            final lsType = v == MSXJCStoreType.longStore
                ? MSXLongShortDirection.LONG
                : MSXLongShortDirection.SHORT;
            ref.read(longshortProvider.notifier).state = lsType;
            Navigator.of(context).push(MaterialPageRoute(
              builder: (b) {
                final fState =
                    ref.read(futuresStateProvider(type: widget.coinType));
                final p = fState.allPositionList.firstWhereOrNull((e) =>
                    e.positionSide == lsType.value &&
                    e.symbol == _symbol &&
                    e.welfareAccount == false);
                return MSXFuturesAdjustLeverPage(
                  coinType: widget.coinType,
                  longShortType: lsType,
                  symbolM: fState.symbolM,
                  positionM: p,
                );
              },
            ));
          },
          seniorCallBack: () {
            MSXUserBehaviorTracker()
                .trackButtonClick('止盈止损高级/编辑按钮点击', screenName: '合约主页面');
            _onTapSenior();
          },
          openCloseCallBack: (value) {
            _stateNotifier.updateOrderSide(value);
            setState(() {
              _isSelectedTpSl = false;
              _orderSide = value;
            });
          },
          addOrderCallback: (isBuy) {
            //合约买卖的点击事件
            MSXAdjustManager().setAdjustEvent(
                MSXAdjustCode().contractSubmission, MSXAdEventType.Other);
            _onTapAddOrder(isBuy);
          },
        ),
      ),
    );
  }

  /// 右边的盘口数据、开盘倒计时、暂停交易逻辑
  Widget _orderRightWidget({
    required double tradeFormBookWidth,
  }) {
    if (!_isOpenSoon) {
      // 是否显示开盘倒计时
      return SizedBox(
        width: tradeFormBookWidth,
        height: _panelHeight,
        child: MSXJCFuturesOpenSoonWidget(
          symbol: _symbol,
          width: tradeFormBookWidth,
          currentTime: _currentTime,
          endTime: _openTime,
          complete: () {
            setState(() {
              _isOpenSoon = true;
            });
          },
        ),
      );
    } else if (_isInSettlement) {
      // 是否显示交割结算中
      return SizedBox(
        width: tradeFormBookWidth,
        height: _panelHeight,
        child: const MSXJCFuturesSettlementView(),
      );
    } else {
      return SizedBox(
          width: tradeFormBookWidth,
          height: _panelHeight,
          child: MSXJCFuturesTradeBookStackWidget(
            width: tradeFormBookWidth,
            tradeFormHeight: _panelHeight,
            coinType: widget.coinType,
            isShowForbid: _isShowForbid,
            isShowValidCoupons: _isShowValidCoupons,
            orderLayoutType: _orderLayoutType,
            fetchSettleTimeCallBack: () {
              Future.delayed(const Duration(seconds: 2))
                  .then((value) => _fetchFundRate());
            },
          ));
    }
  }

  /// 合并带单/跟单的ws数据
  List<MSXFuturesLeaderOrderModel> _mergeCopyTradeWsData(
      List<MSXFuturesLeaderOrderModel> oldList, MSXFuturesLeaderOrderModel data) {
    final m = data;
    var newList = oldList
        .map((e) => MSXFuturesLeaderOrderModel.fromMap(e.toMap()))
        .toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (old.orderId == m.orderId) {
        found = true;
        if (m.positionSize <= 0) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.positionSize > 0) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }
    return newList;
  }

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data) {
    final m = MSXFuturesBalanceModel.fromBalance(data);
    _stateNotifier.updateBalanceM(m);
  }

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data) {
    // 全部平仓时，U本位页面会收到币本位的数据，需要拦截
    if (data.underlyingType != _symbolM?.underlyingType) {
      return;
    }

    final oldList =
        ref.read(futuresStateProvider(type: widget.coinType)).allPositionList;
    final m = MSXFuturesPositionModel.fromPosition(data);
    // 更改引用创建纯新列表
    var newList =
        oldList.map((e) => MSXFuturesPositionModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (old.symbol == m.symbol &&
          old.positionSide == m.positionSide &&
          old.welfareAccount == m.welfareAccount) {
        found = true;
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found) {
      // 体验金放最前面
      if (m.welfareAccount) {
        newList = [m, ...newList];
      } else if (m.symbol == _symbol) {
        newList = [m, ...newList];
      } else {
        newList = [...newList, m];
      }
    }
    if (newList.isEmpty) {
      newList = [];
    }
    _stateNotifier.updateAllPositionList(newList);
    // 平仓盈利计算
    if (closeList.isNotEmpty) {
      // 用户触发平仓
      var closeItem = closeList.firstWhereOrNull((item) {
        return item.symbol == m.symbol && // 交易对匹配
            item.positionSide == m.positionSide && // 多空匹配
            m.closeOrderSize.decimal == Decimal.zero; // 仓位变为0
      });
      if (closeItem != null) {
        closeNum++;
      }
      // 触发的平仓的仓位已全部平仓完毕
      if (closeNum == closeList.length) {
        final value = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
        MSXJCFuturesShareModel shareBean;
        if (closeNum > 1) {
          // 多仓
          shareBean = shareModelList(ref, context,
              coinType: widget.coinType,
              priceType: MSXJCCoinSelectedPrice.fromInt(value) ??
                  MSXJCCoinSelectedPrice.NEW,
              modelList: closeList);
        } else {
          // 单仓
          shareBean = showShareDialogDelData(
              ref,
              context,
              widget.coinType,
              MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW,
              closeList.first);
        }
        // 收益率大于0才显示提示
        if (shareBean.rawRoi > 0) {
          final isShow = MSXMMKVUtil.getBool(profitAlertsIsOn);
          if (isShow ?? true) {
            showPreShareDialog(
              context: context,
              bean: shareBean,
              type: closeNum > 1
                  ? MSXFuturesShareType.multiple
                  : MSXFuturesShareType.position,
            );
          }
        }
        closeList.clear();
      }
    }
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data) {
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allStopPLEntrustList;
    final m = MSXFuturesOrderModel.fromProfitOrder(data);
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (old.profitId == m.profitId) {
        found = true;
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }
    _stateNotifier.updateAllStopPLEntrustList(newList);
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data) {
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allLimitMarketEntrustList;
    final m = MSXFuturesOrderModel.fromOrder(data);
    m.type = "ORDER";
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (old.id == m.id) {
        found = true;
        if (m.needRemove || m.state == "FILLED") {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    // EasyDebounce.debounce(kDebounceFetchAllLimitMarketEntrustList, const Duration(seconds: 1), () {
    //   if (newList.isEmpty) return;
    //   _fetchAllLimitMarketEntrustList();
    // });
    _stateNotifier.updateAllLimitMarketEntrustList(newList);
  }

  // 用户当前带单
  @override
  void didReceiveFuturesUserLeaderOrderData(MSXFuturesLeaderOrderModel data) {
    final oldList = ref.read(leaderListProvider);
    final newList = _mergeCopyTradeWsData(oldList, data);
    ref.read(leaderListProvider.notifier).update((state) => newList);
  }

  @override
  void didReceiveFuturesUserLeaderOrderSummaryData(
      List<MSXFuturesLeaderOrderModel> list) {
    // final oldList = ref.read(leaderSummaryListProvider);
    // final newList = _mergeCopyTradeWsData(oldList, data);
    ref.read(leaderSummaryListProvider.notifier).update((state) => list);
  }

  @override

  /// 跟单子账号余额变化
  void didReceiveFuturesUserFollowBalanceData(MSXFuturesBalance data) {
    // TODO: implement didReceiveFuturesUserFollowBalanceData
  }

  // 用户当前跟单
  @override
  void didReceiveFuturesUserFollowOrderData(MSXFuturesLeaderOrderModel data) {
    final oldList = ref.read(followerListProvider);
    final newList = _mergeCopyTradeWsData(oldList, data);
    ref.read(followerListProvider.notifier).update((state) => newList);
  }

  /// 当前跟单仓位
  @override
  void didReceiveFuturesUserFollowOrderSummaryData(
      MSXFuturesLeaderOrderModel data) {}

  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data) {
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allPlanEntrustList;
    final m = MSXFuturesOrderModel.fromOrder(data);
    m.id = int.tryParse(m.entrustId) ?? 0;
    m.type = "ENTRUST";
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      // if (old.entrustId == m.entrustId) {
      // http数据无entrustId，使用id
      if (old.id == m.id) {
        found = true;
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    // EasyDebounce.debounce(kDebounceFetchAllPlanEntrustList, const Duration(seconds: 1), () {
    //   if (newList.isEmpty) return;
    //   _fetchAllPlanEntrustList();
    // });
    _stateNotifier.updateAllPlanEntrustList(newList);
  }

  /// 跟踪委托
  @override
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data) {
    // _stateNotifier.updateTrackEntrust(data);
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allTrackOrdersList;
    final m = data;
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (old.trackId == m.trackId) {
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        found = true;
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    // EasyDebounce.debounce(kDebounceFetchAllTrackOrdersList, const Duration(seconds: 1), () {
    //   if (newList.isEmpty) return;
    //   _fetchAllTrackOrdersList();
    // });
    _stateNotifier.updateAllTrackOrdersList(newList);
  }

  // MARK: - MSXFuturesHomeListener
  /// 资金费率
  @override
  void didReceiveFuturesFundRateData(MSXFuturesFundRate data, String symbol) {
    if (symbol == _symbol) {
      // final m = MSXFuturesFundRateModel.fromFundRate(data);
      // _stateNotifier.updateFundRateM(m);
      final oldModel =
          ref.read(futuresStateProvider(type: widget.coinType)).fundRateM;
      var newModel = MSXFuturesFundRateModel.fromMap(oldModel.toMap());
      newModel.fundingRate = data.rate?.toDouble() ?? 0;
      _stateNotifier.updateFundRateM(newModel);
    }
  }

  /// 指数价格
  @override
  void didReceiveFuturesIndexPriceData(
      MSXFuturesPriceModel data, String symbol) {
    if (symbol == _symbol) {
      _stateNotifier.updateIndexPrice(data);
    }
  }

  /// 标记价格
  @override
  void didReceiveFuturesMarkPriceData(MSXFuturesPriceModel data, String symbol) {
    if (symbol == _symbol) {
      _stateNotifier.updateMarkPrice(data);
    }
    _stateNotifier.updateAllMarkPriceList([data]);
  }

  /// ticker
  @override
  void didReceiveFuturesTickerData(MSXFuturesTickertModel data, String symbol) {
    if (symbol == _symbol) {
      _stateNotifier.updateTicker(data);
    }
  }

  /// 所有 ticker
  @override
  void didReceiveFuturesTickersData(List<MSXFuturesTickertModel> list) {
    _stateNotifier.updateAllCoinTickerList(list);
  }

  /// 成交记录
  @override
  void didReceiveFuturesTradeData(MSXFuturesTrade data, String symbol) {}
}
