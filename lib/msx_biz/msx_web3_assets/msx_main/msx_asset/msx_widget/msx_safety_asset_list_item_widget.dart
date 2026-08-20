import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_double_color_txt_can_click_widget.dart';

class MSXSafetyAssetListItemWidget extends StatefulWidget {
  const MSXSafetyAssetListItemWidget(
      {super.key,
      required this.model,
      required this.depositClick,
      required this.withdrawClick,
      required this.detailClick,
        this.mainTokenClick,
      });

  final Function() depositClick;
  final Function() withdrawClick;
  final Function() detailClick;

  final Function()? mainTokenClick;

  final MSXSafetyCoinListData model;

  @override
  State<MSXSafetyAssetListItemWidget> createState() =>
      MSX_SafetyAssetListItemWidgetState();
}

class MSX_SafetyAssetListItemWidgetState extends State<MSXSafetyAssetListItemWidget> {
  RxBool click = false.obs;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // click.value = !click.value;
        widget.detailClick.call();
      },
      child: Container(
          padding: EdgeInsets.only(bottom: 12, top: 12),
          child: Column(
            children: [
              Row(
                children: [
                  MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: widget.model.icon,
                    width: 30,
                    height: 30,
                    hasBorder: true,
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.model.currency ?? "--",
                        style: context
                            .font16()
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                      // Visibility(
                      //     visible: true,
                      //     child: RichText(
                      //       text: TextSpan(
                      //         children: [
                      //           TextSpan(
                      //               text:
                      //                   "\$${MSXNumberUtils.otherRate(widget.model.usdtPrice, decimalDigits: 2)}",
                      //               style: context.font12().copyWith(
                      //                   color: context.cvColors().textThird,
                      //                   fontWeight: FontWeight.w400)),
                      //           WidgetSpan(
                      //             child: SizedBox(
                      //               width: 2,
                      //             ),
                      //           ),
                      //           TextSpan(
                      //               text:
                      //                   "${MSXNumberUtils.getSymbol(widget.model.ratePercent)}${MSXNumberUtils.otherRate(widget.model.ratePercent)}%",
                      //               style: context.font12().copyWith(
                      //                   fontWeight: FontWeight.w500,
                      //                   color: MSXCommonUtils.limitPriceStrColor(
                      //                       context,
                      //                       widget.model.ratePercent))),
                      //         ],
                      //       ),
                      //     ))
                      Text(widget.model.chain ?? "--", style:
                      context.font12().copyWith(
                        color: context
                            .cvColors()
                            .textThird,
                        fontWeight: FontWeight.w400
                        ,))
                    ],
                  )),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.65),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Obx((){
                          return Text(openOrClose(MSXNumberUtils.commonAmountFormatNumber(
                              input: widget.model.amount,
                              decimalDigits: widget.model.decimal?? 8)),
                            style: context
                                .font16()
                                .copyWith(fontWeight: FontWeight.w600),
                          );
                        }),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Obx((){
                              return Text(
                                  openOrClose(
                                      "\$${MSXNumberUtils.otherRate(widget.model.usdtAmount, decimalDigits: 2)}"),
                                  style: context.font12().copyWith(
                                      color: context.cvColors().textThird,
                                      fontWeight: FontWeight.w400));
                            }),
                            Visibility(
                              visible: visJuPrice(),
                                child:Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  child: MSXDoubleTextWithClickWidget(
                                    cantClickTxt: context.l10n().safety_wallet_insuff_gas_token,
                                    canClickTxt:context.l10n().safety_wallet_deposit,
                                    clickEvent: widget.mainTokenClick??null,
                                  ),
                                )
                            ),

                          ],
                        )

                      ],
                    ),
                  ),
                ],
              ),
              // Obx(() {
              //   return
                  Visibility(
                    // visible: click.value,
                  visible: false,
                    child:Column(
                      children: [
                        const SizedBox(height: 12,),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: widget.depositClick,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: context
                                        .cvColors()
                                        .bgInversePrimary,
                                    borderRadius: const BorderRadius.all(
                                      Radius.circular(100),
                                    ),
                                  ),
                                  child: Text(
                                    context.l10n().safety_wallet_deposit,
                                    style: context.font12().copyWith(
                                      color: context.cvColors().textInverseMain,
                                      fontWeight: MSXFontWeightXT.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: InkWell(
                                onTap: widget.withdrawClick,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: context.cvColors().borderStrong
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    context.l10n().safety_wallet_withdraw,
                                    style: context.font12().copyWith(
                                      color: context.cvColors().textFirst,
                                      fontWeight: MSXFontWeightXT.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: InkWell(
                                onTap: widget.detailClick,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: context.cvColors().borderStrong
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    context.l10n().futures_details,
                                    style: context.font12().copyWith(
                                      color: context.cvColors().textFirst,
                                      fontWeight: MSXFontWeightXT.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      ],
                    )
                    ),
              // })
            ],
          )),
    );
  }

  String openOrClose(String txt) {
    if (widget.model.canSee.value) {
      return txt;
    } else {
      return "******";
    }
  }

  bool visJuPrice(){
    var isMain =  widget.model.isMain == true;

    if(!isMain){
      return false;
    }

    var less1 = false;
    double? number = double.tryParse(widget.model.usdtAmount!);
    less1 = number != null && number < 0.01;

    if(isMain && less1){
      return true;
    }
    return false;
  }
}
