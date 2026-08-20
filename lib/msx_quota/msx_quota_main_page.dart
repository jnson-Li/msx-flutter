import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_page/msx_optional_quota_page.dart';
import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_list.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_main_on_chain_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_on_chain/msx_fav_on_chain_list.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_stocks_quota_page.dart';
import 'package:msx/msx_quota_futures/msx_controller/msx_futures_type_select_controller.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tag.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:go_router/go_router.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_stocks/msx_fav_stocks_list.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:lifecycle/lifecycle.dart';

import '../msx_apis/msx_config/msx_currency_config_repository.dart';

/// 行情主页面一级 Tab 类型
enum _QuotaMainTab { optional, spot, futures, stocks, onChain }

class MSXQuotaMainPage extends StatefulWidget {
  const MSXQuotaMainPage({super.key});

  @override
  State<MSXQuotaMainPage> createState() => MSXQuotaMainPageState();
}

class MSXQuotaMainPageState extends State<MSXQuotaMainPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  // 懒构建标记与缓存页面实例
  bool _builtOptional = false;
  bool _builtSpot = false;
  bool _builtFutures = false;
  bool _builtStocks = false;
  bool _builtOnChain = false;

  Widget? _optionalPage;
  Widget? _spotPage;
  Widget? _futuresPage;
  Widget? _stocksPage;
  Widget? _onChainPage;

  // 当前选中的tab
  late MSXFuturesTypeSelectController _futuresTypeSelectController;
  int currentIndex = 0;

  int valueKey = 0;

  late TabController tabController;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 配置值：是否显示股票 Tab
  late bool _showStockTab;

  /// 配置值：是否显示链上 Tab
  late bool _showOnChainTab;

  /// 配置值：是否显示期货 Tab
  late bool _showFuturesTab;

  /// 一级 Tab 顺序（随配置动态生成）
  late List<_QuotaMainTab> _primaryTabs;

  @override
  void initState() {
    super.initState();
    
    // 记录初始可见时间
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;

    //获取配置值，避免重复访问
    _getConfigValues();

    // 初始化 TabController
    final tabLength = _calculateTabLength();
    tabController = TabController(length: tabLength, vsync: this);
    tabController.addListener(_handleTabChange);

    _initDatas();
    
    // 首帧仅构建当前完全可见页面，其余保持骨架屏
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _buildPageIfNeeded(tabController.index);
      }
    });
    _addListens();
  }

  /// 缓存配置值，避免重复访问
  void _getConfigValues() {
    _showFuturesTab = Global.channelConfigModel?.appConfig?.hideFutures == false;
    _showStockTab = Global.channelConfigModel?.appConfig?.hideStock == false;
    _showOnChainTab = Global.channelConfigModel?.appConfig?.hideOnChain == false;
    _primaryTabs = [_QuotaMainTab.optional, _QuotaMainTab.spot];
    if (_showFuturesTab) {
      _primaryTabs.add(_QuotaMainTab.futures);
    }
    if (_showStockTab) {
      _primaryTabs.add(_QuotaMainTab.stocks);
    }
    if (_showOnChainTab) {
      _primaryTabs.add(_QuotaMainTab.onChain);
    }
  }

  /// 计算 Tab 数量
  int _calculateTabLength() => _primaryTabs.length;

  @override
  void dispose() {
    // 页面销毁时上报停留时长
    _trackStayTime();

    // 安全移除 listener 并销毁 TabController
    tabController.removeListener(_handleTabChange);
    tabController.dispose();
    
    // 移除 futuresTypeSelectController 的 listener 并销毁
    _futuresTypeSelectController.removeListener(_handleFuturesTypeChange);
    _futuresTypeSelectController.dispose();
    
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXQuotaMainTracker.trackQuotaStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Favorites',
      );
      _visibleTimestamp = null;
    }
  }

  /// 初始化本地控制器等基础数据
  void _initDatas() {
    _futuresTypeSelectController = MSXFuturesTypeSelectController();
    _futuresTypeSelectController.addListener(_handleFuturesTypeChange);
  }

  /// 处理期货类型选择变化
  void _handleFuturesTypeChange() {
    if (!mounted) return;
    setState(() {
      _futuresTypeSelectController.popupItem
          ?.let((self) => currentIndex = self);
    });
  }

  void _addListens() {
    eventBus.on<MSXLanChangeNotify>().listen((event) {
      Future.delayed(const Duration(milliseconds: 3000), () {
        // 语言切换：自选页包含构造期的文案，需刷新实例；其他页一般在内部使用 l10n，可不重建
        _optionalPage = null;
        _builtOptional = false;
        if (mounted) {
          setState(() {});
        }
        _buildPageIfNeeded(0);
      });
    });
    eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      if (!mounted) return;
      final targetIndex = _getTabIndexByEvent(event.firstTab);
      if (targetIndex != null && targetIndex >= 0 && targetIndex < tabController.length) {
        tabController.animateTo(targetIndex);
      }
    });
  }

  /// 根据事件类型获取对应的 Tab 索引
  int? _getTabIndexByEvent(String? tabName) {
    switch (tabName) {
      case "spot":
        return _primaryTabs.indexOf(_QuotaMainTab.spot);
      case "futures":
        if (!_showFuturesTab) return null;
        return _primaryTabs.indexOf(_QuotaMainTab.futures);
      case "stocks":
        if (!_showStockTab) return null;
        return _primaryTabs.indexOf(_QuotaMainTab.stocks);
      case "onChain":
        if (!_showOnChainTab) return null;
        return _primaryTabs.indexOf(_QuotaMainTab.onChain);
      case "quota":
        return _primaryTabs.indexOf(_QuotaMainTab.optional);
      default:
        return null;
    }
  }

  // Tab 切换时，若对应页面未构建则即时构建
  void _handleTabChange() {
    if (!mounted) return;
    if (!tabController.indexIsChanging) {
      _buildPageIfNeeded(tabController.index);
    }
  }

  void _buildPageIfNeeded(int index) {
    if (!mounted || index < 0 || index >= _primaryTabs.length) return;
    switch (_primaryTabs[index]) {
      case _QuotaMainTab.optional:
        eventBus.fire(MSXOnChainFavLoadEvent());
        if (_builtOptional) return;
        var tabList = <MSXQuotaItemModel>[
          MSXQuotaItemModel(name: context.l10n().flutter_spot),
        ];
        var pageList = <Widget>[
          const MSXFavSpotList(index: 0),
        ];
        if (_showFuturesTab) {
          tabList.add(MSXQuotaItemModel(name: context.l10n().flutter_futures));
          pageList.add(const MSXFavFutureList(index: 1));
        }
        //股票
        if (_showStockTab) {
          tabList.add(MSXQuotaItemModel(name: context.l10n().home_stocks));
          pageList.add(MSXFavStocksList(index: pageList.length));
        }
        //online
        if (_showOnChainTab) {
          tabList.add(MSXQuotaItemModel(name: context.l10n().on_chain_title_simple));
          pageList.add(MSXFavOnChainList(index: pageList.length));
        }
        _optionalPage = MSXOptionalQuotaPage(
          tabs: tabList,
          pages: pageList,
        );
        _builtOptional = true;
        setState(() {});
        break;
      case _QuotaMainTab.spot:
        if (_builtSpot) return;
        _spotPage = const MSXSpotQuotaPage();
        _builtSpot = true;
        setState(() {});
        break;
      case _QuotaMainTab.futures:
        if (_builtFutures) return;
        _futuresPage = const MSXFutureQuotaPage();
        _builtFutures = true;
        setState(() {});
        break;
      case _QuotaMainTab.stocks:
        if (_builtStocks) return;
        _stocksPage = const MSXStocksQuotaPage();
        _builtStocks = true;
        setState(() {});
        break;
      case _QuotaMainTab.onChain:
        if (_builtOnChain) return;
        _onChainPage = const MSXMainOnChainQuotaPage();
        _builtOnChain = true;
        setState(() {});
        break;
    }
  }

  /// 构建顶部一级 TabBar
  Widget _buildPrimaryTabBar(BuildContext context) {
    return Container(
      height: 44,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TabBar(
        tabAlignment: TabAlignment.start,
        controller: tabController,
        isScrollable: true,
        indicator: MSXJCCustomIndicator(radius: 1),
        indicatorWeight: 0,
        labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        labelStyle: context.cvColors().textFirst.s18W600,
        unselectedLabelColor: context.cvColors().textThird,
        unselectedLabelStyle: context.cvColors().textThird.s18W600,
        tabs: <Tab>[
          Tab(text: context.l10n().futures_favorites),
          Tab(text: context.l10n().flutter_spot),
          if (_showFuturesTab) Tab(text: context.l10n().flutter_futures),
          if (_showStockTab) Tab(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(child: Text(context.l10n().home_stocks)),
                Positioned(
                  top: -9,
                  right: -12,
                  child: MSXCommonTag(
                      text: "New",
                      style: context.cvColors().main.s10W500.copyWith(height: 1),
                      height: 14
                  )
                ),
              ],
            ),
          ),
          if (_showOnChainTab) Tab(text: context.l10n().on_chain_title_simple),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: const Key('quota_main_page'),
      onVisibilityChanged: (VisibilityInfo info) {
        // 当页面可见性变化时更新状态
        if (info.visibleFraction > 0.5) {
          // 页面超过50%可见时认为可见
          _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        } else {
          // 页面不可见时
          _trackStayTime();
        }
      },
      child: Material(
        child: Scaffold(
          body: SafeArea(
            //去掉底部安全距离，让内容填充到底部导航下面
            bottom: false,
            child: Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 搜索
                    _buildSearchBar(context),
                    // 一级 Tab
                    _buildPrimaryTabBar(context),
                    const SizedBox(height: 1),
                    MSXCommonDividerLine(),
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.axis != Axis.horizontal) {
                            return false;
                          }
                          if (notification is ScrollEndNotification) {
                            final metrics = notification.metrics;
                            if (metrics is PageMetrics) {
                              final double? page = metrics.page;
                              if (page != null) {
                                final double nearest = page.roundToDouble();
                                if ((page - nearest).abs() < 1e-6) {
                                  _buildPageIfNeeded(nearest.toInt());
                                }
                              }
                            }
                          }
                          return false;
                        },
                        child: ExtendedTabBarView(
                          controller: tabController,
                          physics: const LessSpringClampingScrollPhysics(),
                          children: <Widget>[
                            _optionalPage ?? const MSXSpotListSkeleton(),
                            _spotPage ?? const MSXSpotListSkeleton(),
                            if (_showFuturesTab) _futuresPage ?? const MSXSpotListSkeleton(),
                            if (_showStockTab) _stocksPage ?? const MSXSpotListSkeleton(),
                            if (_showOnChainTab) _onChainPage ?? const MSXSpotListSkeleton(),
                          ],
                        ),
                      ),
                    ),
                  ],
                )),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(
          MSXWalletMainRouters.homeSearchPage(
            fromPageName: 'markets_search',
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(
            Radius.circular(9),
          ),
          color: context.cvColors().bgInput,
        ),
        height: 36,
        margin: const EdgeInsets.fromLTRB(
          MSXUIConstants.px_16,
          MSXUIConstants.px_6,
          MSXUIConstants.px_16,
          MSXUIConstants.px_6,
        ),
        padding: const EdgeInsets.only(left: MSXUIConstants.px_12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxHomeSearch, noDark: true),
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
            const SizedBox(width: MSXUIConstants.px_6),
            Expanded(
              child: Text(
                "🔥 " + context.l10n().search_input_hint_new,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textDisable.s14W500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;


  @override
  void onLifecycleEvent(LifecycleEvent event) {
    onChainWsLog('[QuotaMainPage] LifecycleEvent: $event');
    switch (event) {
      case LifecycleEvent.push:
        startWsFollow();
        break;
      case LifecycleEvent.visible:
        // 页面可见时记录时间
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        FocusManager.instance.primaryFocus?.unfocus();
        startWsFollow();
        try {
          MSXCurrencyConfigRepository().updateCurrencyConfig();
        } catch (e) {}
        break;
      case LifecycleEvent.invisible:
        // 页面不可见时上报停留时长
        _trackStayTime();
        stopWsFollow();
        break;
      case LifecycleEvent.pop:
        stopWsFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
    }
  }

  /// 是否正在进行WebSocket订阅
  bool isWsSubscribed = false;
  int _wsRequestSeq = 0;
  Future<void> _wsOpChain = Future.value();
  bool _wsDesired = false;

  /// 日志开关
  bool openLog = false;

  /// WS 日志
  void onChainWsLog(Object? message, {String tag = 'OnChainWS'}) {
    if (openLog) {
    }
  }

  /// 开始WebSocket订阅
  void startWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(true);
  }

  /// 停止WebSocket订阅
  void stopWsFollow() {
    // 向前兼容：作为串行请求的包装器
    requestWsFollow(false);
  }

  /// 串行请求 WS 订阅状态，确保按请求顺序生效（最后一次请求赢）
  Future<void> requestWsFollow(bool enable) {
    _wsDesired = enable;
    final int currentSeq = ++_wsRequestSeq;
    _wsOpChain = _wsOpChain.then((_) async {
      // 只处理“最后一次”请求
      if (currentSeq != _wsRequestSeq) return;
      try {
        if (_wsDesired && !isWsSubscribed) {
          _startOnChainWs2Follow();
          isWsSubscribed = true;

          onChainWsLog('[QuotaMainPage] OnChain WS订阅: started');
        } else if (!_wsDesired && isWsSubscribed) {
          _stopOnChainWs2Follow();
          isWsSubscribed = false;
          onChainWsLog('[QuotaMainPage] OnChain WS订阅: stopped');
        }
      } catch (e) {
        onChainWsLog('[QuotaMainPage] OnChain WS订阅切换异常, error: $e');
      }
    });
    return _wsOpChain;
  }

  /// 取消链上行情订阅
  void _stopOnChainWs2Follow() {
    MSXOnChainDataManager().unsubscribeTickers();
  }

  /// 开始链上行情订阅
  void _startOnChainWs2Follow() {
    MSXOnChainDataManager().subscribeTickers();
  }
}
