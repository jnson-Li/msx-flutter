import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content_item.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_skeleton.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 编辑自选拖拽：按下 200 毫秒后开始，短于系统默认长按 500 毫秒。
class MSXFavEditDragStartListener extends ReorderableDelayedDragStartListener {
  const MSXFavEditDragStartListener({
    super.key,
    required super.child,
    required super.index,
  });

  static const Duration dragDelay = Duration(milliseconds: 200);

  @override
  MultiDragGestureRecognizer createRecognizer() {
    return DelayedMultiDragGestureRecognizer(
      delay: dragDelay,
      debugOwner: this,
    );
  }
}

class MSXFavEditListContent extends StatefulWidget {
  const MSXFavEditListContent({
    super.key,
    required this.bizType,
    this.rwaMarket,
  });

  final MSXBizType bizType;
  final MSXRwaOptionalMarket? rwaMarket;

  @override
  State<MSXFavEditListContent> createState() => MSX_FavEditListContentState();
}

class MSX_FavEditListContentState extends State<MSXFavEditListContent> {
  /// 控制器
  late MSXFavEditListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavEditListController>(
      tag: MSXFavEditListController.tagOf(
        bizType: widget.bizType,
        rwaMarket: widget.rwaMarket,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // 首次数据未返回：骨架屏；返回后：有数据展示列表，否则暂无记录
      if (controller.isLoading.value) {
        return const MSXFavEditListSkeleton();
      }
      return controller.symbolList.isNotEmpty
          ? _obtainReorder()
          : MSXEmptyDataWidget(
              top: 90,
              prompt: context.l10n().txt_empty_data,
            );
    });
  }

  Widget _obtainReorder() {
    return MediaQuery.removePadding(
      removeTop: true,
      context: context,
      child: ReorderableListView.builder(
        // 关闭系统默认拖拽，改由条目上的 200 毫秒监听接管
        buildDefaultDragHandles: false,
        itemExtent: MSXFavEditListContentItem.itemHeight,
        itemBuilder: _itemBuilderWidget,
        itemCount: controller.symbolList.length,
        onReorder: (oldIndex, newIndex) {
          controller.reOrder(oldIndex: oldIndex, newIndex: newIndex);
        },
      ),
    );
  }

  Widget _itemBuilderWidget(BuildContext context, int index) {
    MSXSpotSymbolStar? bean = controller.symbolList[index];
    return MSXFavEditDragStartListener(
      key: ValueKey(bean?.symbol),
      index: index,
      child: MSXFavEditListContentItem(
        bizType: widget.bizType,
        rwaMarket: widget.rwaMarket,
        bean: bean,
      ),
    );
  }
}
