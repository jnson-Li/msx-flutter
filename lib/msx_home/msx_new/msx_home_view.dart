import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_route_resume_gate.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_theme_mode_controller.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_version_service.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_balance_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_hot_coins_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_detail_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_module_init_service.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_body_layout.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_information_feed.dart';

import '../../msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/main.dart';

class MSXHomeView extends ConsumerStatefulWidget {
  const MSXHomeView({super.key});

  @override
  ConsumerState<MSXHomeView> createState() => MSXHomeViewState();
}

class MSXHomeViewState extends ConsumerState<MSXHomeView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver
    implements MSXTopMarketListener, MSXHostLineEventObserver {
  final String kNotificationLastOpenPromptTimeKey =
      'kNotificationLastOpenPromptTimeKey';
  late final MSXHomeCardController controller;

  /// 页面可见状态
  bool _isPageVisible = true;

  /// 是否正在刷新
  bool _isRefreshing = false;

  /// 为当前页面创建独立的 RefreshController
  late final RefreshController _refreshController;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _promoUserDragging = ValueNotifier(false);
  double _appBarOpacity = 0.0;
  final GlobalKey _homeCardsKey = GlobalKey();
  final MSXHomeInformationController _informationController =
      MSXHomeInformationController();

  /// 从个人中心返回时，页面可见发生在转场中途。刷新推迟到动画结束。
  final MSXRouteResumeGate _resumeGate = MSXRouteResumeGate();
  Animation<double>? _secondaryAnimation;

  @override
  void initState() {
    super.initState();
    // 添加应用生命周期监听
    WidgetsBinding.instance.addObserver(this);

    // 初始化独立的 RefreshController
    _refreshController = RefreshController(initialRefresh: false);

    // 初始化控制器
    _initController();
    _informationController.loadAnnouncements();
    // 初始化首页模块
    _initHomeModule();
    if (Global.channelConfigModel?.appConfig?.hideStock == false) {
      stocksDataController.getStockSymbol('');
    }
    // 延迟设置页面为可见状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateWebSocketPageState(true);
      MSXLocalAuthManager().showLockView();
      // 检查应用版本更新
      try {
        final versionService = Get.find<MSXHomeVersionService>();
        versionService.checkAppVersion(context);
      } catch (e) {}
    });

    // 记录初始可见时间
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
    MSXHomeEventsTracker.trackHomeLoadTime(visibleTime: _visibleTimestamp);

    _scrollController.addListener(() {
      final opacity = (_scrollController.offset / 260).clamp(0.0, 1.0);
      setState(() {
        _appBarOpacity = opacity;
      });
    });
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _secondaryAnimation = ModalRoute.of(context)?.secondaryAnimation;
  }

  @override
  void dispose() {
    _resumeGate.cancel();
    // 页面销毁时上报停留时长
    _trackStayTime();

    // 移除应用生命周期监听
    WidgetsBinding.instance.removeObserver(this);

    // 释放 RefreshController
    _refreshController.dispose();

    // 页面销毁时通知WebSocket服务
    _updateWebSocketPageState(false);

    _informationController.dispose();
    _promoUserDragging.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// 统一的页面状态管理
  void _setPageState(bool visible, {String reason = ''}) {
    // 可见性超过一半时转场往往还没结束，这时刷新资产和行情会把返回动画卡住。
    if (visible &&
        reason == 'visibility_change' &&
        !msxPageRouteCoverIsClear(_secondaryAnimation)) {
      _resumeGate.runWhenSettled(_secondaryAnimation, () {
        if (!mounted || _isPageVisible) return;
        _setPageState(true, reason: reason);
      });
      return;
    }
    _resumeGate.cancel();
    if (_isPageVisible != visible) {
      _isPageVisible = visible;
      _updateWebSocketPageState(visible);
      if (visible) {
        _visibleTimestamp ??= DateTime.now().millisecondsSinceEpoch;
        //页面可见
        _smartRefreshData(reason: reason);
        onPageVisible();
      } else {
        //页面不可见
        onPageInvisible();
      }
    }
  }

  /// 数据刷新
  Future<void> _smartRefreshData({String reason = ''}) async {
    try {
      // 防止重复刷新
      if (_isRefreshing) {
        return;
      }

      _isRefreshing = true;

      // 根据原因决定刷新策略
      switch (reason) {
        case 'tab_switch':
          // Tab切换：刷新所有数据
          await controller.refreshAllCardsData(context);
          break;
        case 'app_resume':
          // 应用恢复：仅启动监听，不刷新数据
          if (controller.isLoggedIn) {
            controller.startMarketDataFollow();
            controller.refreshDepositGuide();
          }
          break;
        case 'visibility_change':
          // 可见性变化：跳过自动刷新，避免过度刷新
          break;
        default:
          // 默认：刷新所有数据
          await controller.refreshAllCardsData(context);
      }
    } finally {
      _isRefreshing = false;
    }
  }

  /// 初始化控制器
  void _initController() {
    try {
      // 确保只创建一个 MSXHomeCardController 实例
      if (!Get.isRegistered<MSXHomeCardController>()) {
        controller = Get.put(MSXHomeCardController());
      } else {
        controller = Get.find<MSXHomeCardController>();
      }
    } catch (e) {
      // 创建新实例作为备选方案
      controller = Get.put(MSXHomeCardController());
    }
  }

  /// 初始化首页模块
  Future<void> _initHomeModule() async {
    try {
      await MSXHomeModuleInitService.initHomeModule();

      // 页面浏览埋点
      _trackPageEnter();
    } catch (e) {}
  }

  /// 页面浏览埋点
  void _trackPageEnter() {
    // 根据当前模式确定sub_tab
    String subTab = _getCurrentSubTab();
    MSXHomeEventsTracker.trackPageEnter(subTab: subTab);
  }

  /// 获取当前子tab
  String _getCurrentSubTab() {
    switch (controller.currentModeType.value) {
      case MSXHomeModeSelectionType.exchange:
        return MSXHomeEventProperties.subTabExchange;
      case MSXHomeModeSelectionType.web3wallet:
        return MSXHomeEventProperties.subTabWeb3;
      case MSXHomeModeSelectionType.pay:
        return MSXHomeEventProperties.subTabPay;
      default:
        return MSXHomeEventProperties.subTabExchange;
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      _reloadCoinConvert();
      final MSXThemeModeController themeController =
          Get.isRegistered<MSXThemeModeController>()
              ? Get.find<MSXThemeModeController>()
              : Get.put(MSXThemeModeController(), permanent: true);
      return VisibilityDetector(
        key: const Key('home_page'),
        onVisibilityChanged: (VisibilityInfo info) {
          // 当页面可见性变化时更新状态
          if (info.visibleFraction > 0.5) {
            // 页面超过50%可见时认为可见。转场未结束时只登记一次，避免每帧重复登记。
            if (!_isPageVisible && !_resumeGate.isWaiting) {
              _setPageState(true, reason: 'visibility_change');
            }
          } else {
            // 页面不可见时。还在等转场结束就离开，取消这次恢复。
            if (_isPageVisible) {
              _trackStayTime();
              _setPageState(false, reason: 'visibility_change');
            } else {
              _resumeGate.cancel();
            }
          }
        },
        child: Obx(() {
          final bool isDark = themeController.isDark.value;
          final cards = controller.visibleCards;
          final hasPromoHeader = cards.isNotEmpty &&
              cards.first.type == MSXHomeCardType.unLoginGift;
          final promoTopInset = MediaQuery.paddingOf(context).top +
              MSXHomeNavigationBar.navigationHeight;
          return Scaffold(
            // 设置 Scaffold 背景色，与列表背景色保持一致
            backgroundColor: context.cvColors().whiteBlack,
            extendBodyBehindAppBar: hasPromoHeader,
            // 直接读取导航自身的动态 preferredSize，展开/折叠后不保留旧高度快照。
            appBar: MSXHomeNavigationBar(
              bgOpacity: _appBarOpacity,
              currentModeType: controller.currentModeType.value,
              onUser: () {
                try {
                  // 头像点击埋点
                  MSXHomeEventsTracker.trackTopBarClick(
                    subTab: _getCurrentSubTab(),
                    objId: MSXHomeElementIds.avatar,
                  );
                  context.push(MSXUserCenterRouters.personalCenterPath);
                } catch (e) {}
              },
              onChangedModel: () {
                try {
                  // 切换模式点击埋点
                  MSXHomeEventsTracker.trackModeSelectionLayerShow(
                    subTab: _getCurrentSubTab(),
                  );
                  showHomeModeSelectionBottomSheet(
                    context,
                    controller.currentModeType.value,
                  );
                } catch (e) {}
              },
              onSearch: () {
                try {
                  context.push(MSXRouterManifest.vajraSearchPath);
                } catch (e) {}
              },
              onNotice: () {
                try {
                  // 通知点击埋点
                  MSXHomeEventsTracker.trackTopBarClick(
                    subTab: _getCurrentSubTab(),
                    objId: MSXHomeElementIds.notification,
                  );
                  pushToNotification(context);
                } catch (e) {}
              },
            ),
            body: Stack(
              children: [
                if (hasPromoHeader)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: MSXHomeScrollingPromoBackground(
                      scrollController: _scrollController,
                      userDragging: _promoUserDragging,
                      topInset: promoTopInset,
                    ),
                  ),
                // 主要内容
                Container(
                  // 列表没撑满时，按钮下方露出的底色和列表一致，避免再出现一块灰色。
                  color: hasPromoHeader
                      ? Colors.transparent
                      : isDark
                          ? const Color(0xFF000000)
                          : const Color(0xFFFFFFFF),
                  child: MSXHomeBodyLayout(
                    child: MSXHomeInformationDock(
                      controller: _informationController,
                      scrollController: _scrollController,
                      cardsKey: _homeCardsKey,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.depth == 0) {
                            if (notification is ScrollStartNotification &&
                                notification.dragDetails != null) {
                              _promoUserDragging.value = true;
                            } else if (notification is ScrollUpdateNotification) {
                              _promoUserDragging.value = notification.dragDetails != null;
                            } else if (notification is ScrollEndNotification) {
                              _promoUserDragging.value = false;
                            }
                          }
                          return false;
                        },
                        child: SmartRefresher(
                        header: hasPromoHeader
                            ? MSXHomeLogoRefreshHeader(
                                offset: MediaQuery.paddingOf(context).top +
                                    MSXHomeNavigationBar.navigationHeight,
                              )
                            : null,
                        controller: _refreshController,
                        scrollController: _scrollController,
                        enablePullDown: true,
                        enablePullUp: false,
                        onRefresh: () async {
                          MSXSentryHomePerformance.instance.reload();
                          try {
                            await controller
                                .refreshAllCardsData(context)
                                .timeout(
                                  const Duration(seconds: 8),
                                  onTimeout: () {},
                                );
                            if (!mounted) return;
                            if (_informationController.selected == 1) {
                              _informationController.reloadNewsView();
                            } else {
                              await _informationController.loadAnnouncements();
                            }
                            _refreshController.refreshCompleted();
                          } catch (e) {
                            // 即使有异常，也标记刷新完成，避免一直显示刷新中
                            _refreshController.refreshCompleted();
                          }
                        },
                        child: CustomScrollView(
                          slivers: [
                            SliverToBoxAdapter(
                              child: SizeChangedLayoutNotifier(
                                child: MSXHomeContainerListWidget(
                                  key: _homeCardsKey,
                                  bottomPadding: 36,
                                  externalPromoBackground: hasPromoHeader,
                                  promoTopInset: hasPromoHeader ? promoTopInset : 0,
                                ),
                              ),
                            ),
                            MSXHomeInformationHeaderSliver(
                              controller: _informationController,
                              scrollController: _scrollController,
                              cardsKey: _homeCardsKey,
                              topInset: hasPromoHeader ? promoTopInset : 0,
                            ),
                            MSXHomeInformationContentSliver(
                              controller: _informationController,
                            ),
                          ],
                        ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      );
    } catch (e) {
      return const Center(
        child: Text('页面初始化失败'),
      );
    }
  }

  // 实现 WidgetsBindingObserver 接口
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // 应用恢复前台，记录可见时间
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        _setPageState(true, reason: 'app_resume');
        break;
      case AppLifecycleState.inactive:
        // 应用非活跃（如来电、通知等），上报停留时长
        _setPageState(false, reason: 'app_inactive');
        break;
      case AppLifecycleState.paused:
        _setPageState(false, reason: 'app_paused');
        break;
      case AppLifecycleState.detached:
        _setPageState(false, reason: 'app_detached');
        break;
      case AppLifecycleState.hidden:
        // 应用被隐藏（iOS特有），上报停留时长
        _trackStayTime();
        _setPageState(false, reason: 'app_hidden');
        break;
    }
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXHomeEventsTracker.trackHomeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Exchange',
      );
      _visibleTimestamp = null;
    }
  }

  // 页面可见时的处理（应用恢复前台）
  void onPageVisible() async {
    //重新渲染一次，用户设置了涨跌颜色
    MSXHomeHotCoinsView.myController?.update();
    MSXHomeBalanceView.refreshTodayProfitAndLossWidget();

    try {
      MSXHomeBalanceView.myController?.refreshBalance();
    } catch (e) {}

    try {
      MSXHomeVajraView.myController?.loadCustomVajra(context);
    } catch (e) {}

    try {
      MSXHomeAdBannerView.myController?.refreshNewsData();
    } catch (e) {}

    try {
      MSXHomeNavigationBar.myController?.refreshImAndNotificationCountData();
    } catch (e) {}

    // 刷新市场配置数据
    try {
      if (Get.isRegistered<MSXHomeMarketConfigService>()) {
        final marketConfigService = Get.find<MSXHomeMarketConfigService>();
        await marketConfigService.refreshMarketConfigData();
      }
    } catch (e) {}

    try {
      MSXHomeHotCoinsView.myController?.startWsFollow();
    } catch (e) {}

    try {
      MSXCurrencyConfigRepository().updateCurrencyConfig();
    } catch (e) {}
  }

  // 页面不可见时的处理（应用进入后台）
  void onPageInvisible() async {
    try {
      controller.stopMarketDataFollow();
    } catch (e) {}

    try {
      MSXHomeHotCoinsView.myController?.stopWsFollow();
    } catch (e) {}
  }

  // 页面激活时的处理（应用非活跃状态恢复）
  void onPageActive() {}

  // 页面非激活时的处理（应用进入非活跃状态）
  void onPageInactive() {}

  void _reloadCoinConvert() {
    try {
      final value = ref.watch(coinCovertDataProvider);
      //改成哪个需要自己提取
      controller.handleWatchCoinConvert(value);
    } catch (e) {}
  }

  @override
  void didReceiveTopMarketData(
      {List<MSXHomeListWidgetModel>? up,
      List<MSXHomeListWidgetModel>? down,
      List<MSXHomeListWidgetModel>? hot,
      List<MSXHomeListWidgetModel>? newest,
      List<MSXHomeListWidgetModel>? hotFutures}) {
    // TODO: implement didReceiveTopMarketData
  }

  @override
  void onHostChanged(String? host) {
    // TODO: implement onHostChanged
  }

  /// 更新WebSocket服务的页面状态
  void _updateWebSocketPageState(bool isVisible) {
    try {
      if (Get.isRegistered<MSXHomeMarketDetailService>()) {
        final marketService = Get.find<MSXHomeMarketDetailService>();
        marketService.setPageVisible(isVisible);
      }
    } catch (e) {}
  }
}

/// 仅首页沉浸式头图需要将刷新动画绘制到导航栏下方。
class MSXHomeLogoRefreshHeader extends MSXLogoRefreshHeader {
  const MSXHomeLogoRefreshHeader({super.key, required double offset})
      : _offset = offset;

  final double _offset;

  @override
  double get offset => _offset;
}
