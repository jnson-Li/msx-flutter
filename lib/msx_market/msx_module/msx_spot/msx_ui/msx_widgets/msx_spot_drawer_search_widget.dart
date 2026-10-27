import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_drawer_search_history.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_drawer_seach_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_item.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

///侧边栏搜索
class MSXSpotDrawerSeachWidget extends StatefulWidget {
  const MSXSpotDrawerSeachWidget({
    super.key,
    required this.textInputController,
    this.fromPageName = '',
    this.clickSymbolCallback,
    this.bizType = MSXBizType.spot,
    this.inputKey,
  });

  final TextEditingController textInputController;
  final String fromPageName;
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;
  final MSXBizType bizType;
  final String? inputKey;

  @override
  State<MSXSpotDrawerSeachWidget> createState() =>
      MSX_JuSpotDrawerSeachWidgetState();
}

class MSX_JuSpotDrawerSeachWidgetState extends State<MSXSpotDrawerSeachWidget> {
  late final MSXSpotDrawerSeachController controller;
  VoidCallback? _controllerListener;

  @override
  void initState() {
    super.initState();
    // 复用已存在的控制器，避免重复注册导致多实例监听WS
    if (Get.isRegistered<MSXSpotDrawerSeachController>(tag: widget.inputKey)) {
      controller = Get.find<MSXSpotDrawerSeachController>(tag: widget.inputKey);
    } else {
      controller = Get.put(MSXSpotDrawerSeachController(), tag: widget.inputKey);
    }
    _controllerListener = () {
      controller.setKeyword(widget.textInputController.text);
    };
    widget.textInputController.addListener(_controllerListener!);
  }

  @override
  void dispose() {
    if (_controllerListener != null) {
      widget.textInputController.removeListener(_controllerListener!);
    }
    // 清理控制器，避免下次打开抽屉出现重复WS监听
    if (Get.isRegistered<MSXSpotDrawerSeachController>(tag: widget.inputKey)) {
      Get.delete<MSXSpotDrawerSeachController>(tag: widget.inputKey);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
      child: Container(
        color: context.cvColors().layerModel,
        child: Obx(() {
          // 添加空值安全检查，确保controller已初始化
          if (!Get.isRegistered<MSXSpotDrawerSeachController>(
              tag: widget.inputKey)) {
            return _buildSearchTop();
          }

          final isEmpty = controller.keyword.value.isEmpty;
          return isEmpty ? _buildSearchTop() : _buildSpotSearchResult();
        }),
      ),
    );
  }

