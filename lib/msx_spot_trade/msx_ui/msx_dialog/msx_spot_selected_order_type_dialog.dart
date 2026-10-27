import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

/// 现货委托方式弹出框
void showSpotSelectOrderTypeDialog(
    {required BuildContext context,
    required MSXSpotDoOrderModel selectedOrderType,
    ValueChanged<MSXSpotDoOrderModel>? onClick}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXSpotSelectOrderTypeDialog(
          selectedOrderType: selectedOrderType,
          onClick: onClick,
        );
      });
}

class MSXSpotSelectOrderTypeDialog extends ConsumerStatefulWidget {
  final MSXSpotDoOrderModel selectedOrderType;
  // 复选框的点击回调
  final ValueChanged<MSXSpotDoOrderModel>? onClick;

  const MSXSpotSelectOrderTypeDialog({
    required this.selectedOrderType,
    this.onClick,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXSpotSelectOrderTypeDialogState();
}

class MSXSpotSelectOrderTypeDialogState extends ConsumerState<MSXSpotSelectOrderTypeDialog> {
  final itemList = [MSXSpotDoOrderModel.limit, MSXSpotDoOrderModel.market];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, Platform.isIOS ? 10 : 20),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(
              title: context.l10n().futures_delegate_type,
              isShowCloseBtn: false,
              titleOnLeft: true,
            ),
            const SizedBox(
              height: MSXUIConstants.px_20,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: itemList.length,
              itemBuilder: _buildRowItem,
            )
          ],
        ),
      ),
    );
  }

  ///
  Widget _buildRowItem(BuildContext context, int index) {
    MSXSpotDoOrderModel type = itemList[index];
    return InkWell(
      onTap: () {
        context.pop();
        widget.onClick?.call(type);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(
              type.getTypeName(context), // '限价单'  '市价单'
              style: context.cvColors().textFirst.s16W400,
            ),
            const Spacer(),
            SvgPicture.asset(
              context.assetNoDark(type == widget.selectedOrderType
                  ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                  : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  type == widget.selectedOrderType
                      ? context.cvColors().textFirst
                      : context.cvColors().textThird,
                  BlendMode.srcATop),
            )
          ],
        ),
      ),
    );
  }
}
