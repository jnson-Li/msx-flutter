import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/generated/jc_assets.dart';

/// 合约止损止损排序方式弹出框
void showFuturesTpslSelectTypeDialog(
    {required BuildContext context,
    required MSXFuturesTpslSortType tpslSortType,
    ValueChanged<MSXFuturesTpslSortType>? onClick}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXTpslSortTypeDialog(
          selectedOrderType: tpslSortType,
          onClick: onClick,
        );
      },
  );
}

class MSXTpslSortTypeDialog extends ConsumerStatefulWidget {
  final MSXFuturesTpslSortType selectedOrderType;

  final ValueChanged<MSXFuturesTpslSortType>? onClick;

  const MSXTpslSortTypeDialog({
    super.key,
    required this.selectedOrderType,
    this.onClick,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXTpslSortTypeDialogState();
}

class MSXTpslSortTypeDialogState extends ConsumerState<MSXTpslSortTypeDialog> {
  final itemList = [
    MSXFuturesTpslSortType.commission,
    MSXFuturesTpslSortType.takeProfitTrigger,
    MSXFuturesTpslSortType.stopLossTrigger
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MSXCommonDialogHeaderWidget(
              title: '',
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
    MSXFuturesTpslSortType type = itemList[index];
    return InkWell(
      onTap: () {
        context.pop();
        widget.onClick?.call(type);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Text(
              type.getTypeName(context),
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
