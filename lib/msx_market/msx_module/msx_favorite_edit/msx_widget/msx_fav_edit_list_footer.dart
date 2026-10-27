import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_controller/msx_fav_edit_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_delete_confirm_dialog.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXFavEditListFooter extends StatefulWidget {
  const MSXFavEditListFooter({
    super.key,
    required this.bizType,
    this.rwaMarket,
  });

  final MSXBizType bizType;
  final MSXRwaOptionalMarket? rwaMarket;

  static const deleteButtonKey = Key('msx_fav_edit_footer_delete');

  @override
  State<MSXFavEditListFooter> createState() => MSX_FavEditListFooterState();
}

class MSX_FavEditListFooterState extends State<MSXFavEditListFooter> {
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
    // 底栏：上下 16、左右 16；全选 16 方框间距 6；删除 24
    // 未选中勾选框/删除均为 borderStrong（#BAC0CA），有选中时删除为 error
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.px_16,
        vertical: MSXUIConstants.px_16,
      ),
      color: context.cvColors().bgFirst,
      child: Row(
        children: [
          Obx(() => _obtainSelectAll(context)),
          const Spacer(),
          Obx(() => _obtainDelete(context)),
        ],
      ),
    );
  }

  Widget _obtainSelectAll(BuildContext context) {
    final isChecked = controller.isAllSelect.value;
    return InkWell(
      onTap: () => controller.changeAll(!isChecked),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            isChecked
                ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            colorFilter: ColorFilter.mode(
              isChecked
                  ? context.cvColors().textFirst
                  : context.cvColors().borderStrong,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            context.l10n().all_select,
            style: context.cvColors().textFirst.s14W400,
          ),
        ],
      ),
    );
  }

  /// 未选中任何币种时不响应；确认删除后才真正移除并同步自选
  Future<void> _onTapDelete() async {
    if (!controller.atLeastOneSelect.value) return;
    final confirmed = await showFavEditDeleteConfirmDialog(context);
    if (!confirmed || !mounted) return;
    controller.deleteData();
  }

  Widget _obtainDelete(BuildContext context) {
    return InkWell(
      key: MSXFavEditListFooter.deleteButtonKey,
      onTap: _onTapDelete,
      child: SvgPicture.asset(
        ImagesIconAsset.assetSvgDelete,
        width: MSXUIConstants.px_24,
        height: MSXUIConstants.px_24,
        colorFilter: ColorFilter.mode(
          controller.atLeastOneSelect.value
              ? context.cvColors().error
              : context.cvColors().borderStrong,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
