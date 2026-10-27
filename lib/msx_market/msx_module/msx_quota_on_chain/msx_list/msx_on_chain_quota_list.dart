import 'dart:async';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_list/msx_on_chain_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_widget/msx_on_chain_drawer_symbol_widget.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_widget/msx_on_chain_sort_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_widget/msx_on_chain_symbol_item_widget.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:auto_size_text/auto_size_text.dart';

class MSXOnChainQuotaListWidget extends StatefulWidget {
  const MSXOnChainQuotaListWidget({super.key, 
    required this.chainModel,
    this.sceneType = MSXSceneType.normal,
    this.isPopup = false,
    this.clickSymbolCallback,
    this.chainSelector,
    this.tag = "chain_quota_normal",
  });

  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;
  final MSXSceneType sceneType;
  final bool isPopup;
  final MSXChainListModel chainModel;
  final String tag;
  final Widget? chainSelector;

  @override
  State<MSXOnChainQuotaListWidget> createState() => MSXOnChainQuotaListWidgetState();
}

class MSXOnChainQuotaListWidgetState extends State<MSXOnChainQuotaListWidget> {
  /// 列表控制器
  late MSXOnChainQuotaListController logic;

  /// 刷新控制器
  late RefreshController _refreshController;

  /// 语言监听
  StreamSubscription? _lanChangeSubscription;

  /// 所有榜单的展示总宽度，用于判断是否改变布局方式
  /// 小于临界值，则网络选择器固定在榜单右侧
  /// 大于临界值，则网络选择器固定在时间前面
  double totalTabBarW = 16;

  @override
  void initState() {
    if (Get.isRegistered<MSXOnChainQuotaListController>(tag: controllerTag)) {
      logic = Get.find<MSXOnChainQuotaListController>(tag: controllerTag);
    } else {
      logic = Get.put(
        MSXOnChainQuotaListController(
          widget.chainModel,
          tag: widget.tag,
        ),
        tag: controllerTag,
      );
    }
    _refreshController = RefreshController();

    // 语言切换事件监听
    _calculateTotalTabBarWidth();
    _lanChangeSubscription = eventBus.on<MSXLanChangeNotify>().listen((event) {
      if (mounted) {
        setState(() {
          _calculateTotalTabBarWidth();
        });
      }
    });

    super.initState();
  }

  String get controllerTag => widget.tag + (widget.chainModel.chainName ?? '');

