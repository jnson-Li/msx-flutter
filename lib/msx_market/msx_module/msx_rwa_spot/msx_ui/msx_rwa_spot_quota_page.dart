import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tab_bar.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tabs.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';

/// 行情页 RWA 现货。结构对齐现货：二级胶囊板块 + 各板块列表。
class MSXRwaSpotQuotaPage extends StatefulWidget {
  const MSXRwaSpotQuotaPage({
    super.key,
    this.isPopup = false,
    this.inputKey,
    this.onSymbolSelected,
  });

  /// K 线切换弹层复用本页时为 true，点击只回传交易对，不新开详情。
  final bool isPopup;

  /// 弹层使用独立 Get 标签，避免关掉弹层时清掉行情页的 controller。
  final String? inputKey;

  final ValueChanged<String>? onSymbolSelected;

  @override
  State<MSXRwaSpotQuotaPage> createState() => _MSXRwaSpotQuotaPageState();
}

class _MSXRwaSpotQuotaPageState extends State<MSXRwaSpotQuotaPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late final MSXRwaSpotQuotaPageController controller;

  /// 和现货页一样先给空串。LifecycleMixin 会在 super.initState 里派发 push。
  String _controllerTag = '';
  late TabController _tabController;
  Worker? _tabsWorker;
  StreamSubscription<MSXLanChangeNotify>? _lanSubscription;
  StreamSubscription<MSXAppTabSelectEvent>? _appTabSubscription;

  @override
  void initState() {
    super.initState();
    _controllerTag = widget.inputKey ?? 'rwa_spot_main';
    controller = Get.put(
      MSXRwaSpotQuotaPageController(isPopup: widget.isPopup),
      tag: _controllerTag,
    );
    _tabController = TabController(length: 1, vsync: this);
    _tabsWorker = ever(controller.tabs, (List<MSXQuotaItemModel> tabs) {
      if (!mounted || tabs.isEmpty || _tabController.length == tabs.length) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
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
        controller.loadInitialData(allTabName: context.l10n().qutoa_all_name);
      }
    });
    _lanSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      controller.loadInitialData(
        allTabName: context.l10n().qutoa_all_name,
        force: true,
      );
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
    Get.delete<MSXRwaSpotQuotaPageController>(tag: _controllerTag);
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (widget.isPopup) {
      return;
    }
    // 和现货页一样：push 发生在 Get.put 之前，标签还是空串，这里查不到就跳过。
    final MSXRwaSpotQuotaPageController? pageController =
        Get.isRegistered<MSXRwaSpotQuotaPageController>(tag: _controllerTag)
            ? Get.find<MSXRwaSpotQuotaPageController>(tag: _controllerTag)
            : null;
    if (pageController == null || !pageController.isInitialDataLoaded.value) {
      return;
    }
    switch (event) {
      case LifecycleEvent.push:
        pageController.startWsFollow();
        break;
      case LifecycleEvent.visible:
        pageController.startWsFollow();
        break;
      case LifecycleEvent.invisible:
        pageController.stopWsFollow();
        break;
      case LifecycleEvent.pop:
        pageController.stopWsFollow();
        break;
      case LifecycleEvent.active:
        break;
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
            ),
          if (!widget.isPopup)
            // 距热门榜单分割线 8，与自选气泡上边距一致。板块铺满屏幕宽度。
            Container(
              height: 36,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              color: context.cvColors().bgFirst,
              child: SizedBox(
                height: 28,
                width: double.infinity,
                child: TabBar(
                  dividerHeight: 0,
                  indicatorWeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: _tabController,
                  isScrollable: true,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicator: BoxDecoration(
                    color: context.cvColors().container,
                    borderRadius: const BorderRadius.all(Radius.circular(999)),
                  ),
                  labelColor: context.cvColors().textFirst,
                  labelStyle: context.cvColors().textFirst.s12W500,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s12W500,
                  labelPadding: const EdgeInsets.only(right: 8),
                  tabs: tabs
                      .map((item) => msxQuotaCapsuleTab(item.name ?? ''))
                      .toList(),
                ),
              ),
            ),
          if (widget.isPopup) const MSXCommonDividerLine(),
          Expanded(
            child: ExtendedTabBarView(
              controller: _tabController,
              cacheExtent: widget.isPopup ? 5 : 15,
              children: tabs
                  .map((tab) => MSXRwaSpotQuotaList(
                        index: tabs.indexOf(tab),
                        tabBean: tab,
                        isPopup: widget.isPopup,
                        inputKey: widget.inputKey,
                        pageTag: _controllerTag,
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
      return LayoutBuilder(
        builder: (context, constraints) {
          if (!constraints.hasBoundedHeight || constraints.maxHeight >= 36) {
            return page;
          }
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: constraints.maxHeight,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: 36,
                    maxHeight: 36,
                    child: page,
                  ),
                ),
              ),
            ],
          );
        },
      );
    });
  }

  @override
  bool get wantKeepAlive => true;
}
