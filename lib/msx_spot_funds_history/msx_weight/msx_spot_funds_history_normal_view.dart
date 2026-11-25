import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';

class MSXSpotFundsHistoryNormalViewWidget extends StatelessWidget {
  const MSXSpotFundsHistoryNormalViewWidget(
      {super.key,
      required this.coinName,
      required this.time,
      required this.amount,
      required this.subContent,
      required this.itemTap,
      required this.type,
      this.amountColor});

  final String coinName;
  final String time;
  final String amount;
  final String subContent;
  final String type;
  final VoidCallback itemTap;
  final Color? amountColor;

  @override
  Widget build(BuildContext context) {
    Color bgColor = context.cvColors().green;
    if (subContent == context.l10n().wallet_deposit_succeed ||
        subContent == context.l10n().withdraw_success) {
      bgColor = context.cvColors().green;
    } else if (subContent == context.l10n().wallet_deposit_failure ||
        subContent == context.l10n().wallet_deposit_cancel) {
      bgColor = context.cvColors().red;
    } else {
      bgColor = context.cvColors().orange;
    }
    return InkWell(
      onTap: () {
        //跳转详情页面
        itemTap.call();
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(
                left: MSXUIConstants.commonPageMargin,
                top: MSXUIConstants.px_14,
                right: MSXUIConstants.commonPageMargin,
                bottom: MSXUIConstants.px_6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(coinName.toUpperCase(), style: context.cvColors().textFirst.s16W500),
                Text(amount,
                    style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: amountColor ?? context.cvColors().textFirst))
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
                left: MSXUIConstants.commonPageMargin,
                right: MSXUIConstants.commonPageMargin,
                bottom: MSXUIConstants.px_14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(time,
                    style: context.font14().copyWith(color: context.cvColors().textSecond)),
                Row(
                  children: [
                    if (type == MSXSpotFundsHistoryTag.Deposit.value ||
                        type == MSXSpotFundsHistoryTag.Withdraw.value)
                      Padding(
                        padding: const EdgeInsets.only(right: 3, top: 2),
                        child: Container(
                          height: 6,
                          width: 6,
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    Container(
                      constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth / 2),
                      child: AutoSizeText(
                          minFontSize: 8,
                          maxLines: 1,
                          subContent,
                          textAlign: TextAlign.right,
                          style: context.cvColors().textSecond.s14W400,
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
          MSXCommonDividerLine(
            color: context.cvColors().divideSecondLine,
          )
        ],
      ),
    );
  }
}
