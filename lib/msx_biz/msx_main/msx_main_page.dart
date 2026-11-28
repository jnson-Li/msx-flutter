import 'package:msx/msx_performance/msx_sentry_pages.dart';
import 'package:msx/msx_performance/msx_sentry_home_observer.dart';
import 'package:msx/msx_performance/msx_page_load_observer.dart';
import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_tab_host.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_route_resume_gate.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_home_view.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_futures_trade_announcements.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_events/msx_limit_time_deposit_event.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_quota/msx_quota_main_page.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_main.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_future_coupon_badge_service.dart';

/// 主底部导航 5 个 Tab 与站内资源位展示页面标识的一一映射配置
const List<MSXResourcePage> kMSXMainTabResourcePages = <MSXResourcePage>[
  MSXResourcePage.home,
  MSXResourcePage.market,
  MSXResourcePage.trade,
  MSXResourcePage.wallet,
  MSXResourcePage.assets,
];

/// APP 首页TAB
class MSXMainPage extends StatefulWidget {
  const MSXMainPage({super.key});

  @override
  State<MSXMainPage> createState() => MSXHomeViewState();
}

class MSXHomeViewState extends State<MSXMainPage>
    with SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  int _pageIndex = 0;
  late PageController _pageController;

  // 主页面路由当前是否处于可见顶层（压入子页面时置为 false，返回主页面时恢复 true）
  bool _isMainRouteVisible = true;

  /// 返回动画结束前不恢复主页面的可见标记和进入刷新。
  final MSXRouteResumeGate _routeVisibleGate = MSXRouteResumeGate();
  final MSXRouteResumeGate _visibleWorkGate = MSXRouteResumeGate();
  Animation<double>? _secondaryAnimation;

  // 当前打开的drawer的biz类型
  String currentDrawerBizType = '';

  //主要区分是现货还是etf
  int _tabIndex = 0;

  //
  MSXKlineMarketType currentDrawerCoinType = MSXKlineMarketType.uType;

  //
  late MSXSymbolChangeController symbolChangeController;

  // 侧边栏的类型
  MSXJCDrawerType drawerType = MSXJCDrawerType.drawerNoneType;

  int _lastBackClickTimeMS = 0;



  // StreamSubscription? _sub;

  final MSXHomeRepository _homeRepository = MSXHomeRepository();
  // 事件流在页面实例中固定，首页观察组件负责订阅与释放。
  late final _sentryIdentityChanges = eventBus.on<MSXUserLoginStatusEvent>();

  bool futureBanned = false;

  String ip = '';

  ///是否是限时任务
  bool isLimitTimeTaskCard = false;

  ///限时结束时间
  int limitTimeEndTime = 0;

  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  static const int _xcardPageIndex = kMSXMainXcardTabIndex;
  static const int _walletPageIndex = kMSXMainAssetsTabIndex;

  @override
  void didChangeDependencies() {
    _secondaryAnimation = ModalRoute.of(context)?.secondaryAnimation;
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _routeVisibleGate.cancel();
    _visibleWorkGate.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _pageIndex);
    symbolChangeController = MSXSymbolChangeController();
    _getBannedInfo();
    unawaited(MSXFuturesTradeAnnouncements.instance.prefetch());
    eventListener();
    // 在初始化状态中监听深度链接
    // _getInitialLink(context);
    // _subscribeLinks(context);
    setMethodCallHandler(context);

    // 初始化合约角标服务并获取数据
    if (_showFuturesTab) {
      _initFutureCouponBadgeService();
    }

    // 首帧只通知原生布局就绪，不切换 Tab。公共配置由启动流程预加载，
    // 交易页首次真实进入时再构建，避免虚假曝光和覆盖用户/深链导航。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HostAppInfoApi().flutterLoaded();
    });
  }

  /// 初始化合约角标服务
  void _initFutureCouponBadgeService() {
    // 确保服务已注册
    if (!Get.isRegistered<MSXFutureCouponBadgeService>()) {
      Get.put(MSXFutureCouponBadgeService());
    }
    // 获取角标数据
    MSXFutureCouponBadgeService.instance.fetchBadgeData();
  }

  void _getBannedInfo() {
    if (Platform.isIOS) {
      _homeRepository.getUserBeBanned().then((value) {
        setState(() {
          futureBanned = value?.black ?? false;
          ip = value?.ip ?? '';
        });
      });
    }
  }

  // // 打开侧边栏
  // void openDrawerWithType(
  //     MSXJCDrawerType type, String value, MSXKlineMarketType coinType) {
  //   setState(() {
  //     drawerType = type;
  //     // 交易
  //     if (currentDrawerBizType != value) {
  //       currentDrawerBizType = value;
  //     }
  //     // 合约
  //     if (currentDrawerCoinType != coinType) {
  //       currentDrawerCoinType = coinType;
  //     }
  //   });
  //   Scaffold.of(context).openDrawer();
  // }

  @override
  Widget build(BuildContext context) {
    return _getMainTab();
  }

  Widget _getMainTab() {
    return WillPopScope(
      /// Android 平台 2S 内再次点击返回键 把 APP 放置后台
      onWillPop: () async {
        if (Platform.isAndroid && !Navigator.of(context).canPop()) {
          final currentTime = DateTime.now().millisecondsSinceEpoch;
          if (currentTime - _lastBackClickTimeMS > 2000) {
            XCMToast.warning(context.l10n().click_double_exit);
            _lastBackClickTimeMS = currentTime;
            return false;
          }
          hostAppRepository.hostAppInfoApi.moveTaskToBackGround();
          return false;
        } else {
          return true;
        }
      },
      child: Stack(
        children: [
          Scaffold(
            drawerEnableOpenDragGesture: false,
            resizeToAvoidBottomInset: false,
            extendBody: false,
            appBar: null,

            // onDrawerChanged: (value) {
            //   if (value) {
            //     if (drawerType == MSXJCDrawerType.drawerTradeType) {
            //       //todo 暂时去掉部分埋点
            //       // FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Trade_Side_click);
            //     } else {
            //       //todo 暂时去掉部分埋点
            //       // FirebaseAnalyticsUtil.logEvent(
            //       //     FireBaseEnum.APP_Futures_Side_click);
            //     }
            //   }
            // },
            // drawer: _buildDrawer(),
            body: PageViewLifecycleWrapper(
              onLifecycleEvent: (event) {
                if (event == LifecycleEvent.visible || event == LifecycleEvent.push) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    // 返回刚开始时路由已经 visible，资源位和整页重建要等转场结束。
                    _routeVisibleGate.runWhenSettled(_secondaryAnimation, () {
                      if (!mounted || _isMainRouteVisible) return;
                      setState(() {
                        _isMainRouteVisible = true;
                      });
                    });
                  });
                } else if (event == LifecycleEvent.invisible ||
                    event == LifecycleEvent.pop) {
                  _routeVisibleGate.cancel();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _isMainRouteVisible) {
                      setState(() {
                        _isMainRouteVisible = false;
                      });
                    }
                  });
                }
              },
              child: Column(
                children: [
                  Expanded(
                    // 底部 5 个主 Tab 统一挂载站内资源位容器（弹窗 + 右下角悬浮球），按当前选中下标与路由可见态独立驱动
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        MSXResourceTabHost(
                          page: kMSXMainTabResourcePages[0],
                          isTabActive: _pageIndex == 0,
                          isRouteVisible: _isMainRouteVisible,
                          child: const Center(child: MSXHomeView()),
                        ),
                        MSXResourceTabHost(
                          page: kMSXMainTabResourcePages[1],
                          isTabActive: _pageIndex == 1,
                          isRouteVisible: _isMainRouteVisible,
                          child: const Center(child: MSXQuotaMainPage()),
                        ),
                        MSXResourceTabHost(
                          page: kMSXMainTabResourcePages[2],
                          isTabActive: _pageIndex == 2,
                          isRouteVisible: _isMainRouteVisible,
                          child: Center(
                            child: MSXMainTradePage(
                              openSpotDrawer: (value) {
                                setState(() {
                                  if (currentDrawerBizType != value.first.value) {
                                    currentDrawerBizType = value.first.value;
                                  }
                                  if (_tabIndex != value.second) {
                                    _tabIndex = value.second;
                                  }
                                  if (value.first == MSXBizType.onChain) {
                                    drawerType = MSXJCDrawerType.drawerOnChainType;
                                  } else {
                                    drawerType = MSXJCDrawerType.drawerTradeType;
                                  }
                                });
                              },
                              openFuturesDrawer: (MSXKlineMarketType coinType) {
                                setState(() {
                                  if (currentDrawerCoinType != coinType) {
                                    currentDrawerCoinType = coinType;
                                  }
                                  drawerType = MSXJCDrawerType.drawerFuturesType;
                                });
                              },
                              symbolChangeController: symbolChangeController,
                              futureBanned: futureBanned,
                              ip: ip,
                            ),
                          ),
                        ),
                        MSXResourceTabHost(
                          page: kMSXMainTabResourcePages[3],
                          isTabActive: _pageIndex == 3,
                          isRouteVisible: _isMainRouteVisible,
                          child: const Center(
                            child: MSXXcardMainPage(showBackIcon: false),
                          ),
                        ),
                        MSXResourceTabHost(
                          page: kMSXMainTabResourcePages[4],
                          isTabActive: _pageIndex == 4,
                          isRouteVisible: _isMainRouteVisible,
                          child: const Center(child: MSXWalletMainPage()),
                        ),
                      ].asMap().entries.map((entry) {
                        return MSXPageFirstFrame(
                          page:
                              '/main/${kMSXMainTabResourcePages[entry.key].apiValue}',
                          active:
                              _pageIndex == entry.key && _isMainRouteVisible,
                          // 五个主 Tab 分别计时，仅采集当前可见页面。
                          child: MSXSentryHomeObserver(
                            active:
                                _pageIndex == entry.key && _isMainRouteVisible,
                            performance: MSXSentryPages.tabs[entry.key],
                            identityChanges: _sentryIdentityChanges,
                            child: entry.value,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar:
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MSXHomeNavBarWidget(
                  tabs: buildMSXMainNavTabs(context),
                  onTap: (index) {
                    _selectTab(index);
                  },
                  currentIndex: _pageIndex,
                  loginRequiredTabIndices: kMSXMainLoginRequiredTabIndices,
                )
              ],
            ),
          ),
          // 合约角标浮动气泡
          // const MSXFutureCouponBadgeBubble(),
        ],
      ),
    );
  }

  void _selectTab(int i) {
    // 钱包（XCard）与资产两个底部 Tab 均要求已登录状态，未登录时统一跳转登录页
    if (kMSXMainLoginRequiredTabIndices.contains(i) &&
        !MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }

    // 底部tab点击埋点
    _trackBottomTabClick(i);

    // 先开启监控，再发布 Tab 事件，覆盖保活页面在下一帧之前发起的刷新。
    if (_isMainRouteVisible) {
      if (_pageIndex == i) {
        MSXSentryPages.tabs[i].reload();
      } else {
        MSXSentryPages.tabs[i].prepare();
      }
    }
    kGlobalRef.read(appNavIndexProvider.notifier).update((state) => i);
    setState(() {
      _pageIndex = i;
    });
    _pageController.jumpToPage(i);

    if (i == 0) {
      _refreshHomeData();
    } else if (i == 1) {
      eventBus.fire(MSXOnChainFavLoadEvent());
    }
    final type = resolveMSXMainAppTabEventType(i);
    eventBus.fire(MSXAppTabSelectEvent(type: type, index: i));
  }

  /// 底部tab点击埋点
  void _trackBottomTabClick(int tabIndex) {
    try {
      String objText = _getBottomTabName(tabIndex);
      MSXHomeEventsTracker.trackBottomTabClick(objText: objText);
    } catch (e) {
      debugPrint(
        '[MSXMainPage] trackBottomTabClick error: ${e.runtimeType}',
      );
    }
  }

  /// 获取底部tab名称
  String _getBottomTabName(int tabIndex) {
    return resolveMSXMainBottomTabTrackName(tabIndex);
  }

  /// 刷新首页数据
  void _refreshHomeData() {
    try {
      // 延迟刷新，确保页面已经切换到首页
      Future.delayed(const Duration(milliseconds: 100), () {
        if (Get.isRegistered<MSXHomeCardController>()) {
          final homeController = Get.find<MSXHomeCardController>();
          homeController.refreshAllCardsData(context).catchError((e) {
          });
        }
      });
    } catch (e) {
    }
  }

  void eventListener() {
    unawaited(MSXPushDeviceService.instance.syncDevice());

    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        unawaited(MSXPushDeviceService.instance.syncDevice(force: true));
      }
      // 用户登录后刷新合约角标数据
      if (event.isLogin && Get.isRegistered<MSXFutureCouponBadgeService>()) {
        MSXFutureCouponBadgeService.instance.fetchBadgeData();
      } else if (!event.isLogin && Get.isRegistered<MSXFutureCouponBadgeService>()) {
        // 用户登出后清除角标
        MSXFutureCouponBadgeService.instance.clearBadge();
      }
      _getBannedInfo();
      if (!event.isLogin) {
        MSXAssetsCommon.totalUsdtAmount = '0.0';
        isLimitTimeTaskCard = false;
        // 退出登录或 Token 失效时，若当前停留在受登录保护的钱包（XCard）或资产 Tab，则自动切回首页 Tab
        if (mounted &&
            (_pageIndex == _xcardPageIndex || _pageIndex == _walletPageIndex)) {
          _selectTab(0);
        }
      }
    });

    /// 监听网络变化
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> result) {
      if (result.contains(ConnectivityResult.mobile) || result.contains(ConnectivityResult.wifi)) {
        _getBannedInfo();
      }
    });
    // Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
    //   if (result == ConnectivityResult.mobile ||
    //       result == ConnectivityResult.wifi) {
    //     _getBannedInfo();
    //   }
    // });

    eventBus.on<MSXAppUpdateEvent>().listen((event) {
      MSXAPPGlobal.isUpdating = true;
    });

    eventBus.on<MSXAppPushCodeEvent>().listen((event) {
      /// 处理pushtoken问题
      unawaited(MSXPushDeviceService.instance.syncDevice(
        force: true,
        registrationIdOverride: event.pushCode,
      ));
    });
    eventBus.on<MSXAppInviteCodeEvent>().listen((event) {

      // 已登录不处理
      if (MSXUserInfoManager().isLogin()) {
        return;
      }
      // 缓存邀请码，默认保存7天
      MSXLocalDataStoreStrategy.setString(
        MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE,
        event.inviteCode,
        const Duration(seconds: 7 * 24 * 3600),
      );
    });
    listenToTradeTabEvents();
    eventBus.onSticky<MSXHomeTabSelectEvent>().listen((event) {
      _selectTab(0);
      // 通过事件切换到首页时，也会触发数据刷新
    });
    eventBus.onSticky<MSXFinanceTabSelectEvent>().listen((event) {

      _selectTab(_walletPageIndex);
    });
    eventBus.onSticky<MSXXcardTabSelectEvent>().listen((event) {
      _selectTab(_xcardPageIndex);
    });
    ///监听限时任务
    eventBus.on<MSXLimitTimeDepositEvent>().listen((event) {
      if (mounted) {
        setState(() {
          limitTimeEndTime = event.endTime;
          isLimitTimeTaskCard = event.isLimitTime;
        });
      }
    });
  }

  /// 处理交易、行情和合约入口发来的主 Tab 跳转。普通合约仍受渠道配置限制，
  /// RWA 可独立进入交易页，币本位继续把子 Tab 事件转交给合约页。
  @protected
  void listenToTradeTabEvents() {
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((_) {
      _selectTab(kMSXMainTradeTabIndex);
    });
    eventBus.onSticky<MSXSpotTabSelectEvent>().listen((_) {
      _selectTab(kMSXMainTradeTabIndex);
    });
    eventBus.onSticky<MSXMarketTabSelectEvent>().listen((_) {
      if (_pageIndex != 1) _selectTab(1);
    });
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      final isRwaFutures =
          event.type == MSXKlineMarketType.rwaFutures.futuresMarketKey();
      if (!_showFuturesTab && !isRwaFutures) return;

      final coinType = isRwaFutures
          ? MSXKlineMarketType.rwaFutures
          : (MSXKlineMarketType.fromString(event.type) ?? MSXKlineMarketType.uType);
      final symbol = event.symbol;
      if (symbol != null && symbol.isNotEmpty) {
        MSXMMKVUtil.setString(keyFuturesSymbolName(coinType), symbol);
      }
      _selectTab(kMSXMainTradeTabIndex);

      if (coinType == MSXKlineMarketType.cType) {
        eventBus.fire(
          MSXFuturesPageTabSelectEvent(type: event.type, symbol: symbol),
          sticky: true,
        );
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleWorkGate.runWhenSettled(_secondaryAnimation, () {
          if (!mounted) return;
          _refreshMainRouteOnVisible();
        });
        break;
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        _visibleWorkGate.cancel();
        break;
      case LifecycleEvent.active:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if(mounted) {
            MSXLanguageUtils.updateApiLanguage();
          }
        });
        break;
      default:
    }
  }

  /// 回到主页面后的进入刷新。转场未结束时不会调用。
  void _refreshMainRouteOnVisible() {
    MSXSpotTickerCacheManager().get24HTickerFromCache();
    _serverStatus();
    MSXHostAppRepository().hostAppInfoApi.sendNotification(
      MSXNativeEventNames.EVENT_APP_HOST,
      {"host": MSXLineSwitchManager().currentLine.appHost},
    );
  }

  void _serverStatus() {
    _homeRepository.serverStatus().then((value) {
      if (value?.flag == true) {
        MSXRouterManifest.goSystemMaintenancePage(context, serverStatusModel: value);
      }
    });
  }

}
