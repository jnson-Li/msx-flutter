import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_upcoming_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_upcoming_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_listing_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_listing_item.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_spot_debug.dart';

///行情列表
class MSXSpotQuotaList extends StatefulWidget {
  const MSXSpotQuotaList({
    super.key,
    required this.index,
    required this.tabBean,
    this.bizType = MSXBizType.spot,
    this.isPopup = false,
    this.clickSymbolCallback,
    this.inputKey,
  });

  final MSXQuotaItemModel tabBean;
  final int index;

  ///是否是弹窗
  final bool isPopup;

  final MSXBizType bizType;

  ///点击条目返回市场名称,bizType,是否是etf
  ///key:symbol,bizType,isEtf
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  final String? inputKey;

  @override
  State<MSXSpotQuotaList> createState() => MSX_JuSpotQuotaListState();
}

class MSX_JuSpotQuotaListState extends State<MSXSpotQuotaList> {
  /// Controller Tag，确保每个列表有独立的controller（包含输入Key区分不同页面实例）
  String get controllerTag =>
      'spot_quota_${widget.inputKey ?? 'default'}_${widget.index}_${widget.tabBean.id}';

  /// 获取Controller
  MSXSpotQuotaListController get controller =>
      Get.find<MSXSpotQuotaListController>(tag: controllerTag);

  late final ScrollController _verticalScrollController;
  Timer? _verticalScrollStopTimer;

  @override
  void initState() {
    super.initState();
    spotLog('[SpotQuotaList] initState - controllerTag: $controllerTag',
        tag: 'SpotUI');
    // 确保控制器在生命周期监听开始前初始化
    _initController();
    _verticalScrollController = ScrollController();
    _verticalScrollController.addListener(_onVerticalScrollChanged);
  }

  @override
  void dispose() {
    // 清理Controller
    if (Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      Get.delete<MSXSpotQuotaListController>(tag: controllerTag);
    }

    _verticalScrollController.removeListener(_onVerticalScrollChanged);
    _verticalScrollStopTimer?.cancel();
    _verticalScrollController.dispose();

    super.dispose();
  }