  Widget _buildSearchTop() {
    return GetBuilder<MSXSpotDrawerSeachController>(
      tag: widget.inputKey,
      id: MSXSpotDrawerSeachController.searchTopUpdate,
      builder: (_) {
        // 确保控制器已注册
        if (!Get.isRegistered<MSXSpotDrawerSeachController>(
            tag: widget.inputKey)) {
          return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
        }

        if (controller.isTopLoading) {
          return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
        }
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false, // 移除过度滚动效果
          ),
          child: CustomScrollView(
            shrinkWrap: true,
            primary: false,
            slivers: [
              if (controller.historyData.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: MSXSpotSearchHistoryWidget(
                      data: controller.historyData,
                      isPopClick: true,
                      bizType: widget.bizType,
                      clickSymbolCallback: widget.clickSymbolCallback,
                      onClear: () {
                        controller.clearHistory();
                      },
                    ),
                  ),
                ),
              SliverPersistentHeader(
                pinned: true,
                delegate: MSX_PinnedHeaderDelegate(
                  height: 48,
                  child: Container(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 16, bottom: 8),
                    alignment: Alignment.centerLeft,
                    color: context.cvColors().layerModel,
                    child: Text(
                      context.l10n().search_tob_tab,
                      style: context
                          .cvColors()
                          .textFirst
                          .s16W500
                          .copyWith(height: 1.5),
                    ),
                  ),
                ),
              ),
              _buildHotSliverList(controller.topHotList),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              // 底部安全区占位，仅在滑到列表末尾时可见
              SliverToBoxAdapter(
                child: SizedBox(
                  height: MediaQuery.of(context).padding.bottom,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpotSearchResult() {
    return GetBuilder<MSXSpotDrawerSeachController>(
      tag: widget.inputKey,
      id: MSXSpotDrawerSeachController.searchListUpdate,
      builder: (_) {
        // 确保控制器已注册
        if (!Get.isRegistered<MSXSpotDrawerSeachController>(
            tag: widget.inputKey)) {
          return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
        }

        if (controller.isResultLoading) {
          return const MSXSpotListSkeleton(showTabHeader: false, isPopup: true);
        }
        return _buildSearchList(controller.searchResultSpotList);
      },
    );
  }

  Widget _buildSearchList(List<MSXSpotQuotaListModel> data) {
    if (data.isEmpty) {
      return const MSXEmptyDataWidget(top: 90, isCenter: true);
    }

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        overscroll: false, // 移除过度滚动效果
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        child: ListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom,
          ),
          itemCount: data.length,
          shrinkWrap: true,
          physics: const AlwaysScrollableScrollPhysics(),
          itemBuilder: (BuildContext context, int index) {
            final bean = data[index];
            final symbol = bean.symbol ?? '';
            if (symbol.isEmpty) return const SizedBox();
            final itemId = controller.getSearchItemUpdateId(symbol);
            return GetBuilder<MSXSpotDrawerSeachController>(
              tag: widget.inputKey,
              id: itemId,
              builder: (_) {
                if (!Get.isRegistered<MSXSpotDrawerSeachController>(
                    tag: widget.inputKey)) {
                  return const SizedBox();
                }
                // 关键字结果对齐合约搜索行：透明底上展示收藏星，热门区仍用排名。
                return MSXSpotQuotaPopupItem(
                  bean: bean,
                  index: index,
                  isShowRank: false,
                  showFavorite: true,
                  convertCoinUnit: null,
                  controller: null,
                  onTap: () => _onSearchItemTap(bean, index),
                  onSelectOptional: () => _onSearchFavoriteTap(bean),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _onSpotItemTap(MSXSearchItemUiData item) {
    FocusScope.of(context).requestFocus(FocusNode());

    // 确保控制器存在再调用方法
    if (Get.isRegistered<MSXSpotDrawerSeachController>(tag: widget.inputKey)) {
      final map = controller.onSpotItemTap(item, widget.bizType);
      widget.clickSymbolCallback?.call(map);
    }
  }

  void _onHotItemTap(MSXSpotQuotaListModel bean, int index) {
    // 将 MSXSpotQuotaListModel 适配为 MSXSearchItemUiData 以复用 controller 逻辑
    final item = MSXSearchItemUiData(
      MSXKlineMarketType.spot,
      bean.symbol ?? '',
      bean.symbol ?? '',
      bean.close ?? '--',
      null,
      bean.ratio ?? '',
      bean.isOptional == true,
      true,
      true,
      index,
      null,
      bean.logo,
      null,
      null,
    );
    _onSpotItemTap(item);
  }

  void _onSearchItemTap(MSXSpotQuotaListModel bean, int index) {
    final item = MSXSearchItemUiData(
      MSXKlineMarketType.spot,
      bean.symbol ?? '',
      bean.symbol ?? '',
      bean.close ?? '--',
      null,
      bean.ratio ?? '',
      bean.isOptional == true,
      false,
      false,
      index,
      null,
      bean.logo,
      null,
      null,
    );
    _onSpotItemTap(item);
  }

  void _onHotFavoriteTap(MSXSpotQuotaListModel bean) {
    // 触发收藏切换，复用控制器逻辑
    if (Get.isRegistered<MSXSpotDrawerSeachController>(tag: widget.inputKey)) {
      final controller =
          Get.find<MSXSpotDrawerSeachController>(tag: widget.inputKey);
      controller.onFavoriteChangedBySymbol(
          bean.symbol ?? '', !(bean.isOptional == true));
    }
  }

  Future<void> _onSearchFavoriteTap(MSXSpotQuotaListModel bean) async {
    if (!Get.isRegistered<MSXSpotDrawerSeachController>(tag: widget.inputKey)) {
      return;
    }
    final symbol = bean.symbol ?? '';
    if (symbol.isEmpty) {
      return;
    }
    final adding = bean.isOptional != true;
    final successText = adding
        ? context.l10n().collect_success
        : context.l10n().cancel_collect_success;
    final controller =
        Get.find<MSXSpotDrawerSeachController>(tag: widget.inputKey);
    final saved = await controller.onFavoriteChangedBySymbol(symbol, adding);
    if (saved && mounted) {
      XCMToast.success(successText);
    }
  }

  SliverList _buildHotSliverList(List<MSXSpotQuotaListModel> data) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          final bean = data[index];
          final symbol = bean.symbol ?? '';
          if (symbol.isEmpty) return const SizedBox();
          final itemId = controller.getSearchItemUpdateId(symbol);
          return GetBuilder<MSXSpotDrawerSeachController>(
            tag: widget.inputKey,
            id: itemId,
            builder: (_) {
              if (!Get.isRegistered<MSXSpotDrawerSeachController>(
                  tag: widget.inputKey)) {
                return const SizedBox();
              }
              return MSXSpotQuotaPopupItem(
                bean: bean,
                index: index,
                isShowRank: true,
                convertCoinUnit: null,
                controller: null,
                onTap: () => _onHotItemTap(bean, index),
                onSelectOptional: () => _onHotFavoriteTap(bean),
              );
            },
          );
        },
        childCount: data.length,
      ),
    );
  }
}

class MSX_PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  MSX_PinnedHeaderDelegate({required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant MSX_PinnedHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}
