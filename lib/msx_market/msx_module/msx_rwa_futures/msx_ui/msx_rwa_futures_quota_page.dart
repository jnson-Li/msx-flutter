import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_short_body_clip.dart';
import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tab_bar.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tabs.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';

/// 行情页 RWA 合约。一级板块是灰色气泡，有二级板块时列表里再展示一排气泡。
class MSXRwaFuturesQuotaPage extends StatefulWidget {
  const MSXRwaFuturesQuotaPage({
    super.key,
    this.isPopup = false,
    this.inputKey,
    this.onSymbolSelected,
    this.listControllerFactory,
  });

  /// K 线切换弹层复用本页时为 true，点击只回传交易对，不新开详情。
  final bool isPopup;

  /// 弹层使用独立 Get 标签，避免关掉弹层时清掉行情页的 controller。
  final String? inputKey;

  final ValueChanged<String>? onSymbolSelected;

  @visibleForTesting
  final MSXRwaFuturesQuotaListController Function(
      MSXQuotaItemModel tab, int index, String pageTag)? listControllerFactory;

  @override
  State<MSXRwaFuturesQuotaPage> createState() => _MSXRwaFuturesQuotaPageState();
}

class _MSXRwaFuturesQuotaPageState extends State<MSXRwaFuturesQuotaPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  /// 和合约页一样先给空串。LifecycleMixin 会在 super.initState 里派发 push。
  String _controllerTag = '';

  late final MSXRwaFuturesQuotaPageController controller;
  late TabController _tabController;
  Worker? _tabsWorker;
  bool _tabSyncScheduled = false;
  StreamSubscription<MSXLanChangeNotify>? _lanSubscription;
  StreamSubscription<MSXAppTabSelectEvent>? _appTabSubscription;

  @override
  void initState() {
    super.initState();
    _controllerTag = widget.inputKey ?? 'rwa_futures_main';
    controller = Get.put(
      MSXRwaFuturesQuotaPageController(isPopup: widget.isPopup),
      tag: _controllerTag,
    );
    _tabController = TabController(length: 1, vsync: this);
    _tabsWorker = ever(controller.tabs, (List<MSXQuotaItemModel> tabs) {
      if (!mounted ||
          tabs.isEmpty ||
          _tabController.length == tabs.length ||
          _tabSyncScheduled) {
        return;
      }
      // 首次加载和重试可能在同一帧补齐多次板块信息，只同步一次最新快照。
      // 不捕获可变 RxList，避免旧回调再次销毁刚创建的 TabController。
      _tabSyncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tabSyncScheduled = false;
        if (!mounted || controller.isClosed) return;
        final tabs = controller.tabs.toList(growable: false);
        if (tabs.isEmpty || _tabController.length == tabs.length) return;
        setState(() {
          _tabController.dispose();
          _tabController = TabController(
            length: tabs.length,
            vsync: this,
            initialIndex:
                widget.isPopup ? msxMarketPopupInitialTabIndex(tabs) : 0,
          );
          _tabController.addListener(_onTabChanged);
          controller.currentTabIndex.value = _tabController.index;
        });
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.loadInitialData(allTabName: context.l10n().all);
      }
    });
    _lanSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      controller.loadInitialData(allTabName: context.l10n().all, force: true);
    });
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      if (widget.isPopup) {
        return;
      }
      // 底部切到行情页时恢复 tickers@rwa，离开行情页时取消，避免后台空转。
      if (event.type == 'market' && event.index == 1) {
        controller.startWsFollow();
      } else {
        controller.stopWsFollow();
      }
    });
  }

  @override
  void dispose() {
    _tabsWorker?.dispose();
    _lanSubscription?.cancel();
    _appTabSubscription?.cancel();
    _tabController.dispose();
    Get.delete<MSXRwaFuturesQuotaPageController>(tag: _controllerTag);
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (widget.isPopup) {
      return;
    }
    if (!Get.isRegistered<MSXRwaFuturesQuotaPageController>(
        tag: _controllerTag)) {
      return;
    }
    final pageController =
        Get.find<MSXRwaFuturesQuotaPageController>(tag: _controllerTag);
    if (!pageController.isInitialDataLoaded.value) {
      return;
    }
    switch (event) {
      case LifecycleEvent.push:
      case LifecycleEvent.visible:
        pageController.startWsFollow();
        break;
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        pageController.stopWsFollow();
        break;
      case LifecycleEvent.active:
      case LifecycleEvent.inactive:
        break;
    }
  }

  void _onTabChanged() {
    if (!mounted || _tabController.indexIsChanging) {
      return;
    }
    controller.currentTabIndex.value = _tabController.index;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      final tabs = controller.tabs;
      if (tabs.isEmpty || _tabController.length != tabs.length) {
        return MSXSpotQuotaShimmerWidget(isPopup: widget.isPopup);
      }
      final page = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isPopup)
            MSXMarketPopupTabBar(
              controller: _tabController,
              tabs: tabs,
            )
          else
            // 距热门榜单分割线 8，与自选气泡上边距一致。弹层仍走文字 Tab。
            msxQuotaCapsuleTabBar(
              context: context,
              controller: _tabController,
              mediumCompact: true,
              labels: tabs.map((item) => item.name ?? '').toList(),
            ),
          if (widget.isPopup) const MSXCommonDividerLine(),
          Expanded(
            child: ExtendedTabBarView(
              controller: _tabController,
              children: tabs
                  // 板块异步补齐或重排时按业务 ID 保留正确的列表 State，
                  // 不把旧板块的控制器留给同一索引处的新板块。
                  .map((tab) => MSXRwaFuturesQuotaList(
                        key: ValueKey(tab.id),
                        index: tabs.indexOf(tab),
                        tabBean: tab,
                        isPopup: widget.isPopup,
                        inputKey: widget.inputKey,
                        pageTag: _controllerTag,
                        controllerFactory: widget.listControllerFactory == null
                            ? null
                            : () => widget.listControllerFactory!(
                                tab, tabs.indexOf(tab), _controllerTag),
                        onSymbolSelected: widget.onSymbolSelected,
                      ))
                  .toList(),
            ),
          ),
        ],
      );
      if (widget.isPopup) {
        return page;
      }
      // 总览头部还占着屏幕时，板块 Tab 这 36 像素放不进剩余高度，裁掉而不是撑出黄条。
      return MSXQuotaShortBodyClip(child: page);
    });
  }

  @override
  bool get wantKeepAlive => true;
}