  void _onVerticalScrollChanged() {
    if (!mounted) return;
    if (!controller.isUserVerticalScrolling.value) {
      controller.isUserVerticalScrolling.value = true;
      spotLog('[SpotQuotaList] scrollingWorker ${widget.tabBean.name} 垂直滚动开始',
          tag: 'SpotUI');
    }
    _verticalScrollStopTimer?.cancel();
    _verticalScrollStopTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      controller.isUserVerticalScrolling.value = false;
      spotLog('[SpotQuotaList] scrollingWorker ${widget.tabBean.name} 垂直滚动停止',
          tag: 'SpotUI');
    });
  }

  /// 初始化Controller
  void _initController() {
    if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      Get.put(
        MSXSpotQuotaListController(
          tabBean: widget.tabBean,
          index: widget.index,
          bizType: widget.bizType,
          isPopup: widget.isPopup,
          pageControllerTag: widget.inputKey ?? 'spot_main',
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Obx(() {
          if (controller.subplates.isEmpty) {
            return const SizedBox();
          }
          spotLog(
              '[SpotQuotaList] build - tabBean: ${widget.tabBean.name} subplates: ${controller.subplates.map((e) => e.name).toList()}');
          return widget.isPopup
              ? _createPopupTabBar()
              // 三级胶囊：高 28，内边距左右 10、上下 5.5，间距 12
              : Container(
                  height: 36,
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  color: context.cvColors().bgFirst,
                  child: SizedBox(
                      height: 28,
                      width: double.infinity,
                      child: DefaultTabController(
                        length: controller.subplates.length,
                        child: TabBar(
                          dividerHeight: 0,
                          indicatorWeight: 0,
                          tabAlignment: TabAlignment.start,
                          isScrollable: true,
                          indicatorSize: TabBarIndicatorSize.label,
                          indicator: BoxDecoration(
                            color: context.cvColors().container,
                            borderRadius:
                                const BorderRadius.all(Radius.circular(999)),
                          ),
                          labelColor: context.cvColors().textFirst,
                          labelStyle: context.cvColors().textFirst.s12W400,
                          unselectedLabelColor: context.cvColors().textThird,
                          unselectedLabelStyle:
                              context.cvColors().textThird.s12W400,
                          labelPadding: const EdgeInsets.only(right: 12),
                          onTap: (index) {
                            _onSubplateTap(index);
                          },
                          tabs: controller.subplates
                              .map((e) => msxQuotaCapsuleTab(e.name ?? ''))
                              .toList(),
                        ),
                      ),
                  ),
                );
        }),
        // 板块提醒tips
        _buildPlateRemindTipWidget(context),
        // 头部排序组件 - 使用GetBuilder监听状态变化
        GetBuilder<MSXSpotQuotaListController>(
          tag: controllerTag,
          id: MSXSpotQuotaListController.quotaListUpdate,
          builder: (controller) {
            return Offstage(
              offstage: controller.isOptionalEmpty == true,
              child: MSXSpotQuotaListHeader(
                isPopup: widget.isPopup,
                sortTypeCallback: (value) {
                  controller.sortData(value);
                },
              ),
            );
          },
        ),
        // 主要内容区域 - SmartRefresher包装
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value) {
              return _buildLoadingWidget(context);
            }
            return GetBuilder<MSXSpotQuotaListController>(
              tag: controllerTag,
              id: MSXSpotQuotaListController.quotaListUpdate,
              builder: (controller) {
                return SmartRefresher(
                  controller: controller.refreshController,
                  enablePullUp: false,
                  enablePullDown: true,
                  onRefresh: () async {
                    await controller.refreshData(
                        forceRefresh: true, isRefreshMarketConfig: true);
                  },
                  child: controller.isOptionalEmpty == true ||
                          controller.listData.isEmpty
                      ? _emptyBody(controller)
                      : CustomScrollView(
                          controller: _verticalScrollController,
                          // 增加缓存区域，减少频繁的widget创建销毁
                          cacheExtent: 500,
                          slivers: [
                            // 新增的 Header 区域 - 条件显示
                            if (controller.isNewestTab() &&
                                controller.listingListData.isNotEmpty)
                              SliverToBoxAdapter(
                                child: _buildListingAreaWidget(
                                    context, controller.listingListData.obs),
                              ),
                            if (controller.isNewestTab() &&
                                controller.upcomingListData.isNotEmpty)
                              SliverToBoxAdapter(
                                child: _buildUpcomingAreaWidget(
                                    context, controller.upcomingListData.obs),
                              ),
                            // ListView 区域 - 保持固定高度优化
                            SliverFixedExtentList(
                              itemExtent: widget.isPopup ? 56 : 60,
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
                                      widget.isPopup ? MediaQuery.of(context).padding.bottom : 80,
                                ),
                            ),
                          ],
                        )
                );
              },
            );
          }),
        ),
      ],
    );
  }

  /// 构建集合竞价的区域
  Widget _buildListingAreaWidget(
      BuildContext context, RxList<MSXSpotQuotaListModel?> listingListData) {
    if (listingListData.isEmpty) {
      return const SizedBox();
    }

    // 确保控制器已注册
    if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }
    var listWidget = <Widget>[];
    if (widget.isPopup) {
      listWidget = listingListData.map((e) {
        MSXSpotQuotaListModel? bean = e;
        if (bean == null) return const SizedBox();
        return MSXSpotQuotaListingPopupItem(
          bean: bean,
          index: listingListData.indexOf(bean),
          controller: controller,
          convertCoinUnit: controller.convertCoinUnit.value,
          onSelectOptional: () {
            int type = 0;
            var isAddOptional = bean.isOptional != true;
            if (widget.tabBean.id == MSXQuotaItemIdEnum.optional.value) {
              type = isAddOptional ? 1 : 0;
            } else {
              type = isAddOptional ? 0 : 1;
            }

            dealItemClick(0, symbol: bean.symbol ?? '', mType: type);
          },
          onTap: () {
            var map = MSXSymbolCallbackModel().get(
                bizType: widget.bizType,
                isEtf: false,
                symbol: bean.symbol ?? '');

            widget.clickSymbolCallback?.call(map);
          },
        );
      }).toList();
    } else {
      listWidget = listingListData.map((e) {
        MSXSpotQuotaListModel? bean = e;
        if (bean == null) return const SizedBox();
        return MSXSpotQuotaListingItem(
          bean: bean,
          index: listingListData.indexOf(bean),
          controller: controller,
          convertCoinUnit: controller.convertCoinUnit.value,
          onLongPress: (details) => _handleLongPress(
              context, listingListData.indexOf(bean), bean, details,
              isListing: true),
          onTap: () => _handleTap(context, bean),
        );
      }).toList();
    }
    return Container(
      margin: const EdgeInsets.only(top: 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: listWidget,
      ),
    );
  }

  /// 构建即将上线的区域
  Widget _buildUpcomingAreaWidget(
      BuildContext context, RxList<MSXSpotQuotaListModel?> upcomingListData) {
    if (upcomingListData.isEmpty) {
      return const SizedBox();
    }

    // 确保控制器已注册
    if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }
    var listWidget = <Widget>[];
    if (widget.isPopup) {
      listWidget = upcomingListData.map((e) {
        MSXSpotQuotaListModel? bean = e;
        if (bean == null) return const SizedBox();
        return MSXSpotQuotaUpcomingPopupItem(
          bean: bean,
          index: upcomingListData.indexOf(bean),
          controller: controller,
          convertCoinUnit: controller.convertCoinUnit.value,
          onSelectOptional: () {
            int type = 0;
            var isAddOptional = bean.isOptional != true;
            if (widget.tabBean.id == MSXQuotaItemIdEnum.optional.value) {
              type = isAddOptional ? 1 : 0;
            } else {
              type = isAddOptional ? 0 : 1;
            }

            dealItemClick(0, symbol: bean.symbol ?? '', mType: type);
          },
          onTap: () {
            var map = MSXSymbolCallbackModel().get(
                bizType: widget.bizType,
                isEtf: false,
                symbol: bean.symbol ?? '');

            widget.clickSymbolCallback?.call(map);
          },
        );
      }).toList();
    } else {
      listWidget = upcomingListData.map((e) {
        MSXSpotQuotaListModel? bean = e;
        if (bean == null) return const SizedBox();
        return MSXSpotQuotaUpcomingItem(
          bean: bean,
          index: upcomingListData.indexOf(bean),
          controller: controller,
          convertCoinUnit: controller.convertCoinUnit.value,
          onLongPress: (details) => _handleLongPress(
              context, upcomingListData.indexOf(bean), bean, details,
              isUpcoming: true),
          onTap: () => _handleTap(context, bean),
        );
      }).toList();
    }
    // if (listWidget.isNotEmpty) {
    //   listWidget.add(
    //       Divider(height: 0.5, color: context.cvColors().divideSecondLine));
    // }
    return Container(
      margin: const EdgeInsets.only(top: 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: listWidget,
      ),
    );
  }

  /// 自选仍用推荐卡片。其余空列表区分断网和暂无数据。
  Widget _emptyBody(MSXSpotQuotaListController controller) {
    final recommend = !widget.isPopup &&
        widget.tabBean.id == MSXQuotaItemIdEnum.optional.value &&
        controller.isOptionalEmpty == true &&
        !controller.loadFailed;
    if (recommend) {
      return emptyWidget(context);
    }
    return MSXQuoteListPlaceholder(
      failed: controller.loadFailed,
      onRetry: () {
        controller.refreshData(
          forceRefresh: true,
          isRefreshMarketConfig: true,
        );
      },
    );
  }

  Widget emptyWidget(BuildContext context) {
    return GetBuilder<MSXSpotQuotaListController>(
      tag: controllerTag,
      id: MSXSpotQuotaListController.quotaListUpdate,
      builder: (controller) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(
                    top: MSXUIConstants.px_10,
                    left: MSXUIConstants.px_20,
                    right: MSXUIConstants.px_20),
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    //设置列数
                    crossAxisCount: 2,
                    childAspectRatio: 1.745,
                    //设置横向间距
                    crossAxisSpacing: MSXUIConstants.px_12,
                    //设置主轴间距
                    mainAxisSpacing: MSXUIConstants.px_12),
                itemCount: controller.listData.isNotEmpty
                    ? controller.listData.length
                    : 0,
                itemBuilder: _optionalEmptyItemBuilder,
              ),
              InkWell(
                onTap: () {
                  /// 批量添加自选
                  if (controller.addToOptionalSymbolList.isNotEmpty) {
                    controller
                        .add2SpotOptional(
                            controller.addToOptionalSymbolList.toList())
                        .then((value) {
                      controller.refreshData(forceRefresh: true);
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  height: MSXUIConstants.px_48,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.px_24,
                      vertical: MSXUIConstants.px_40),
                  decoration: BoxDecoration(
                      color: controller.addToOptionalSymbolList.isEmpty
                          ? context.cvColors().buttonDisabledColor
                          : context.cvColors().main,
                      borderRadius: BorderRadius.circular(MSXUIConstants.px_24)),
                  child: Text(
                    context.l10n().add_to_custom,
                    style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: controller.addToOptionalSymbolList.isEmpty
                            ? context.cvColors().textWhite
                            : context.cvColors().textWhite),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _optionalEmptyItemBuilder(BuildContext context, int index) {
    return GetBuilder<MSXSpotQuotaListController>(
      tag: controllerTag,
      id: MSXSpotQuotaListController.quotaListUpdate,
      builder: (controller) {
        MSXSpotQuotaListModel? bean = controller.listData[index];
        var selected = controller.addToOptionalSymbolList
                .firstWhereOrNull((element) => element == bean.symbol) !=
            null;
        return InkWell(
          onTap: () {
            if (selected) {
              controller.addToOptionalSymbolList.remove(bean.symbol);
            } else {
              bean.symbol
                  ?.let((self) => controller.addToOptionalSymbolList.add(self));
            }
            controller.update([MSXSpotQuotaListController.quotaListUpdate]);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.px_12, vertical: MSXUIConstants.px_8),
            decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: const BorderRadius.all(Radius.circular(8))),
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                          text: bean.baseCurrencyDisplayName ?? '',
                          style: context.font16().copyWith(
                              height: 1,
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textFirst)),
                      TextSpan(
                          text:
                              ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                          style: context.font14().copyWith(
                              height: 1,
                              color: context.cvColors().textSecond)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                AutoSizeText(
                  bean.close ?? '--',
                  maxLines: 1,
                  style: context
                      .font16()
                      .copyWith(height: 1, fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(bean.cr ?? '--',
                        style: context.font16().copyWith(
                            height: 1,
                            fontWeight: MSXFontWeightXT.medium,
                            color: bean.cr?.contains('-') == true
                                ? context.cvColors().negative
                                : context.cvColors().positive)),
                    SvgPicture.asset(
                      selected
                          ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                          : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop),
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  //处理添加自选，置顶，删除自选，编辑自选的点击事件
  void dealItemClick(int itemId, {required String symbol, int mType = 0}) {
    final collectSuccess = context.l10n().collect_success;
    final cancelCollectSuccess = context.l10n().cancel_collect_success;
    switch (itemId) {
      case 0:

        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        controller.changeOptional(symbol, type: mType).then((value) {
          if (mType == 0) {
            XCMToast.success(collectSuccess);
          } else {
            XCMToast.success(cancelCollectSuccess);
          }
          eventBus.fire(MSXCollectEvent(page: 'spotList'));
          eventBus.fire(MSXCollectEvent(page: 'drawer'));
          // 直接在refreshData中处理更新，避免重复刷新
          controller.refreshData();
        }).onError((error, stackTrace) {
          spotError('changeOptional failed',
              error: error, stackTrace: stackTrace);
        });
        break;
      case 2:

        ///删除自选，如果用户未登录，删除本地的记录
        controller.changeOptional(symbol, type: 1).then((value) {
          XCMToast.success(cancelCollectSuccess);
          eventBus.fire(MSXCollectEvent(page: 'spotList'));
          eventBus.fire(MSXCollectEvent(page: 'drawer'));
          // 直接在refreshData中处理更新
          controller.refreshData();
        }).onError((error, stackTrace) {
          spotError('changeOptional failed',
              error: error, stackTrace: stackTrace);
        });
        break;
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    // 确保控制器已注册
    if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }

    final symbol = controller.listData[index].symbol ?? '';
    if (symbol.isNullOrEmpty == true) {
      return const SizedBox();
    }

    final updateId = controller.getQuotaItemUpdateId(symbol);
    // 使用RepaintBoundary包装以减少重绘影响
    return RepaintBoundary(
      child: GetBuilder<MSXSpotQuotaListController>(
        tag: controllerTag,
        id: updateId,
        builder: (controller) {
          if (index >= controller.listData.length) return const SizedBox();

          MSXSpotQuotaListModel? bean = controller.listData[index];

          return MSXSpotQuotaItem(
            bean: bean,
            index: index,
            controller: controller,
            convertCoinUnit: controller.convertCoinUnit.value,
            onLongPress: (details) =>
                _handleLongPress(context, index, bean, details),
            onTap: () => _handleTap(context, bean),
          );
        },
      ),
    );
  }

  void _handleLongPress(BuildContext context, int index,
      MSXSpotQuotaListModel bean, LongPressStartDetails details,
      {bool isUpcoming = false, bool isListing = false}) {
    if (isUpcoming) {
      controller.onLongPressedUpcomingIndex = index;
    } else if (isListing) {
      controller.onLongPressedListingIndex = index;
    } else {
      controller.onLongPressedIndex = index;
    }

    // 计算item的顶部位置，而不是触摸点位置
    // details.localPosition.dy 是触摸点相对于当前widget的位置
    // 用触摸点的全局位置减去局部位置，就能得到item的顶部位置
    final itemTop = details.globalPosition.dy - details.localPosition.dy;
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight =
        window.viewPadding.top / window.devicePixelRatio;
    final top = itemTop - statusBarHeight;

    showSpotItemSelectedDialog(
      context: context,
      isOptionalPage: widget.tabBean.id == MSXQuotaItemIdEnum.optional.value,
      isAddOptional: bean.isOptional != true,
      symbol: bean.symbol,
      top: top,
    ).then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        dealItemClick(valueAs[1],
            symbol: valueAs[0], mType: valueAs[2] == true ? 0 : 1);
      }
      if (isUpcoming) {
        controller.onLongPressedUpcomingIndex = null;
      } else {
        controller.onLongPressedIndex = null;
      }
    });
  }

  void _handleTap(BuildContext context, MSXSpotQuotaListModel bean) {
    controller.onLongPressedIndex = null;
    bean.symbol?.let((self) => context.push(
          MSXRouterManifest.kLineMainPage(
            type: MSXKlineMarketType.spot,
            symbol: self,
            initPrice: bean.close ?? '--',
          ),
        ));
  }

  Widget? _itemBuilderPopup(BuildContext context, int index) {
    // 确保控制器已注册
    if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
      return const SizedBox();
    }

    final symbol = controller.listData[index].symbol ?? '';
    if (symbol.isNullOrEmpty == true) {
      return const SizedBox();
    }

    final updateId = controller.getQuotaItemUpdateId(symbol);
    // 使用RepaintBoundary包装以减少重绘影响
    return RepaintBoundary(
      child: GetBuilder<MSXSpotQuotaListController>(
        tag: controllerTag,
        id: updateId,
        builder: (controller) {
          if (index >= controller.listData.length) return const SizedBox();

          MSXSpotQuotaListModel? bean = controller.listData[index];

          return MSXSpotQuotaPopupItem(
              bean: bean,
              index: index,
              controller: controller,
              convertCoinUnit: controller.convertCoinUnit.value,
              onSelectOptional: () {
                int type = 0;
                var isAddOptional = bean.isOptional != true;
                if (widget.tabBean.id == MSXQuotaItemIdEnum.optional.value) {
                  type = isAddOptional ? 1 : 0;
                } else {
                  type = isAddOptional ? 0 : 1;
                }

                dealItemClick(0, symbol: bean.symbol ?? '', mType: type);
              },
              onTap: () {
                var map = MSXSymbolCallbackModel().get(
                    bizType: widget.bizType,
                    isEtf: false,
                    symbol: bean.symbol ?? '');

                widget.clickSymbolCallback?.call(map);

                // widget.symbolChangeController.changeSymbol(
                //     MSXSymbolCallbackModel().getBizType(map),
                //     MSXSymbolCallbackModel().getSymbol(map),
                //     MSXSymbolCallbackModel().getEtf(map));
              });
        },
      ),
    );

    // 确保控制器已注册
    // if (!Get.isRegistered<MSXSpotQuotaListController>(tag: controllerTag)) {
    //   return const SizedBox();
    // }

    // final symbol = controller.listData[index]?.symbol ?? '';
    // if (symbol.isEmpty) {
    //   return const SizedBox();
    // }

    // // 使用RepaintBoundary包装以减少重绘影响
    // return RepaintBoundary(
    //   child: GetBuilder<MSXSpotQuotaListController>(
    //     tag: controllerTag,
    //     id: controller.getQuotaItemUpdateId(symbol),
    //     builder: (controller) {
    //       if (index >= controller.listData.length) return const SizedBox();

    //       MSXSpotQuotaListModel? bean = controller.listData[index];
    //       if (bean == null) return const SizedBox();

    //       var etfConfig = MSXEtfMarketConfigRepository()
    //           .getEtfMarketConfig(symbol: bean.symbol ?? '');

    //       return Material(
    //         color: context.cvColors().bgFirst,
    //         child: InkWell(
    //           splashColor: context.cvColors().splashColor,
    //           highlightColor: context.cvColors().highlightColor,
    //           onTap: () {
    //             ///切换市场的点击事件
    //             var map = MSXSymbolCallbackModel().get(
    //                 bizType: widget.bizType,
    //                 isEtf: etfConfig != null,
    //                 symbol: bean.symbol ?? '');
    //             if (etfConfig != null) {
    //               MSXSpotTradePrefs.setSpotTradeSymbol(bean.symbol ?? '',
    //                   bizType: widget.bizType, isEtf: true);
    //             }
    //             widget.clickSymbolCallback?.call(map);
    //           },
    //           child: Container(
    //               padding: const EdgeInsets.symmetric(
    //                   horizontal: MSXUIConstants.px_20, vertical: 10),
    //               child: Row(
    //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
    //                 children: [
    //                   Row(
    //                     mainAxisSize: MainAxisSize.min,
    //                     children: [
    //                       ConstrainedBox(
    //                         constraints: BoxConstraints(
    //                             maxWidth: kJCScreenUtil.screenWidth - 220),
    //                         child: Text.rich(
    //                           TextSpan(
    //                             children: [
    //                               TextSpan(
    //                                   text: bean.baseCurrencyDisplayName ?? '',
    //                                   style: context.font16().copyWith(
    //                                       fontWeight: MSXFontWeightXT.medium,
    //                                       color:
    //                                           context.cvColors().textFirst)),
    //                               TextSpan(
    //                                   text:
    //                                       ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
    //                                   style: context.font14().copyWith(
    //                                       color: context
    //                                           .cvColors()
    //                                           .textSecond)),
    //                             ],
    //                           ),
    //                         ),
    //                       ),
    //                       const SizedBox(width: 4),
    //                     ],
    //                   ),
    //                   Row(
    //                     children: [
    //                       Column(
    //                         crossAxisAlignment: CrossAxisAlignment.end,
    //                         children: [
    //                           AutoSizeText(
    //                             MSXSpotTradeStaticData().showIndent
    //                                 ? bean.closeIntentString ?? '--'
    //                                 : bean.close ?? '--',
    //                             maxLines: 1,
    //                             textAlign: TextAlign.end,
    //                             style: context
    //                                 .font16()
    //                                 .copyWith(fontWeight: MSXFontWeightXT.medium),
    //                           ),
    //                           const SizedBox(height: MSXUIConstants.px_2),
    //                           AutoSizeText(
    //                             bean.cr ?? '--',
    //                             maxLines: 1,
    //                             textAlign: TextAlign.end,
    //                             style: context.h5().copyWith(
    //                                 color: bean.cr?.contains('-') == true
    //                                     ? context.cvColors().negative
    //                                     : context.cvColors().positive),
    //                           )
    //                         ],
    //                       ),
    //                       const SizedBox(width: 20),
    //                       InkWell(
    //                         onTap: () {
    //                           ///添加自选:如果用户未登录，添加到本地
    //                           ///删除自选:如果用户未登录，删除本地
    //                           controller
    //                               .changeOptional(bean.symbol ?? '',
    //                                   type: widget.tabBean.id ==
    //                                           MSXQuotaItemIdEnum.optional.value
    //                                       ? 1
    //                                       : bean.isOptional == true
    //                                           ? 1
    //                                           : 0)
    //                               .then((value) {
    //                             if (widget.tabBean.id ==
    //                                 MSXQuotaItemIdEnum.optional.value) {
    //                               XCMToast.success(
    //                                   context.l10n().cancel_collect_success);
    //                             } else {
    //                               if (bean.isOptional == true) {
    //                                 XCMToast.success(
    //                                     context.l10n().cancel_collect_success);
    //                               } else {
    //                                 XCMToast.success(
    //                                     context.l10n().collect_success);
    //                               }
    //                             }

    //                             if (widget.tabBean.id ==
    //                                 MSXQuotaItemIdEnum.optional.value) {
    //                               controller.listData
    //                                   .firstOrNullWhere((element) =>
    //                                       element?.symbol == bean.symbol)
    //                                   ?.let((self) {
    //                                 controller.listData.remove(self);
    //                               });
    //                             } else {
    //                               for (var element in controller.listData) {
    //                                 if (element?.symbol == bean.symbol) {
    //                                   element?.isOptional =
    //                                       !(bean.isOptional ?? false);
    //                                 }
    //                               }
    //                             }
    //                             eventBus.fire(MSXCollectEvent(page: 'spotList'));
    //                             eventBus.fire(MSXCollectEvent(page: 'drawer'));
    //                           }).onError((error, stackTrace) {
    //                             spotError('changeOptional failed',
    //                                 error: error, stackTrace: stackTrace);
    //                           });
    //                         },
    //                         child: SvgPicture.asset(
    //                           MsximageAsset.assetSvgMsxFuturesFavorites,
    //                           fit: BoxFit.fill,
    //                           width: 20,
    //                           height: 20,
    //                           colorFilter: ColorFilter.mode(
    //                               bean.isOptional == true ||
    //                                       widget.tabBean.id ==
    //                                           MSXQuotaItemIdEnum.optional.value
    //                                   ? context.cvColors().orange
    //                                   : context.cvColors().buttonDisabledColor,
    //                               BlendMode.srcATop),
    //                         ),
    //                       ),
    //                     ],
    //                   )
    //                 ],
    //               )),
    //         ),
    //       );
    //     },
    //   ),
    // );
  }

  Widget _buildLoadingWidget(BuildContext context) {
    return MSXSpotListSkeleton(
      isPopup: widget.isPopup,
      showTabHeader: !widget.isPopup,
    );
  }

  /// 弹窗二级 tab：高 44，选中胶囊高 28、圆角 999、container 底
  Widget _createPopupTabBar() {
    return Container(
      height: 44,
      alignment: Alignment.centerLeft,
      child: DefaultTabController(
        length: controller.subplates.length,
        child: TabBar(
          dividerHeight: 0,
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          indicatorSize: TabBarIndicatorSize.label,
          indicator: BoxDecoration(
            color: context.cvColors().container,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          labelPadding: const EdgeInsets.only(right: 12),
          indicatorWeight: 0,
          labelColor: context.cvColors().textFirst,
          labelStyle: context.cvColors().textFirst.s12W400,
          unselectedLabelColor: context.cvColors().textThird,
          unselectedLabelStyle: context.cvColors().textThird.s12W400,
          onTap: (index) {
            _onSubplateTap(index);
          },
          tabs: controller.subplates
              .map((e) => msxQuotaCapsuleTab(e.name ?? ''))
              .toList(),
        ),
      ),
    );
  }

  void _onSubplateTap(int index) {
    controller.isLoading.value = true;
    var subplate = controller.subplates[index];
    controller.selectSubplate(subplate).then((value) {
      controller.isLoading.value = false;
    }).catchError((error) {
      controller.isLoading.value = false;
    });
    spotLog(
        '[SpotQuotaList] plate [${widget.tabBean.name}] onTap: ${subplate.name ?? ''}',
        tag: 'SpotUI');
  }

  /// 板块提醒tips组件
  Widget _buildPlateRemindTipWidget(BuildContext context) {
    // 非生态区板块不显示提醒tips
    // 线上环境生态区板块ID为288
    if (widget.tabBean.id != "288" || !isPrdEnv) {
      return const SizedBox.shrink();
    }
    // 生态区板块tips
    Color contentColor = context.cvColors().orange;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: contentColor.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonWarningIcon),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
              contentColor,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n().market_spot_eco_plate_remind,
              style: contentColor.s12W400,
            ),
          ),
        ],
      ),
    );
  }
}
