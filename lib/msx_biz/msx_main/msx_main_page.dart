import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_biz/msx_main/msx_ip_banned.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_future_page.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_rive_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_home_view.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_events/msx_limit_time_deposit_event.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_quota/msx_quota_main_page.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_main.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

/// APP 首页TAB
class MSXMainPage extends StatefulWidget {
  const MSXMainPage({super.key});

  @override
  State<MSXMainPage> createState() => MSXHomeViewState();
}

class MSXHomeViewState extends State<MSXMainPage>
    with SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  // 防止自动跳转的时间窗口（毫秒）
  static const int _antiJumpTimeWindow = 2000; // 2秒

  // 记录最后一次从web3wallet切换回来的时间
  static DateTime? _lastWeb3SwitchTime;

  // 用户是否刚刚从web3wallet切换回来，用于避免自动跳转到市场tab
  static bool _justSwitchedFromWeb3 = false;

  int _pageIndex = 0;
  late PageController _pageController;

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

  bool futureBanned = false;

  String ip = '';

  ///是否是限时任务
  bool isLimitTimeTaskCard = false;

  ///限时结束时间
  int limitTimeEndTime = 0;

  // 标志：用户是否刚刚从web3wallet切换回来，用于避免自动跳转到市场tab
  // bool _justSwitchedFromWeb3 = false;

  // 是否已预热过合约页
  bool _hasPreheatedFutures = false;

  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  int get _walletPageIndex => _showFuturesTab ? 4 : 3;

  static const int _futuresPageIndex = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _pageIndex);
    symbolChangeController = MSXSymbolChangeController();
    _getBannedInfo();
    eventListener();
    // 在初始化状态中监听深度链接
    // _getInitialLink(context);
    // _subscribeLinks(context);
    setMethodCallHandler(context);

    // 初始化合约角标服务并获取数据
    if (_showFuturesTab) {
      _initFutureCouponBadgeService();
    }

    // 首帧后无感预热"合约"页（仅构建一次），再切回当前页
    WidgetsBinding.instance.addPostFrameCallback((_) {
      int isFromRegisterGuide = mmkvStorage.decodeInt(kIsFromRegisterGuideKey);
      if (isFromRegisterGuide != 1) {
        if (_showFuturesTab) {
          _preheatFuturesSilently();
        }
      } else {
        mmkvStorage.encodeInt(kIsFromRegisterGuideKey, 0);
      }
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
            extendBody: true,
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


                  final value = MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
                      defaultValue: "")!;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        bool themeRedGreenUpDownColor = value.isEmpty || value.toBool();
                        context.cvColors().changeUpDownColors(themeRedGreenUpDownColor);
                      });
                    }
                  });
                }
              },
              child: Column(
                children: [
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        const Center(child: MSXHomeView()),
                        const Center(child: MSXQuotaMainPage()),
                        Center(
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
                            symbolChangeController: symbolChangeController,
                          ),
                        ),
                        if (_showFuturesTab)
                          futureBanned
                              ? MSXIpBanned(ip: ip)
                              : Center(
                                  child: MSXMainFuturesPage(
                                    openFuturesDrawer: (MSXKlineMarketType coinType) {
                                      setState(() {
                                        if (currentDrawerCoinType != coinType) {
                                          currentDrawerCoinType = coinType;
                                        }
                                        drawerType = MSXJCDrawerType.drawerFuturesType;
                                      });
                                    },
                                    symbolChangeController: symbolChangeController,
                                  ),
                                ),
                        const Center(child: MSXWalletMainPage()),
                      ],
                    ),
                  ),
                  // 2号所暂时去掉未登录提示和充值任务逻辑
                  // if (!MSXUserInfoManager().isLogin()) MSXNonLoginDialog(),
                  // if (isLimitTimeTaskCard) MSXDepositBottomHint(limitTimeEndTime)
                ],
              ),
            ),
            bottomNavigationBar:
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // BottomNavigationBar(
                //   items: _buildNavBarList(_pageIndex),
                //   type: BottomNavigationBarType.fixed,
                //   currentIndex: _pageIndex,
                //   onTap: (int i) {
                //     if (i == 4) {
                //       if (!MSXUserInfoManager().isLogin()) {
                //         pushToLogin();
                //         return;
                //       }
                //     }
                //     _selectTab(i);
                //   },
                // ),
                MSXHomeNavBarWidget(
                  tabs: [
                    MSXNavItemData(
                        path: MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
                        activePath: MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
                        label: context.l10n().home_tab),
                    MSXNavItemData(
                        path: MsximageAsset.assetSvgMsxIconsNavTabMarketsInactive,
                        activePath: MsximageAsset.assetSvgMsxIconsNavTabMarketsActive,
                        label: context.l10n().home_market),
                    MSXNavItemData(
                        path: MsximageAsset.assetSvgMsxIconsNavTabTradeInactive,
                        activePath: MsximageAsset.assetSvgMsxIconsNavTabTradeActive,
                        label: context.l10n().home_trade),
                    if (_showFuturesTab)
                      MSXNavItemData(
                          path: MsximageAsset.assetSvgMsxIconsNavTabFutureInactive,
                          activePath: MsximageAsset.assetSvgMsxIconsNavTabFutureActive,
                          label: context.l10n().home_futures),
                    MSXNavItemData(
                        path: MsximageAsset.assetSvgMsxIconsNavTabAssetsInactive,
                        activePath: MsximageAsset.assetSvgMsxIconsNavTabAssetsActive,
                        label: context.l10n().home_finance),
                  ],
                  onTap: (index){
                    _selectTab(index);
                  },
                  currentIndex: _pageIndex,
                  loginRequiredTabIndex: _walletPageIndex,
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

  /// 构建底部导航图标列表
  List<BottomNavigationBarItem> _buildNavBarList(int pageIndex) {
    return [
      _buildNavBarRiveItem(
          type: context.isDarkMode ? MSXHomeTabRiveType.homeDark : MSXHomeTabRiveType.homeLight,
          label: context.l10n().home_tab,
          isCheck: pageIndex == 0),
      _buildNavBarRiveItem(
          type: context.isDarkMode ? MSXHomeTabRiveType.marketsDark : MSXHomeTabRiveType.marketsLight,
          label: context.l10n().home_market,
          isCheck: pageIndex == 1),
      _buildNavBarRiveItem(
          type: context.isDarkMode ? MSXHomeTabRiveType.tradeDark : MSXHomeTabRiveType.tradeLight,
          label: context.l10n().home_trade,
          isCheck: pageIndex == 2),
      _buildNavBarRiveItem(
          type: context.isDarkMode ? MSXHomeTabRiveType.futuresDark : MSXHomeTabRiveType.futuresLight,
          label: context.l10n().home_futures,
          isCheck: pageIndex == 3),
      _buildNavBarRiveItem(
          type: context.isDarkMode ? MSXHomeTabRiveType.assetsDark : MSXHomeTabRiveType.assetsLight,
          label: context.l10n().home_finance,
          isCheck: pageIndex == 4),
    ];
  }

  void _selectTab(int i) {
    if (i == _walletPageIndex && !MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }

    // 底部tab点击埋点
    _trackBottomTabClick(i);

    kGlobalRef.read(appNavIndexProvider.notifier).update((state) => i);
    setState(() {
      _pageIndex = i;
    });
    _pageController.jumpToPage(i);

    // 根据不同的Tab执行相应的逻辑
    String type = '';
    if (_showFuturesTab && i == _futuresPageIndex) {
      //合约页面adjust 埋点
      MSXAdjustManager().setAdjustEvent(MSXAdjustCode().contract, MSXAdEventType.Other);
      type = 'futures';
      // 刷新合约角标数据
      bool shouldAutoSwitchToCoupons = false;
      if (Get.isRegistered<MSXFutureCouponBadgeService>()) {
        final service = MSXFutureCouponBadgeService.instance;
        service.refresh();

        // 点击合约tab时，如果气泡正在显示，标记提醒tips已关闭（让气泡消失）
        if (service.shouldShowTipRx.value) {
          service.markTipClosed();
          // 如果有体验金或赠金，标记需要自动切换到"我的卡券"tab
          if (service.hasExperienceOrBonus) {
            shouldAutoSwitchToCoupons = true;
          }
        }
      }
      eventBus.fire(MSXAppTabSelectEvent(type: type, index: i, shouldAutoSwitchToCoupons: shouldAutoSwitchToCoupons));
      return;
    }

    switch (i) {
      case 0: // 首页
        _refreshHomeData();
        type = 'home';
        break;
      case 1: // 市场
        type = 'market';
        eventBus.fire(MSXOnChainFavLoadEvent());
        break;
      case 2: // 交易
        type = 'trade';
        break;
      default: // 钱包
        type = 'assets';
        break;
    }
    eventBus.fire(MSXAppTabSelectEvent(type: type, index: i));
  }

  /// 底部tab点击埋点
  void _trackBottomTabClick(int tabIndex) {
    try {
      String objText = _getBottomTabName(tabIndex);
      MSXHomeEventsTracker.trackBottomTabClick(objText: objText);
    } catch (e) {
    }
  }

  /// 获取底部tab名称
  String _getBottomTabName(int tabIndex) {
    if (tabIndex == 0) return MSXHomeBottomTabNames.home;
    if (tabIndex == 1) return MSXHomeBottomTabNames.market;
    if (tabIndex == 2) return MSXHomeBottomTabNames.trade;
    if (_showFuturesTab && tabIndex == _futuresPageIndex) {
      return MSXHomeBottomTabNames.futures;
    }
    if (tabIndex == _walletPageIndex) return MSXHomeBottomTabNames.assets;
    return MSXHomeBottomTabNames.home;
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
    /// 用户登录状态
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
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
      _homeRepository.pushCodeRegister(pushCode: event.pushCode).onError((error, stackTrace) {});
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
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      // 检查是否在时间窗口内从web3wallet切换回来
      bool shouldSkipJump = false;
      if (_lastWeb3SwitchTime != null) {
        final timeDiff = DateTime.now().difference(_lastWeb3SwitchTime!);
        shouldSkipJump = timeDiff.inMilliseconds < _antiJumpTimeWindow;
      }

      // 如果用户刚刚从web3wallet切换回来，则不自动跳转到市场tab
      if (_justSwitchedFromWeb3 && shouldSkipJump) {
        return;
      }
      _selectTab(2);
    });
    eventBus.onSticky<MSXSpotTabSelectEvent>().listen((event) {
      _selectTab(2);
    });
    eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      // 检查是否在时间窗口内从web3wallet切换回来
      bool shouldSkipJump = false;
      if (_lastWeb3SwitchTime != null) {
        final timeDiff = DateTime.now().difference(_lastWeb3SwitchTime!);
        shouldSkipJump = timeDiff.inMilliseconds < _antiJumpTimeWindow;
      }

      // 如果用户刚刚从web3wallet切换回来，则不自动跳转到市场tab
      if (_justSwitchedFromWeb3 && shouldSkipJump) {
        return;
      }

      // 如果当前已经在市场tab，也不需要跳转
      if (_pageIndex == 1) {
        return;
      }
      _selectTab(1);
    });
    eventBus.onSticky<MSXHomeTabSelectEvent>().listen((event) {
      _selectTab(0);
      // 通过事件切换到首页时，也会触发数据刷新
    });
    eventBus.onSticky<MSXFinanceTabSelectEvent>().listen((event) {

      _selectTab(_walletPageIndex);
    });
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      if (!_showFuturesTab) return;

      // 检查是否在时间窗口内从web3wallet切换回来
      bool shouldSkipJump = false;
      if (_lastWeb3SwitchTime != null) {
        final timeDiff = DateTime.now().difference(_lastWeb3SwitchTime!);
        shouldSkipJump = timeDiff.inMilliseconds < _antiJumpTimeWindow;
      }

      // 如果用户刚刚从web3wallet切换回来，则不自动跳转到市场tab
      if (_justSwitchedFromWeb3 && shouldSkipJump) {
        return;
      }

      /// 跳转合约是否有交易对
      String? symbol = event.symbol;
      String? type = event.type;
      final coinType = MSXKlineMarketType.fromString(type) ?? MSXKlineMarketType.uType;
      if (symbol.isNotNullOrEmpty) {
        // LocalDataStore localDataStore = LocalDataStore();
        // 缓存选中的交易对名字
        // localDataStore.setString(keyFuturesSymbolName(coinType), symbol ?? "");
        MSXMMKVUtil.setString(keyFuturesSymbolName(coinType), symbol ?? "");
      }
      _selectTab(_futuresPageIndex);

      /// 币本位需要发送通知进行切换
      if (coinType == MSXKlineMarketType.cType) {
        eventBus.fire(MSXFuturesPageTabSelectEvent(type: type, symbol: symbol), sticky: true);
      }
    });

    // 监听Web3模式切换事件
    eventBus.on<MSXWeb3SwitchEvent>().listen((event) {
      if (event.fromWeb3) {
        // 用户从web3wallet切换回exchange，设置标志避免自动跳转
        _justSwitchedFromWeb3 = true;
        _lastWeb3SwitchTime = DateTime.now(); // 记录时间戳
      } else {}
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

  /// 构建单个底部导航图标
  BottomNavigationBarItem _buildNavBarRiveItem({
    required MSXHomeTabRiveType type,
    required label,
    required isCheck,
  }) {
    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 2.0),
        child: MSXHomeTabRiveWidget(type: type, isCheck: isCheck),
      ),
      label: label,
    );
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        MSXSpotTickerCacheManager().get24HTickerFromCache();
        _serverStatus();
        MSXHostAppRepository().hostAppInfoApi.sendNotification(MSXNativeEventNames.EVENT_APP_HOST,
            {"host": MSXLineSwitchManager().currentLine.appHost});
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

  void _serverStatus() {
    _homeRepository.serverStatus().then((value) {
      if (value?.flag == true) {
        MSXRouterManifest.goSystemMaintenancePage(context, serverStatusModel: value);
      }
    });
  }

  // 预加载“合约”Tab
  void _preheatFuturesSilently() async {
    if (!mounted || !_showFuturesTab) return;
    if (_hasPreheatedFutures) return;
    if (futureBanned) {
      // 被禁用时不需要预热
      _hasPreheatedFutures = true;
      return;
    }
    if (!_pageController.hasClients) return;

    _hasPreheatedFutures = true;
    final int originIndex = _pageIndex;
    try {
      await Future.delayed(const Duration(milliseconds: 16)); // 等一帧，确保遮罩先绘制
      // 快速跳过去，再跳回
      _pageController.jumpToPage(_futuresPageIndex);
      await Future.delayed(const Duration(milliseconds: 60));
      if (!mounted) return;
      _pageController.jumpToPage(originIndex);
      await Future.delayed(const Duration(milliseconds: 16)); // 等一帧
    } catch (e, s) {
    }
  }
}
