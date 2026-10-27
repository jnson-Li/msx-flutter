import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_footer.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

///编辑自选的列表页面
class MSXFavEditList extends StatefulWidget {
  const MSXFavEditList({
    super.key,
    required this.bizType,
    this.rwaMarket,
  });

  /// 一级tab类型（all、spot、future、on_chain）
  final MSXBizType bizType;

  final MSXRwaOptionalMarket? rwaMarket;

  @override
  State<MSXFavEditList> createState() => MSX_FavEditListState();
}

class MSX_FavEditListState extends State<MSXFavEditList> {
  @override
  void initState() {
    super.initState();

    final tag = MSXFavEditListController.tagOf(
      bizType: widget.bizType,
      rwaMarket: widget.rwaMarket,
    );
    if (!Get.isRegistered<MSXFavEditListController>(tag: tag)) {
      Get.put(
        MSXFavEditListController(
          bizType: widget.bizType,
          rwaMarket: widget.rwaMarket,
        ),
        tag: tag,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();

    Get.delete<MSXFavEditListController>(
      tag: MSXFavEditListController.tagOf(
        bizType: widget.bizType,
        rwaMarket: widget.rwaMarket,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // AppBar 已处理顶部安全区；底栏避开 Home Indicator
    return SafeArea(top: false, child: _obtainBody(context));
  }

  Widget _obtainBody(BuildContext context) {
    // 导航栏与表头间距 16，表头与列表间距 8，对齐设计稿
    return Column(
      children: [
        const SizedBox(height: MSXUIConstants.px_16),
        const MSXFavEditListHeader(),
        const SizedBox(height: MSXUIConstants.px_8),
        Expanded(
          child: MSXFavEditListContent(
            bizType: widget.bizType,
            rwaMarket: widget.rwaMarket,
          ),
        ),
        MSXFavEditListFooter(
          bizType: widget.bizType,
          rwaMarket: widget.rwaMarket,
        ),
      ],
    );
  }
}
