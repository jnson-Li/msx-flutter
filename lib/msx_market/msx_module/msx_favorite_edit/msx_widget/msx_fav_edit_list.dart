import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_footer.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_header.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

///编辑自选的列表页面
class MSXFavEditList extends StatefulWidget {
  const MSXFavEditList({
    super.key,
    required this.bizType,
  });

  /// 一级tab类型（all、spot、future、on_chain）
  final MSXBizType bizType;

  @override
  State<MSXFavEditList> createState() => MSX_FavEditListState();
}

class MSX_FavEditListState extends State<MSXFavEditList> {
  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<MSXFavEditListController>(tag: widget.bizType.value)) {
      Get.put(
        MSXFavEditListController(bizType: widget.bizType),
        tag: widget.bizType.value,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();

    Get.delete<MSXFavEditListController>(tag: widget.bizType.value);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: _obtainBody(context));
  }

  Widget _obtainBody(BuildContext context) {
    return Column(
      children: [
        MSXFavEditListHeader(),
        Expanded(child: MSXFavEditListContent(bizType: widget.bizType)),
        MSXFavEditListFooter(bizType: widget.bizType),
      ],
    );
  }
}
