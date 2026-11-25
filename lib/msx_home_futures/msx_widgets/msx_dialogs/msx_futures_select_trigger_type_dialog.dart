import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

/// 合约委托方式弹出框
void showFuturesSelectTriggerTypeDialog(
    {required BuildContext context,
    required MSXJCCoinSelectedPrice selectedPrice,
    ValueChanged<MSXJCCoinSelectedPrice>? onClick}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXFuturesSelectTriggerTypeDialog(
          selectedPrice: selectedPrice,
          onClick: onClick,
        );
      },
  );
}

class MSXFuturesSelectTriggerTypeDialog extends ConsumerStatefulWidget {
  const MSXFuturesSelectTriggerTypeDialog({
    super.key,
    required this.selectedPrice,
    this.onClick,
  });
  final MSXJCCoinSelectedPrice selectedPrice;

  // 复选框的点击回调
  final ValueChanged<MSXJCCoinSelectedPrice>? onClick;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXFuturesSelectTriggerTypeDialogState();
}

class MSXFuturesSelectTriggerTypeDialogState
    extends ConsumerState<MSXFuturesSelectTriggerTypeDialog> {
  final itemList = [
    MSXJCCoinSelectedPrice.NEW,
    MSXJCCoinSelectedPrice.MARK,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, Platform.isIOS ? 10 : 20),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(
              title: context.l10n().future_trigger_type,
              isShowCloseBtn: false,
              titleOnLeft: true,
            ),
            const SizedBox(
              height: MSXUIConstants.px_6,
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
    MSXJCCoinSelectedPrice type = itemList[index];
    return InkWell(
      onTap: () {
        context.pop();
        widget.onClick?.call(type);
      },
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(
              itemList[index].title(context),
              style: context.cvColors().textFirst.s16W400,
            ),
            const Spacer(),
            SvgPicture.asset(
              context.assetNoDark(type == widget.selectedPrice
                  ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                  : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  type == widget.selectedPrice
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
