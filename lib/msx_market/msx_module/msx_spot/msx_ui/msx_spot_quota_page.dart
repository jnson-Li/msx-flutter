import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tab_bar.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';

/// 行情页
class MSXSpotQuotaPage extends StatefulWidget {
  const MSXSpotQuotaPage(
      {super.key,
      this.isPopup = false,
      this.inputKey,
      this.clickSymbolCallback,
      this.controllerBuilder,
      this.tabListBuilder});

  /// 是否作为弹窗使用
  final bool isPopup;

  /// 页面实例唯一标识，用于隔离列表控制器
  final String? inputKey;

  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  /// 测试注入页面控制器。为空时仍创建真实控制器。
  final MSXSpotQuotaPageController Function()? controllerBuilder;

  /// 测试注入板块对应的列表。为空时仍使用真实列表。
  final Widget Function(MSXQuotaItemModel tab, int index)? tabListBuilder;

  @override
  State<MSXSpotQuotaPage> createState() => MSX_JuSpotQuotaPageState();
}

class MSX_JuSpotQuotaPageState extends State<MSXSpotQuotaPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late MSXSpotQuotaPageController controller;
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
    
    _controllerTag = widget.inputKey ?? 'spot_main';
    controller = Get.put(
      widget.controllerBuilder?.call() ??
          MSXSpotQuotaPageController(isPopup: widget.isPopup),
      tag: _controllerTag,
    );
    _tabController = TabController(length: 1, vsync: this);
    _attachTabControllerListener();

    // 监听tabs变化并更新TabController
    ever(controller.tabs, (List<MSXQuotaItemModel> tabs) {
      if (mounted && tabs.isNotEmpty && _tabController.length != tabs.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _tabController.dispose();
              // 默认选中一级板块中的all
              int defaultSelectedIndex = 0;
              final matchIndex = tabs.indexWhere((e) {
                return e.id == MSXQuotaItemIdEnum.all.value;
              });
              if (matchIndex != -1 && widget.isPopup) {
                defaultSelectedIndex = matchIndex;
              }
              _tabController = TabController(
                length: tabs.length,
                vsync: this,
                initialIndex:defaultSelectedIndex,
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
      if (event.firstTab == "spot") {
        if (event.secondTab == "all" && _tabController.length > 0) {
          _tabController.animateTo(0);
        }
      }
    });

    eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      spotLog('MSXSpotQuotaPage MSXAppTabSelectEvent: ${event.type} ${event.index}',
          tag: 'SpotUI');
      if (widget.isPopup) {
        return;
      }
      if (event.type == 'market' && event.index == 1) {
        controller.startWsFollow();
      } else {
        controller.stopWsFollow();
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
    // 清理GetX控制器
    Get.delete<MSXSpotQuotaPageController>(tag: _controllerTag);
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
        subTab: 'Spot',
      );
      _visibleTimestamp = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return VisibilityDetector(
      key: const Key('spot_quota_page'),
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
        spotLog('[MSXSpotQuotaPage] build - tabs数量: ${controller.tabs.length}',
            tag: 'SpotUI');
        if (controller.tabs.isEmpty) {
          spotLog('[MSXSpotQuotaPage] build - tabs为空', tag: 'SpotUI');
          return MSXSpotQuotaShimmerWidget(isPopup: widget.isPopup);
        }

        // 安全检查：确保TabController长度与tabs数量匹配
        if (_tabController.length != controller.tabs.length) {
          spotLog('[MSXSpotQuotaPage] build - TabController长度不匹配', tag: 'SpotUI');
          return MSXSpotQuotaShimmerWidget(isPopup: widget.isPopup);
        }

        spotLog(
            '[MSXSpotQuotaPage] build - 准备渲染Column，TabController长度: ${_tabController.length}',
            tag: 'SpotUI');

        // 仅上报一次加载时长
        if (!_hasReportedLoadTime && _visibleTimestamp != null) {
          _hasReportedLoadTime = true;
          final endTime = DateTime.now().millisecondsSinceEpoch;
          final loadTimeDiff = endTime - _visibleTimestamp!;
          MSXQuotaMainTracker.trackQuotaLoadTime(
            subTab: 'Spot',
            loadTimeDiff: loadTimeDiff,
          );
          spotLog('[MSXSpotQuotaPage] 上报加载时长埋点: $loadTimeDiff ms', tag: 'SpotUI');
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 加密货币气泡距上方分割线 8，下面留 8。
            widget.isPopup
                ? MSXMarketPopupTabBar(
                    controller: _tabController,
                    tabs: controller.tabs,
                    onTap: (int index) {
                      controller.currentTabIndex.value = index;
                      if (index >= 0 && index < controller.tabs.length) {
                        controller.currentTab.value = controller.tabs[index];
                      }
                    },
                  )
                : Container(
                          height: 44,
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          color: context.cvColors().bgFirst,
                          // 距上方分割线 8，下方留 8。
                          child: SizedBox(
                              height: 28,
                              width: double.infinity,
                              child: TabBar(
                                dividerHeight: 0,
                                indicatorWeight: 0,
                                tabAlignment: TabAlignment.start,
                                controller: _tabController,
                                isScrollable: true,
                                onTap: (int index) {
                                  controller.currentTabIndex.value =
                                      index;
                                  if (index >= 0 &&
                                      index < controller.tabs.length) {
                                    controller.currentTab.value =
                                        controller.tabs[index];
                                  }
                                  spotLog(
                                      '[MSXSpotQuotaPage] TabBar onTap - index: $index, currentTab: ${controller.currentTab.value?.name}',
                                      tag: 'SpotUI');
                                },
                                // 指示器宽度收窄到文字胶囊，高度即 TabBar 高度(28)
                                indicatorSize:
                                    TabBarIndicatorSize.label,
                                // 选中态背景：灰色扁平胶囊（设计稿 cmpt/container + 999 圆角）
                                indicator: BoxDecoration(
                                  color:
                                      context.cvColors().container,
                                  borderRadius:
                                      const BorderRadius.all(
                                          Radius.circular(999)),
                                ),
                                labelColor:
                                    context.cvColors().textFirst,
                                labelStyle: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                                unselectedLabelColor:
                                    context.cvColors().textThird,
                                unselectedLabelStyle: context
                                    .cvColors()
                                    .textThird
                                    .s12W400,
                                // 标签间距 12px（设计稿 gap-12）
                                labelPadding:
                                    const EdgeInsets.only(right: 12),
                                tabs: controller.tabs
                                    .map((item) =>
                                        msxQuotaCapsuleTab(item.name ?? ''))
                                    .toList(),
                              ),
                            ),
                        ),
            if (widget.isPopup) const MSXCommonDividerLine(),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  // 仅监听横向的 Tab 翻页滚动，避免捕获子列表纵向滚动
                  if (notification.metrics.axis != Axis.horizontal) {
                    return false;
                  }
                  if (notification is ScrollStartNotification) {
                    controller.isUserHorizontalScrolling.value = true;
                    spotLog('[MSXSpotQuotaPage] TabBarView 滑动开始', tag: 'SpotUI');
                  } else if (notification is ScrollEndNotification) {
                    controller.isUserHorizontalScrolling.value = false;
                    spotLog('[MSXSpotQuotaPage] TabBarView 滑动停止', tag: 'SpotUI');
                  }
                  return false;
                },
                child: ExtendedTabBarView(
                  controller: _tabController,
                  cacheExtent: widget.isPopup ? 5 : 15,
                  children: controller.tabs.map((tab) {
                    final index = controller.tabs.indexOf(tab);
                    return widget.tabListBuilder?.call(tab, index) ??
                        MSXSpotQuotaList(
                          index: index,
                          tabBean: tab,
                          isPopup: widget.isPopup,
                          inputKey: widget.inputKey,
                          clickSymbolCallback: (map) {
                            widget.clickSymbolCallback?.call(map);
                          },
                        );
                  }).toList(),
                ),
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
    if (widget.isPopup) {
      return;
    }

    spotLog(
        'MSXSpotQuotaPage onLifecycleEvent isPopup: ${widget.isPopup} _onLifecycleEvent: ${event.name}',
        tag: 'SpotUI');

    // 可能在 initState 之前触发，兜底获取 controller
    final MSXSpotQuotaPageController? c =
        Get.isRegistered<MSXSpotQuotaPageController>(tag: _controllerTag)
            ? Get.find<MSXSpotQuotaPageController>(tag: _controllerTag)
            : null;
    if (c == null) return;

    // 若初始化尚未完成，跳过生命周期处理，待初始化完成后再生效
    if (!c.isInitialDataLoaded.value) {
      spotLog(
          '[MSXSpotQuotaPage] onLifecycleEvent 初始化未完成，跳过。event: ${event.name}',
          tag: 'SpotUI');
      return;
    }

    spotLog(
        'MSXSpotQuotaPage ws onLifecycleEvent isPopup: ${widget.isPopup} _onLifecycleEvent: ${event.name}');

    switch (event) {
      case LifecycleEvent.push:
        c.startWsFollow();
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        c.startWsFollow();
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        c.stopWsFollow();
        break;
      case LifecycleEvent.pop:
        c.stopWsFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
    }
  }
}

extension MSXTabControllerListener on MSX_JuSpotQuotaPageState {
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
        '[MSXSpotQuotaPage] TabBar onTap - index: ${_tabController.index}, currentTab: ${controller.currentTab.value?.name}',
        tag: 'SpotUI');
  }
}