  void _calculateTotalTabBarWidth() {
    totalTabBarW = 16;
    widget.chainModel.plateList?.forEach((e) {
      totalTabBarW += calculateTextWidth(
        e.displayName ?? "",
        // context.cvColors().textFirst.s14W500,
        const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.428,
          fontFamily: "Switzer",
          fontFamilyFallback: ['PingFang SC', 'Roboto'],
        ),
      );
      totalTabBarW += 16;
    });
  }

  @override
  void dispose() {
    _refreshController.dispose();
    Get.delete<MSXOnChainQuotaListController>(tag: controllerTag);
    _lanChangeSubscription?.cancel();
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

  /// 板块tabBar
  Widget _createTabBar() {
    return GetBuilder(
      tag: controllerTag,
      id: MSXOnChainQuotaListController.onChainCurrentPlateUpdate,
      builder: (MSXOnChainQuotaListController c) {
        if (c.currentLevelOnePlateModel == null) {
          return const SizedBox();
        }
        if (c.currentLevelOnePlateModel!.subPlateList != null &&
            c.currentLevelOnePlateModel!.subPlateList!.isNotEmpty) {
          // 返回两个层级的榜单样式
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _createLevelOneTabBar(),
              _createLevelTwoTabBar(),
            ],
          );
        } else {
          // 返回一个层级的的榜单样式
          return _createLevelOneTabBar();
        }
      },
    );
  }

  /// 一级榜单样式
  Widget _createLevelOneTabBar() {
    if (widget.chainModel.plateList.isEmptyOrNull) {
      return const SizedBox();
    }
    int defaultIndex = 0;
    int match = widget.chainModel.plateList!.indexWhere((e) {
      return e.plateId == logic.chainModel.selectedPlateId;
    });
    defaultIndex = match >= 0 ? match : 0;

    // 网络选择器是否紧跟在榜单TabBar后面
    bool bFlow = false;
    if (widget.isPopup) {
      bFlow = false;
    } else {
      // 6(左边距)+16(图标)+4(图文间距)+60(名称maxW)+4(文箭头间距)+12(箭头)+6(右边距)
      double chainSelMaxW = 108;
      // 10(两选择器间距)+0.5(竖线)+16(线和文本间距)+25(名称maxW)+3(文箭头间距)+12(箭头)+16(右边距)
      double timeSelMaxW = logic.allSelectTimes.isEmpty ? 0 : 82.5;
      // 容错buff
      double buff = 30;
      bFlow = totalTabBarW < kJCScreenUtil.screenWidth - chainSelMaxW - timeSelMaxW - buff;
    }

    // 榜单TabBar
    Widget plateTabBar = Stack(
      children: [
        Container(
          height: 40,
          alignment: Alignment.centerLeft,
          child: DefaultTabController(
            length: widget.chainModel.plateList?.length ?? 1,
            initialIndex: defaultIndex,
            child: TabBar(
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              isScrollable: true,
              indicator: const UnderlineTabIndicator(
                borderSide: BorderSide.none, // 设置边框为无
              ),
              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              indicatorWeight: 0,
              labelColor: context.cvColors().textFirst,
              labelStyle: context.cvColors().textFirst.s14W500,
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle: context.cvColors().textThird.s14W500,
              tabs: widget.chainModel.plateList!.map((plateModel) {
                return Tab(
                  text: plateModel.displayName ?? "",
                  height: 40,
                );
              }).toList(),
              onTap: (index) async {
                final plateModel = widget.chainModel.plateList![index];
                logic.onPlateChange(plateModel);
              },
            ),
          ),
        ),
        // 右侧渐变蒙版
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              width: 30, // 渐变宽度
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    context.cvColors().layerModel.withValues(alpha: 0.0), // 透明
                    context.cvColors().layerModel, // 背景色
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
    if (!bFlow) {
      plateTabBar = Expanded(child: plateTabBar);
    }

    return Row(
      children: [
        plateTabBar,
        if (widget.chainSelector != null) ...[
          widget.chainSelector!,
        ],
        if (bFlow) const Spacer(),
        _createTimeSelector(),
      ],
    );
  }

  /// 计算文本显示宽度
  double calculateTextWidth(
    String text,
    TextStyle style, {
    double maxWidth = double.infinity,
  }) {
    final safeText = text.characters.string;
    final TextPainter textPainter = TextPainter(
      text: TextSpan(text: safeText, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: 0, maxWidth: maxWidth);
    return textPainter.width;
  }

  /// 二级榜单样式
  Widget _createLevelTwoTabBar() {
    if (logic.currentLevelOnePlateModel == null) {
      return const SizedBox();
    }
    List<MSXChainPlateModel>? subPlateList = logic.currentLevelOnePlateModel!.subPlateList;
    if (subPlateList.isEmptyOrNull) {
      return const SizedBox();
    }
    int defaultIndex = 0;
    int match = subPlateList!.indexWhere((e) {
      return e.plateId == logic.currentLevelOnePlateModel!.selectedSubPlateId;
    });
    defaultIndex = match >= 0 ? match : 0;
    return Container(
      height: 40,
      width: MediaQuery.of(context).size.width,
      alignment: Alignment.centerLeft,
      child: DefaultTabController(
        length: subPlateList.length,
        initialIndex: defaultIndex,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TabBar(
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            isScrollable: true,
            indicator: BoxDecoration(
              color: context.cvColors().layerCard,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            labelPadding: const EdgeInsets.only(left: 6, right: 6, top: 4, bottom: 4),
            indicatorWeight: 0,
            labelColor: context.cvColors().textFirst,
            labelStyle: context.cvColors().textFirst.s12W400,
            unselectedLabelColor: context.cvColors().textThird,
            unselectedLabelStyle: context.cvColors().textThird.s12W400,
            tabs: subPlateList.map((plateModel) {
              return Tab(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(plateModel.displayName ?? ""),
                ),
              );
            }).toList(),
            onTap: (index) async {
              final plateModel = subPlateList[index];
              logic.onPlateChange(plateModel);
            },
          ),
        ),
      ),
    );
  }

  /// 时间选择器
  Widget _createTimeSelector() {
    return GetBuilder(
      tag: controllerTag,
      id: MSXOnChainQuotaListController.onChainCurrentPlateUpdate,
      builder: (MSXOnChainQuotaListController c) {
        if (c.allSelectTimes.isEmpty) {
          return const SizedBox(width: 16);
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 10),
            Container(
              width: 0.5,
              height: 20,
              color: context.cvColors().borderSubtle,
            ),
            const SizedBox(width: 16),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () async {
                int defaultIndex = 0;
                if (c.intervalSelectedIndex < c.allSelectTimes.length) {
                  defaultIndex = c.intervalSelectedIndex;
                }
                int? index = await showItemChooseDialogV3(
                  context,
                  title: context.l10n().market_on_chain_refresh_time,
                  list: c.allSelectTimes,
                  selectedIndex: defaultIndex,
                );
                if (index != null && c.intervalSelectedIndex != index) {
                  c.onIntervalChange(index);
                }
              },
              child: Container(
                alignment: Alignment.center,
                height: 22,
                child: Row(
                  children: [
                    GetBuilder(
                      tag: controllerTag,
                      id: MSXOnChainQuotaListController.onChainIntervalUpdate,
                      builder: (MSXOnChainQuotaListController vc) {
                        int index = 0;
                        if (vc.intervalSelectedIndex < logic.allSelectTimes.length) {
                          index = vc.intervalSelectedIndex;
                        }
                        var interval = vc.allSelectTimes[index];
                        return ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 25,
                          ),
                          child: AutoSizeText(
                            interval,
                            style: context.cvColors().textFirst.s12W500,
                            strutStyle: const StrutStyle(
                              forceStrutHeight: true,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            minFontSize: 8,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 3),
                    context.walletDropDownImage()
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        );
      },
    );
  }

  /// 排序头部组件
  Widget _createSortBar() {
    return GetBuilder<MSXOnChainQuotaListController>(
      tag: controllerTag,
      id: MSXOnChainQuotaListController.onChainQuotaListUpdate,
      builder: (logic) {
        return Offstage(
          offstage: logic.listData.isEmpty,
          child: MSXOnChainSortListHeader(
            sortTypeCallback: (value) {
              logic.sortType = value;
              logic.loadData(true, bWaitingRefresh: false);
            },
            isPopup: widget.sceneType == MSXSceneType.drawer,
          ),
        );
      },
    );
  }

  /// 列表
  Widget _createListView() {
    return Obx(() {
      return logic.isWaiting.value
          ? const MSXSpotListSkeleton(showTabHeader: false)
          : GetBuilder<MSXOnChainQuotaListController>(
              tag: controllerTag,
              id: MSXOnChainQuotaListController.onChainQuotaListUpdate,
              builder: (logic) {
                return SmartRefresher(
                  controller: _refreshController,
                  enablePullUp: logic.hasNext,
                  enablePullDown: true,
                  onRefresh: () async {
                    await logic.loadData(true, bWaitingRefresh: false);
                    _refreshController.refreshCompleted();
                  },
                  onLoading: () async {
                    await logic.loadData(false);
                    _refreshController.loadComplete();
                  },
                  child: logic.listData.isEmpty
                      ? const MSXEmptyDataWidget(top: 90, isCenter: false)
                      : ListView.builder(
                          itemExtent: 60,
                          // shrinkWrap: true,
                          itemCount:
                              widget.isPopup ? logic.listData.length : logic.listData.length + 1,
                          padding: widget.sceneType == MSXSceneType.drawer
                              ? EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight)
                              : const EdgeInsets.only(bottom: 10),
                          // physics: NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            if (!widget.isPopup && index == logic.listData.length) {
                              // 最后一个索引，返回占位部件 为底部导航流出空间
                              return const SizedBox(height: 80);
                            }
                            if (widget.sceneType == MSXSceneType.drawer) {
                              return MSXOnChainDrawerSymbolWidget(
                                data: logic.listData[index],
                                clickSymbolCallback: (value) {
                                  widget.clickSymbolCallback?.call(value);
                                },
                              );
                            }
                            return MSXOnChainSymbolItemWidget(
                              data: logic.listData[index],
                              index: index,
                            );
                          },
                        ),
                );
              },
            );
    });
  }
}
