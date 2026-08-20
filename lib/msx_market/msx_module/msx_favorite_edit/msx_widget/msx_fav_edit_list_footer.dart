import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_checkbox_with_text.dart';

class MSXFavEditListFooter extends StatefulWidget {
  const MSXFavEditListFooter({super.key, required this.bizType});

  final MSXBizType bizType;

  @override
  State<MSXFavEditListFooter> createState() => MSX_FavEditListFooterState();
}

class MSX_FavEditListFooterState extends State<MSXFavEditListFooter> {
  /// 控制器
  late MSXFavEditListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.find<MSXFavEditListController>(tag: widget.bizType.value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.px_16,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: context.cvColors().borderSubtle, width: 1),
        ),
      ),
      child: Row(
        children: [
          Obx(() {
            return MSXCheckboxWithText(
              isChecked: controller.isAllSelect.value,
              cbAfter: Text(
                context.l10n().all_select,
                style: context.cvColors().textFirst.s14W400,
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ),
              ),
              onChange: (value) => controller.changeAll(value),
            );
          }),
          Expanded(child: Container()),
          Obx(() {
            return InkWell(
              onTap: () => controller.deleteData(),
              child: Padding(
                padding: const EdgeInsets.all(5.0),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete,
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                  colorFilter: ColorFilter.mode(
                    controller.atLeastOneSelect.value
                        ? context.cvColors().textFirst
                        : context.cvColors().textDisable,
                    BlendMode.srcATop,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
