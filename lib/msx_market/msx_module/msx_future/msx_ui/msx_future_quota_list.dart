import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_quota_drawer_list_item.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_future_quota_header.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_normal/msx_future_quota_normal_list_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

///行情列表
class MSXFutureQuotaList extends StatefulWidget {
  const MSXFutureQuotaList({
    super.key,
    required this.index,
    required this.tabBean,
    this.isPopup = false,
    this.inputKey,
  });

  final MSXQuotaItemModel tabBean;
  final int index;
  final bool isPopup;
  final String? inputKey;

  @override
  State<MSXFutureQuotaList> createState() => MSX_JuFutureQuotaListState();
}

class MSX_JuFutureQuotaListState extends State<MSXFutureQuotaList> {
  /// Controller Tag，确保每个列表有独立的controller（包含输入Key区分不同页面实例）
  String get controllerTag =>
      'future_quota_${widget.inputKey ?? 'default'}_${widget.index}_${widget.tabBean.id}';

  /// 获取Controller
  MSXFutureQuotaListController get controller =>
      Get.find<MSXFutureQuotaListController>(tag: controllerTag);

  late final ScrollController _verticalScrollController;
  Timer? _verticalScrollStopTimer;
  late StreamSubscription _marketTabSubscription;

  @override
  void initState() {
    super.initState();
    futureLog('[FutureQuotaList] initState - controllerTag: $controllerTag',
        tag: 'FutureUI');
    // 确保控制器在生命周期监听开始前初始化
    _initController();
    _verticalScrollController = ScrollController();
    _verticalScrollController.addListener(_onVerticalScrollChanged);

    _marketTabSubscription = eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      if (event.firstTab == "futures") {
        if (event.secondTab == "U_BASED" && event.thirdTab == "all" && controller.subplates.isNotEmpty) {
          controller.selectSubplate(controller.subplates[0]);
        }
      }
    });
  }

  /// 初始化Controller
  void _initController() {
    if (!Get.isRegistered<MSXFutureQuotaListController>(tag: controllerTag)) {
      Get.put(
        MSXFutureQuotaListController(
          tabBean: widget.tabBean,
          index: widget.index,
          isPopup: widget.isPopup,
          pageControllerTag: widget.inputKey ?? 'future_main',
        ),
        tag: controllerTag,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          controller.isUserVerticalScrolling.value = false;
        }
      });
    }
  }

  void _onVerticalScrollChanged() {
    if (!mounted) return;
    if (!controller.isUserVerticalScrolling.value) {
      controller.isUserVerticalScrolling.value = true;
      futureLog(
          '[FutureQuotaList] scrollingWorker ${widget.tabBean.name ?? widget.tabBean.i18nNameBuilder?.call(context)} 垂直滚动开始',
          tag: 'FutureUI');
    }
    _verticalScrollStopTimer?.cancel();
    _verticalScrollStopTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      controller.isUserVerticalScrolling.value = false;
      futureLog(
          '[FutureQuotaList] scrollingWorker ${widget.tabBean.name ?? widget.tabBean.i18nNameBuilder?.call(context)} 垂直滚动停止',
          tag: 'FutureUI');
    });
  }

  @override
  void dispose() {
    // 清理Controller
    if (Get.isRegistered<MSXFutureQuotaListController>(tag: controllerTag)) {
      Get.delete<MSXFutureQuotaListController>(tag: controllerTag);
    }

    _verticalScrollController.removeListener(_onVerticalScrollChanged);
    _verticalScrollStopTimer?.cancel();
    _verticalScrollController.dispose();
    _marketTabSubscription.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _createTabBar(),
        _createSortBar(),
        Expanded(child: _createListView()),
      ],
    );
  }

  /// 二级板块tabBar
  Widget _createTabBar() {
    return Obx(() {
      if (controller.subplates.isEmpty) {
        return const SizedBox();
      }
      return Container(
        height: 40,
        alignment: Alignment.centerLeft,
        child: DefaultTabController(
          length: controller.subplates.length,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TabBar(
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              indicator: BoxDecoration(
                color: context.cvColors().layerCard,
                borderRadius: BorderRadius.all(Radius.circular(4)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              labelPadding: EdgeInsets.only(left: 6, right: 6, top: 4, bottom: 4),
              indicatorWeight: 0,
              labelColor: context.cvColors().textFirst,
              labelStyle: context.cvColors().textFirst.s12W400,
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle: context.cvColors().textThird.s12W400,
              tabs: _buildListTypeTab(),
              onTap: (index) async {
                controller.isLoading.value = true;
                var subplate = controller.subplates[index];
                controller.selectSubplate(subplate).then((value) {
                  controller.isLoading.value = false;
                }).catchError((error) {
                  controller.isLoading.value = false;
                });
              },
            ),
          ),
        ),
      );
    });
  }

  /// 二级板块tabBar
  List<Widget> _buildListTypeTab() {
    return controller.subplates.map((e) {
      return Tab(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(e.name ?? e.i18nNameBuilder?.call(context) ?? ''),
        ),
      );
    }).toList();
  }

  /// 排序头部组件
  Widget _createSortBar() {
    return GetBuilder<MSXFutureQuotaListController>(
      tag: controllerTag,
      id: MSXFutureQuotaListController.quotaListUpdate,
      builder: (controller) {
        return Offstage(
          offstage: controller.listData.isEmpty,
          child: MSXFutureQuotaHeader(
            isPopup: widget.isPopup,
            sortTypeCallback: (value) {
              controller.sortData(value);
            },
          ),
        );
      },
    );
  }

  /// 列表
  Widget _createListView() {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight =
        window.viewPadding.bottom / window.devicePixelRatio;

    return Obx(() {
      return controller.isLoading.value
          ? MSXSpotQuotaShimmerWidget()
          : GetBuilder<MSXFutureQuotaListController>(
              tag: controllerTag,
              id: MSXFutureQuotaListController.quotaListUpdate,
              builder: (controller) {
                return SmartRefresher(
                  controller: controller.refreshController,
                  enablePullUp: false,
                  enablePullDown: true,
                  onRefresh: () async {
                    await controller.refreshData(
                      forceRefresh: true,
                      isRefreshMarketConfig: true,
                    );
                  },
                  child: controller.listData.isEmpty
                          ? MSXEmptyDataWidget(top: 90, isCenter: false)
                          : CustomScrollView(
                              controller: _verticalScrollController,
                              // 增加缓存区域，减少频繁的widget创建销毁
                              cacheExtent: 500,
                              slivers: [
                                // ListView 区域 - 保持固定高度优化
                                SliverFixedExtentList(
                                  itemExtent: 60,
                                  // 增加高度以避免溢出，全局字体设置: 两个主题都设置了 fontFamily: "HarmonyOS"，字体回退机制: 有 fontFamilyFallback: const ['PingFang SC', 'Roboto']
                                  delegate: SliverChildBuilderDelegate(
                                    widget.isPopup
                                        ? _itemBuilderPopup
                                        : _itemBuilder,
                                    childCount: controller.listData.length,
                                    // 性能优化参数
                                    addAutomaticKeepAlives: false,
                                    addRepaintBoundaries: true,
                                    addSemanticIndexes: false, // 减少语义索引计算
                                  ),
                                ),
                                // 弹窗模式底部让出可显示距离，非弹窗模式，底部让出80导航栏高度
                                SliverToBoxAdapter(
                                  child: SizedBox(
                                    height:
                                    widget.isPopup ? statusBarHeight : 80,
                                  ),
                                ),
                              ],
                            ),
                );
              },
            );
    });
  }

  /// 侧边栏合约行情Item
  Widget? _itemBuilderPopup(BuildContext context, int index) {
    // 确保控制器已注册
    if (!Get.isRegistered<MSXFutureQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }

    final symbol = controller.listData[index].symbol ?? '';
    if (symbol.isNullOrEmpty == true) {
      return const SizedBox();
    }

    final updateId = controller.getQuotaItemUpdateId(symbol);
    // 使用RepaintBoundary包装以减少重绘影响
    return RepaintBoundary(
      child: GetBuilder<MSXFutureQuotaListController>(
        tag: controllerTag,
        id: updateId,
        builder: (controller) {
          if (index >= controller.listData.length) return const SizedBox();
          MSXFuturesQuotaListBean bean = controller.listData[index];
          return MSXFutureQuotaDrawerItem(
            bean: bean,
            index: index,
            controller: controller,
          );
        },
      ),
    );
  }

  /// 合约行情Item
  Widget? _itemBuilder(BuildContext context, int index) {
    // 确保控制器已注册
    if (!Get.isRegistered<MSXFutureQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }

    final symbol = controller.listData[index].symbol ?? '';
    if (symbol.isNullOrEmpty == true) {
      return const SizedBox();
    }

    final updateId = controller.getQuotaItemUpdateId(symbol);
    // 使用RepaintBoundary包装以减少重绘影响
    return RepaintBoundary(
      child: GetBuilder<MSXFutureQuotaListController>(
        tag: controllerTag,
        id: updateId,
        builder: (controller) {
          if (index >= controller.listData.length) return const SizedBox();
          MSXFuturesQuotaListBean bean = controller.listData[index];
          return MSXFutureQuotaNormalItem(
            bean: bean,
            index: index,
            controller: controller,
          );
        },
      ),
    );
  }
}
