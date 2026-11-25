import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 合约委托方式弹出框
void showFuturesSelectOrderTypeDialog(
    {required BuildContext context,
    required MSXFuturesOrderType selectedOrderType,
    ValueChanged<MSXFuturesOrderType>? onClick}) {
  MSXUserBehaviorTracker().trackPageView('修改委托类型弹出框',
      isDialog: true, extraData: {'orderType': selectedOrderType.value});
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      barrierColor: context.cvColors().toastBackground,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXFuturesSelectOrderTypeDialog(
          selectedOrderType: selectedOrderType,
          onClick: onClick,
        );
      });
}

class MSXFuturesSelectOrderTypeDialog extends ConsumerStatefulWidget {
  const MSXFuturesSelectOrderTypeDialog({
    super.key,
    required this.selectedOrderType,
    this.onClick,
  });

  final MSXFuturesOrderType selectedOrderType;

  // 复选框的点击回调
  final ValueChanged<MSXFuturesOrderType>? onClick;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXFuturesSelectOrderTypeDialogState();
}

class MSXFuturesSelectOrderTypeDialogState
    extends ConsumerState<MSXFuturesSelectOrderTypeDialog> {
  final itemList = [
    MSXFuturesOrderType.MARKET,
    MSXFuturesOrderType.LIMIT,
    MSXFuturesOrderType.TRIGGER,
    MSXFuturesOrderType.POST_ONLY,
    MSXFuturesOrderType.TRACKING,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding:
            EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(
              title: context.l10n().futures_delegate_type,
              isShowCloseBtn: false,
              titleOnLeft: true,
            ),
            const SizedBox(
              height: MSXUIConstants.px_16,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: itemList.length,
              itemBuilder: _buildOrderTypeOption,
            )
          ],
        ),
      ),
    );
  }

  ///
  Widget _buildOrderTypeOption(BuildContext context, int index) {
    MSXFuturesOrderType type = itemList[index];
    return InkWell(
      onTap: () {
        MSXUserBehaviorTracker().trackButtonClick('切换委托类型弹框Item点击事件',
            screenName: '切换委托类型弹框',
            extraData: {
              'orderType': type.value,
            });
        MSXEventsTrackUtil.track(futuresOrderTypeTabClick, properties: {
          'from_type': widget.selectedOrderType.eventName(),
          'to_type': type.eventName(),
          'contract_type': MSXKlineMarketType.uType.eventTrackType
        });
        context.pop();
        widget.onClick?.call(type);
      },
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(
              itemList[index].showText(context),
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
