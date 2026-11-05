import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_custom_indicator.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_controller/msx_stocks_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_stocks_quota_list.dart';

/// 股票行情页
class MSXStocksQuotaPage extends StatefulWidget {
  const MSXStocksQuotaPage({super.key,
    this.isPopup = false,
    this.inputKey,
    this.clickSymbolCallback
  });

  /// 是否作为弹窗使用
  final bool isPopup;

  /// 页面实例唯一标识，用于隔离列表控制器
  final String? inputKey;

  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;

  @override
  State<MSXStocksQuotaPage> createState() => MSX_JuStocksQuotaPageState();
}

class MSX_JuStocksQuotaPageState extends State<MSXStocksQuotaPage>
    with TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late MSXStocksQuotaPageController controller;
  late TabController _tabController;
  late StreamSubscription _lanChangeSubscription;
  StreamSubscription? _marketTabSubscription;
  String _controllerTag = '';

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  @override
  void initState() {
    super.initState();

    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
    
    _controllerTag = widget.inputKey ?? 'stocks_main';
    if (Get.isRegistered<MSXStocksQuotaPageController>(tag: _controllerTag)) {
      controller = Get.find(tag: _controllerTag);
    } else {
      controller = Get.put(MSXStocksQuotaPageController(), permanent: true,tag: _controllerTag);
    }
    controller.needFav = widget.isPopup;
    _tabController = TabController(length: 1, vsync: this);
    _attachTabControllerListener();

    // 监听tabs变化并更新TabController
    ever(controller.tabs, (List<MSXQuotaItemModel> tabs) {
      if (mounted && tabs.isNotEmpty && _tabController.length != tabs.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              int index = widget.isPopup? 1 : 0;
              _tabController.dispose();
              _tabController = TabController(
                length: tabs.length,
                vsync: this,
                initialIndex:index,
              );
              _attachTabControllerListener();
              // 初始化选中项（索引与对象）
              controller.currentTabIndex.value = _tabController.index;
              if (_tabController.index >= 0 &&
                  _tabController.index < controller.tabs.length) {
                controller.currentTab.value =
                    controller.tabs[_tabController.index];
              } else {
                controller.currentTab.value = null;
              }
            });
          }
        });
      }
    });

    // 初始化数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.loadInitialData(context);
      }
    });

    _lanChangeSubscription =
        eventBus.on<MSXLanChangeNotify>().listen((event) {
          if (!mounted) {
            return;
          }
          controller.loadInitialData(context);
        });

    _marketTabSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      if (event.firstTab == "stocks") {
        _tabController.animateTo(0);
      }
    });

  }

  @override
  void dispose() {
    // 页面销毁时上报停留时长
    _trackStayTime();

    _tabController.dispose();
    _lanChangeSubscription.cancel();
    _marketTabSubscription?.cancel();
    Get.delete<MSXStocksQuotaPageController>(tag: _controllerTag);
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (widget.isPopup) {
      return;
    }
    
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXQuotaMainTracker.trackQuotaStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Equity',
      );
      _visibleTimestamp = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return VisibilityDetector(
      key: const Key('stocks_quota_page'),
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
      child: Obx(() {
      spotLog('[MSXStocksQuotaPage] build - tabs数量: ${controller.tabs.length}',
          tag: 'StocksUI');
      if (controller.tabs.isEmpty) {
        spotLog('[MSXStocksQuotaPage] build - tabs为空', tag: 'SpotUI');
        return const MSXSpotQuotaShimmerWidget();
      }

      // 安全检查：确保TabController长度与tabs数量匹配
      if (_tabController.length != controller.tabs.length) {
        spotLog('[MSXStocksQuotaPage] build - TabController长度不匹配', tag: 'SpotUI');
        return const MSXSpotQuotaShimmerWidget();
      }

      spotLog(
          '[MSXStocksQuotaPage] build - 准备渲染Column，TabController长度: ${_tabController.length}',
          tag: 'SpotUI');
      
      // 仅上报一次加载时长
      if (!_hasReportedLoadTime && _visibleTimestamp != null) {
        _hasReportedLoadTime = true;
        final endTime = DateTime.now().millisecondsSinceEpoch;
        final loadTimeDiff = endTime - _visibleTimestamp!;
        MSXQuotaMainTracker.trackQuotaLoadTime(
          subTab: 'Equity',
          loadTimeDiff: loadTimeDiff,
        );
        spotLog('[MSXStocksQuotaPage] 上报加载时长埋点: $loadTimeDiff ms', tag: 'StocksUI');
      }
      
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 一级 Tab divider 与二级 Tab 之间间距 8px（设计稿 gap-8）
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: TabBar(
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              dividerHeight: 0,
              onTap: (int index) {
                controller.currentTabIndex.value = index;
                if (index >= 0 && index < controller.tabs.length) {
                  controller.currentTab.value = controller.tabs[index];
                }
                spotLog(
                    '[MSXStocksQuotaPage] TabBar onTap - index: $index, currentTab: ${controller.currentTab.value?.name}',
                    tag: 'SpotUI');
              },
              padding: const EdgeInsets.only(left: 8, right: 16),
              labelColor: context.cvColors().textFirst,
              unselectedLabelColor: context.cvColors().textThird,
              labelStyle: widget.isPopup
                  ? context.cvColors().textFirst.s16W600
                  : context.cvColors().textFirst.s14W500,
              unselectedLabelStyle: widget.isPopup
                  ? context.cvColors().textThird.s16W600
                  : context.cvColors().textThird.s14W500,
              labelPadding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
              indicator: widget.isPopup
                  ? const MSXSpotCustomIndicator(radius: 1)
                  : const UnderlineTabIndicator(
                borderSide: BorderSide.none, // 设置边框为无
              ),
              tabs: controller.tabs
                  .map((item) => Padding(
                        padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
                        child: Tab(
                          text: item.name ?? '',
                          height: 44,
                        ),
                      ))
                  .toList(),
            ),
          ),
          // Divider(height: 1, color: context.cvColors().borderSubtle),
          Expanded(
            child: ExtendedTabBarView(
              controller: _tabController,
              cacheExtent: controller.tabs.length,
              children: controller.tabs
                  .map((tab) => MSXStocksQuotaList( // 使用股票专用列表
                index: controller.tabs.indexOf(tab),
                tabBean: tab,
                isPopup: widget.isPopup,
                inputKey: widget.inputKey,
                clickSymbolCallback: (map) {
                  widget.clickSymbolCallback?.call(map);
                },
              ))
                  .toList(),
            ),
          ),
        ],
      );
      }),
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        if(controller.tabs.isEmpty){
          controller.loadInitialData(context);
        }
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.pop:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
    }
  }

}

extension MSXTabControllerListener on MSX_JuStocksQuotaPageState {
  void _attachTabControllerListener() {
    _tabController.addListener(_onTabControllerTick);
  }

  void _onTabControllerTick() {
    if (!mounted) return;
    // 在动画结束或滑动完成时更新当前索引
    if (!_tabController.indexIsChanging) {
      final int idx = _tabController.index;
      controller.currentTabIndex.value = idx;
      if (idx >= 0 && idx < controller.tabs.length) {
        controller.currentTab.value = controller.tabs[idx];
      }
    }
    spotLog(
        '[MSXStocksQuotaPage] TabBar onTap - index: ${_tabController.index}, currentTab: ${controller.currentTab.value?.name}',
        tag: 'SpotUI');
  }
}
