import 'dart:async';
import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_quota_tabs.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_drawer_tab_index.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_custom_indicator.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';

class MSXFutureQuotaPage extends StatefulWidget {
  const MSXFutureQuotaPage({
    super.key,
    this.isPopup = false,
    this.inputKey,
    this.controllerBuilder,
    this.tabListBuilder,
  });

  /// 是否作为弹窗使用
  final bool isPopup;

  /// 页面实例唯一标识，用于隔离列表控制器
  final String? inputKey;

  /// 测试注入页面控制器。为空时仍创建真实控制器。
  final MSXFutureQuotaPageController Function()? controllerBuilder;

  /// 测试注入板块对应的列表。为空时仍使用真实列表。
  final Widget Function(MSXQuotaItemModel tab, int index)? tabListBuilder;

  @override
  State<MSXFutureQuotaPage> createState() => MSX_JuFutureQuotaPageState();
}

class MSX_JuFutureQuotaPageState extends State<MSXFutureQuotaPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late MSXFutureQuotaPageController controller;
  late TabController _tabController;
  StreamSubscription? _marketTabSubscription;
  StreamSubscription? _lanChangeSubscription;
  StreamSubscription? _appTabSubscription;
  String _controllerTag = '';

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 最近一次合约跳转。板块还没回来时先记下，Tab 重建后再落到对应项。
  String? _jumpSecondTab;
  String? _jumpThirdTab;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // 币对选择弹窗不处理生命周期回调，初始化时开启ws订阅，dispose关闭订阅
    if (widget.isPopup) {
      return;
    }

    futureLog(
        '[FutureQuotaPage] isPopup:${widget.isPopup} LifecycleEvent _onLifecycleEvent: ${event.name}',
        tag: 'FutureUI');

    // 可能在 initState 之前触发，兜底获取 controller
    final MSXFutureQuotaPageController? c =
        Get.isRegistered<MSXFutureQuotaPageController>(tag: _controllerTag)
            ? Get.find<MSXFutureQuotaPageController>(tag: _controllerTag)
            : null;
    if (c == null) return;

    // 若初始化尚未完成，跳过生命周期处理，待初始化完成后再生效
    if (!c.isInitialDataLoaded) {
      futureLog(
          '[FutureQuotaPage] isPopup:${widget.isPopup} onLifecycleEvent 初始化未完成，跳过。event: ${event.name}',
          tag: 'FutureUI');
      return;
    }

    switch (event) {
      case LifecycleEvent.push:
        c.startWsFollow();
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        c.startWsFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        c.stopWsFollow();
        break;
      case LifecycleEvent.pop:
        c.stopWsFollow();
        break;
    }
  }

  @override
  void initState() {
    super.initState();

    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;

    _controllerTag = widget.inputKey ?? 'future_main';
    controller = Get.put(
      widget.controllerBuilder?.call() ??
          MSXFutureQuotaPageController(isPopup: widget.isPopup),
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
              // 弹层默认停在一级「全部」。行情页没有外部跳转时也停在「全部」。
              final jumpIndex = msxFuturesQuotaTabIndex(
                tabs: tabs,
                secondTab: _jumpSecondTab,
                thirdTab: _jumpThirdTab,
              );
              final selectedIndex = jumpIndex >= 0
                  ? jumpIndex
                  : widget.isPopup
                      ? resolveFutureDrawerInitialTabIndex(tabs: tabs)
                      : 0;
              _tabController = TabController(
                length: tabs.length,
                vsync: this,
                initialIndex: selectedIndex,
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

    // 行情tab跳转事件监听
    _marketTabSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      if (event.firstTab != "futures" || !mounted) {
        return;
      }
      _jumpSecondTab = event.secondTab;
      _jumpThirdTab = event.thirdTab;
      final index = msxFuturesQuotaTabIndex(
        tabs: controller.tabs,
        secondTab: _jumpSecondTab,
        thirdTab: _jumpThirdTab,
      );
      if (index >= 0 && index < _tabController.length) {
        _tabController.animateTo(index);
      }
    });

    // 语言切换事件监听
    _lanChangeSubscription = eventBus.on<MSXLanChangeNotify>().listen((event) {
      if (!mounted) {
        return;
      }
      controller.loadInitialData(context);
    });

    // app底部tab切换事件监听
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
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
    _marketTabSubscription?.cancel();
    _lanChangeSubscription?.cancel();
    _appTabSubscription?.cancel();
    // 清理GetX控制器
    Get.delete<MSXFutureQuotaPageController>(tag: _controllerTag);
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
        subTab: 'Futures',
      );
      _visibleTimestamp = null;
    }
  }

  String _plateLabel(BuildContext context, MSXQuotaItemModel item) {
    return item.name ?? item.i18nNameBuilder?.call(context) ?? '';
  }

  void _onPlateTap(int index) {
    controller.currentTabIndex.value = index;
    if (index >= 0 && index < controller.tabs.length) {
      controller.currentTab.value = controller.tabs[index];
    }
    futureLog(
        '[FutureQuotaPage] isPopup:${widget.isPopup} TabBar onTap - index: $index, currentTab: ${controller.currentTab.value?.name}',
        tag: 'FutureUI');
  }

  // 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXQuotaMainTracker.trackQuotaLoadTime(
        subTab: 'Futures',
        loadTimeDiff: loadTimeDiff,
      );
      futureLog('[FutureQuotaPage] 上报加载时长埋点: $loadTimeDiff ms',
          tag: 'FutureUI');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: const Key('future_quota_page'),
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
        futureLog(
            '[FutureQuotaPage] isPopup:${widget.isPopup} build - tabs数量: ${controller.tabs.length}',
            tag: 'FutureUI');
        if (controller.tabs.isEmpty) {
          futureLog(
              '[FutureQuotaPage] isPopup:${widget.isPopup} build - tabs为空',
              tag: 'FutureUI');
          return MSXSpotQuotaShimmerWidget(isPopup: widget.isPopup);
        }

        // 安全检查：确保TabController长度与tabs数量匹配
        if (_tabController.length != controller.tabs.length) {
          futureLog(
              '[FutureQuotaPage] isPopup:${widget.isPopup} build - TabController长度不匹配',
              tag: 'FutureUI');
          return MSXSpotQuotaShimmerWidget(isPopup: widget.isPopup);
        }

        futureLog(
            '[FutureQuotaPage] isPopup:${widget.isPopup} build - 准备渲染Column，TabController长度: ${_tabController.length}',
            tag: 'FutureUI');

        _trackLoadTime();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 行情页一级板块用灰色气泡；交易弹层仍是文字 Tab，避免改到选币弹层。
            if (widget.isPopup)
              SizedBox(
                height: 44,
                width: double.infinity,
                child: TabBar(
                  tabAlignment: TabAlignment.start,
                  indicatorWeight: 0,
                  controller: _tabController,
                  isScrollable: true,
                  onTap: _onPlateTap,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  labelColor: context.cvColors().textFirst,
                  labelStyle: context.cvColors().textFirst.s16W500,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s16W500,
                  labelPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                  indicator: const MSXSpotCustomIndicator(radius: 1),
                  tabs: controller.tabs
                      .map((item) => Tab(
                            text: _plateLabel(context, item),
                            height: 44,
                          ))
                      .toList(),
                ),
              )
            else
              msxQuotaCapsuleTabBar(
                context: context,
                controller: _tabController,
                top: 8,
                bottom: 8,
                labels: controller.tabs
                    .map((item) => _plateLabel(context, item))
                    .toList(),
                onTap: _onPlateTap,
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
                    futureLog(
                        '[FutureQuotaPage] isPopup:${widget.isPopup} TabBarView 滑动开始',
                        tag: 'FutureUI');
                  } else if (notification is ScrollEndNotification) {
                    controller.isUserHorizontalScrolling.value = false;
                    futureLog(
                        '[FutureQuotaPage] isPopup:${widget.isPopup} TabBarView 滑动停止',
                        tag: 'FutureUI');
                  }
                  return false;
                },
                child: ExtendedTabBarView(
                  controller: _tabController,
                  cacheExtent: 15,
                  children: controller.tabs.map((tab) {
                    final index = controller.tabs.indexOf(tab);
                    return widget.tabListBuilder?.call(tab, index) ??
                        MSXFutureQuotaList(
                          index: index,
                          tabBean: tab,
                          isPopup: widget.isPopup,
                          inputKey: widget.inputKey,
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
}

extension MSXTabControllerListener on MSX_JuFutureQuotaPageState {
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
    futureLog(
      '[FutureQuotaPage] isPopup:${widget.isPopup} TabBar onTap - index: ${_tabController.index}, currentTab: ${controller.currentTab.value?.name}',
      tag: 'FutureUI',
    );
  }
}
