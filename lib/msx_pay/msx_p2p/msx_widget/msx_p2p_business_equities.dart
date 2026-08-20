import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';

/// 商家权益弹框
void showBusinessEquitiesDialog(
  BuildContext context, {
  List<MSXBusinessEquitiesLevelModel>? businessLevelList, // 商家权益等级列表
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXP2pBusinessEquitesDialog(
          businessLevelList: businessLevelList,
        );
      });
}

class MSXP2pBusinessEquitesDialog extends StatefulWidget {
  const MSXP2pBusinessEquitesDialog({super.key, this.businessLevelList});

  final List<MSXBusinessEquitiesLevelModel>? businessLevelList;

  @override
  State<MSXP2pBusinessEquitesDialog> createState() =>
      MSX_P2pBusinessEquitesDialogState();
}

class MSX_P2pBusinessEquitesDialogState extends State<MSXP2pBusinessEquitesDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: screenHeight * 4 / 5,
      child: Column(
        children: [
          MSXCommonDialogHeaderWidget(
            title: context.l10n().c2c_merchant_equity,
          ),
          SizedBox(
            height: 8,
          ),
          Expanded(
              child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.commonPageMargin,
                  vertical: MSXUIConstants.px_20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListView.builder(
                    itemBuilder: _itemContent,
                    itemCount: widget.businessLevelList?.length ?? 0,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _itemContent(BuildContext context, int index) {
    final levelModel = widget.businessLevelList?[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
            visible: index != 0,
            child: SizedBox(
              height: 16,
            )),
        Row(
          children: [
            SvgPicture.asset(
              context.asset(levelModel?.levelType?.icon() ?? '', noDark: true),
              width: 20,
              height: 20,
            ),
            SizedBox(
              width: 8,
            ),
            Text(
              levelModel?.levelType?.title(context) ?? '',
              style: context.font16().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
            ),
          ],
        ),
        SizedBox(
          height: 16,
        ),
        Row(
          children: [
            Text(
              context.l10n().c2c_daily_sales_quota,
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.cvColors().textSecond),
            ),
            Spacer(),
            Text(
              '${levelModel?.dailySellAmount.toString().toDecimalString()} USDT',
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
            ),
          ],
        ),
        SizedBox(
          height: 12,
        ),
        Row(
          children: [
            Text(
              context.l10n().c2c_daily_purchase_quota,
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.cvColors().textSecond),
            ),
            Spacer(),
            Text(
              '${levelModel?.dailyBuyAmount.toString().toDecimalString()} USDT',
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
            ),
          ],
        ),
        SizedBox(
          height: 12,
        ),
        Row(
          children: [
            Text(
              context.l10n().futures_margin,
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.cvColors().textSecond),
            ),
            Spacer(),
            Text(
              '${levelModel?.bondQuantity.toString().toDecimalString()} USDT',
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
            ),
          ],
        ),
        SizedBox(
          height: 16,
        ),
        MSXCommonDividerLine(
          color: context.cvColors().divideSecondLine,
        )
      ],
    );
  }
}
