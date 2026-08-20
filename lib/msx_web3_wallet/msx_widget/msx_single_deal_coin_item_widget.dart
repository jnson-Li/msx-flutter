import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/single_coin_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';

class MSXSingleDealCoinItemWidget extends StatelessWidget {
  const MSXSingleDealCoinItemWidget(
      {super.key,
      required this.entity,
      this.chainInfo,
      this.itemClickCallback,
      this.cancelDealCallback,
      this.accelerateCallback});

  final Web3DealRecordDataList entity;
  final ChainInfo? chainInfo;
  final Function()? cancelDealCallback;
  final Function()? accelerateCallback;
  final Function()? itemClickCallback;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: itemClickCallback,
      child: Padding(
        padding: EdgeInsets.only(bottom: 12, top: 12),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                MSXRoundedNetworkImage(
                  context: context,
                  imageUrl: entity.icon,
                  width: 32,
                  height: 32,
                  hasBorder: true,
                ),
                Visibility(
                    visible: chainInfo != null,
                    child: Positioned(
                        right: -3,
                        bottom: 2,
                        child: Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              color: context.cvColors().white),
                          padding: const EdgeInsets.all(1),
                          child: MSXRoundedNetworkImage(
                            context: context,
                            imageUrl: chainInfo?.icon,
                            width: 16,
                            height: 16,
                          ),
                        ))),
              ],
            ),
            const SizedBox(
              width: 8,
            ),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      MSXCommonUtils.dealTypeStr(context, entity.txType),
                      style: context.font15().copyWith(
                          fontWeight: MSXFontWeightXT.w500,
                          color: entity.txType == 0
                              ? context.cvColors().textWarning
                              : context.cvColors().textFirst),
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    Visibility(
                        visible: entity.txType == 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 2, horizontal: 6),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: context.cvColors().orangeA20),
                          child: Text(
                            context.l10n().web3_home_tab_pending,
                            style: context.font12().copyWith(
                                color: context.cvColors().textWarning,
                                fontWeight: MSXFontWeightXT.w500),
                          ),
                        ))
                  ],
                ),
                const SizedBox(
                  height: 4,
                ),
                Visibility(
                    visible: true,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                              text: entity.txType == 2
                                  ? context.l10n().transfer_from.format([
                                      MSXCommonUtils.formatLongString(
                                          entity.fromAddress ?? '--')
                                    ])
                                  : context.l10n().transfer_to.format([
                                      MSXCommonUtils.formatLongString(
                                          (entity.txType == 1)
                                              ? entity.toAddress ?? '--'
                                              : entity.tokenAddress ?? "--")
                                    ]),
                              style: context.font12().copyWith(
                                  color: context
                                      .cvColors()
                                      .textSecond,
                                  fontWeight: FontWeight.w400)),
                          WidgetSpan(
                            child: SizedBox(
                              width: 2,
                            ),
                          ),
                        ],
                      ),
                    )),
                Visibility(
                    visible: entity.txType == 0,
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 4,
                        ),
                        Text(MSXTimeUtils.formatTimestamp(entity.txTime),
                            style: context.font12().copyWith(
                                color: context.cvColors().textThird,
                                fontWeight: FontWeight.w400))
                      ],
                    )),
              ],
            )),
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${MSXCommonUtils.dealTypeSplit(entity.txType)}${MSXNumberUtils.commonAmountFormatNumber(input: entity.amount, decimalDigits: 8)} ${entity.tokenSymbol ?? "--"}",
                    style: context.font15().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: MSXCommonUtils.limitPriceStrColor(
                            context, MSXCommonUtils.dealTypeSplit(entity.txType))),
                  ),
                  const SizedBox(
                    height: 9,
                  ),
                  Visibility(
                      visible: entity.txType == 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          InkWell(
                            onTap: cancelDealCallback,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: context.cvColors().divideSecondLine,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                context.l10n().web3_transation_cancel_deal,
                                style: context.font12().copyWith(
                                    color: context
                                        .cvColors()
                                        .textFirst,
                                    fontWeight: MSXFontWeightXT.w500),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 12,
                          ),
                          InkWell(
                            onTap: accelerateCallback,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: context.cvColors().divideSecondLine,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                context.l10n().web3_transation_fast,
                                style: context.font12().copyWith(
                                    color: context
                                        .cvColors()
                                        .textFirst,
                                    fontWeight: MSXFontWeightXT.w500),
                              ),
                            ),
                          )
                        ],
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
