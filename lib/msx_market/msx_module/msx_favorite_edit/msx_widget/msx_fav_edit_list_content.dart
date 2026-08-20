import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content_item.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

class MSXFavEditListContent extends StatefulWidget {
  const MSXFavEditListContent({super.key, required this.bizType});

  final MSXBizType bizType;

  @override
  State<MSXFavEditListContent> createState() => MSX_FavEditListContentState();
}

class MSX_FavEditListContentState extends State<MSXFavEditListContent> {
  /// 控制器
  late MSXFavEditListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavEditListController>(tag: widget.bizType.value);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Container(
        child: controller.symbolList.isNotEmpty
            ? _obtainReorder()
            : MSXEmptyDataWidget(
                top: 90,
                prompt: context.l10n().txt_empty_data,
              ),
      );
    });
  }

  Widget _obtainReorder() {
    return MediaQuery.removePadding(
      removeTop: true,
      context: context,
      child: ReorderableListView.builder(
        itemExtent: 48,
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
    return MSXFavEditListContentItem(
      key: ValueKey(bean?.symbol),
      bizType: widget.bizType,
      bean: bean,
    );
  }
}
