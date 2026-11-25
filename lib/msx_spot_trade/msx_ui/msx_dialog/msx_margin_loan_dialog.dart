import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/generated/jc_assets.dart';

Future showMarginLoanDialog(BuildContext context,
    {required GlobalKey key,
    MSXOverviewLeverAccountModel? leverAccountMode,
      MSXLeverMarketConfig? currentMarginSymbolConfig,
    int? buyAccuracy,
    int? sellAccuracy,
    String? riskTv,
    String? liquidationTv}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return MSXLoanDialog(
            key: key,
            leverAccountModel: leverAccountMode,
            currentMarginSymbolConfig: currentMarginSymbolConfig,
            buyAccuracy: buyAccuracy ?? 8,
            sellAccuracy: sellAccuracy ?? 8,
            riskTv: riskTv,
            liquidationTv: liquidationTv,
          );
        });
      });
}

class MSXLoanDialog extends StatefulWidget {
  const MSXLoanDialog(
      {super.key,
      this.leverAccountModel,
      this.currentMarginSymbolConfig,
      required this.buyAccuracy,
      required this.sellAccuracy,
      this.riskTv,
      this.liquidationTv});

  final MSXOverviewLeverAccountModel? leverAccountModel;

  final MSXLeverMarketConfig? currentMarginSymbolConfig;

  final int buyAccuracy; //买方币精度
  final int sellAccuracy; //卖方币精度
  final String? riskTv;
  final String? liquidationTv;
  @override
  State<MSXLoanDialog> createState() => MSXLoanDialogState();
}

class MSXLoanDialogState extends State<MSXLoanDialog> {
  String? risk;
  String? liquidationPrice;

  void updateRisk(String? newRisk,String? price) {
    setState(() {
      risk = newRisk;
      liquidationPrice = price;
    });
  }

  @override
  void initState() {
    super.initState();
    setState(() {
      risk = widget.riskTv;
      liquidationPrice = widget.liquidationTv;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(
                        '${widget.leverAccountModel?.marketName?.toUpperCase().replaceAll('_', '/')} ${context.l10n().wallet_lever_account_f}',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: context.cvColors().textFirst),
                      )),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                        child: Image.asset(
                            width: 20,
                            height: 20,
                            context
                                .asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 13,
                  ),
                  Text(
                    context.l10n().risk_tips.format([
                      widget.currentMarginSymbolConfig?.liquidationRate
                              ?.getPercentValue() ??
                          '110'
                    ]),
                    style: context.h5(),
                  ),
                  const SizedBox(
                    height: 25,
                  ),
                  Row(
                    children: [
                      Expanded(
                          child: Row(
                        children: [
                          Image.asset(
                            context.asset(MsximageAsset.assetPngMsxSpotRiskIcon),
                            width: 16,
                            height: 16,
                          ),
                          const SizedBox(
                            width: 5,
                          ),
                          //风险率
                          Text('${context.l10n().risk_rate}:',
                              style: context.h3()),
                          const SizedBox(
                            width: 8,
                          ),
                          Text(risk ?? '--', style: context.h3()),
                        ],
                      )),
                      Expanded(
                          child: Row(
                        children: [
                          Image.asset(
                            context.asset(MsximageAsset.assetPngMsxSpotControlIcon),
                            width: 16,
                            height: 16,
                          ),
                          const SizedBox(
                            width: 5,
                          ),
                          //爆仓价
                          Text('${context.l10n().burst_price}:',
                              style: context.h3()),
                          const SizedBox(
                            width: 8,
                          ),
                          Expanded(
                            child: Text(
                                '${liquidationPrice?.toDecimalString() ?? '--'} ${widget.leverAccountModel?.buyCoin?.coinName?.toUpperCase()}',
                                style: context.h3()),
                          ),
                        ],
                      ))
                    ],
                  ),
                  const SizedBox(
                    height: 25,
                  ),
                  Container(
                      padding: const EdgeInsets.only(top: 16),
                      decoration: BoxDecoration(
                          color: context.cvColors().inputBackground,
                          borderRadius: BorderRadius.circular(3)),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                              ),
                              Expanded(flex: 1, child: Container()),
                              Expanded(
                                  flex: 3,
                                  child: Text(
                                    widget.leverAccountModel?.sellCoin?.coinName
                                            ?.toUpperCase() ??
                                        '',
                                    style: context.h3(),
                                    textAlign: TextAlign.end,
                                  )),
                              Expanded(
                                  flex: 3,
                                  child: Text(
                                      widget.leverAccountModel?.buyCoin
                                              ?.coinName
                                              ?.toUpperCase() ??
                                          '',
                                      style: context.h3(),
                                      textAlign: TextAlign.end)),
                              const SizedBox(
                                width: 16,
                              ),
                            ],
                          ),
                          Container(
                            margin: const EdgeInsets.only(top: 10, bottom: 20),
                            height: 0.5,
                            color: context.cvColors().blackWhiteA8,
                          ),
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                              ),
                              Expanded(
                                  flex: 1,
                                  child: Text(
                                    context.l10n().available, //可用
                                    style: context.h3().copyWith(
                                        color:
                                            context.cvColors().textSecond),
                                    textAlign: TextAlign.start,
                                  )),
                              Expanded(
                                  flex: 3,
                                  child: Text(
                                    widget.leverAccountModel?.sellCoin
                                            ?.tradeAmount
                                            ?.toDecimalString(
                                                minDigits: widget.sellAccuracy,
                                                scale: widget.sellAccuracy) ??
                                        '',
                                    style: context.h3(),
                                    textAlign: TextAlign.end,
                                  )),
                              Expanded(
                                  flex: 3,
                                  child: Text(
                                      widget.leverAccountModel?.buyCoin
                                              ?.tradeAmount
                                              ?.toDecimalString(
                                                  minDigits: widget.buyAccuracy,
                                                  scale: widget.buyAccuracy) ??
                                          '',
                                      style: context.h3(),
                                      textAlign: TextAlign.end)),
                              const SizedBox(
                                width: 16,
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                              ),
                              Expanded(
                                flex: 1,
                                  child: Text(
                                context.l10n().freeze, //冻结
                                style: context.h3().copyWith(
                                    color: context.cvColors().textSecond),
                                textAlign: TextAlign.start,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                widget.leverAccountModel?.sellCoin
                                        ?.tradeFreezeAmount
                                        ?.toDecimalString(
                                            minDigits: widget.sellAccuracy,
                                            scale: widget.sellAccuracy) ??
                                    '',
                                style: context.h3(),
                                textAlign: TextAlign.end,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                      widget.leverAccountModel?.buyCoin
                                              ?.tradeFreezeAmount
                                              ?.toDecimalString(
                                                  minDigits: widget.buyAccuracy,
                                                  scale: widget.buyAccuracy) ??
                                          '',
                                      style: context.h3(),
                                      textAlign: TextAlign.end)),
                              const SizedBox(
                                width: 16,
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                              ),
                              Expanded(
                                flex: 1,
                                  child: Text(
                                context.l10n().borrowed, //已借
                                style: context.h3().copyWith(
                                    color: context.cvColors().textSecond),
                                textAlign: TextAlign.start,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                widget.leverAccountModel?.sellCoin
                                        ?.hasLoanAmount
                                        ?.toDecimalString(
                                            minDigits: widget.sellAccuracy,
                                            scale: widget.sellAccuracy) ??
                                    '',
                                style: context.h3(),
                                textAlign: TextAlign.end,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                      widget.leverAccountModel?.buyCoin
                                              ?.hasLoanAmount
                                              ?.toDecimalString(
                                                  minDigits: widget.buyAccuracy,
                                                  scale: widget.buyAccuracy) ??
                                          '',
                                      style: context.h3(),
                                      textAlign: TextAlign.end)),
                              const SizedBox(
                                width: 16,
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                              ),
                              Expanded(
                                flex: 1,
                                  child: Text(
                                context.l10n().borrowable, //可借
                                style: context.h3().copyWith(
                                    color: context.cvColors().textSecond),
                                textAlign: TextAlign.start,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                widget.leverAccountModel?.sellCoin
                                        ?.canLoanAmount
                                        ?.toDecimalString(
                                            minDigits: widget.sellAccuracy,
                                            scale: widget.sellAccuracy) ??
                                    '',
                                style: context.h3(),
                                textAlign: TextAlign.end,
                              )),
                              Expanded(
                                flex: 3,
                                  child: Text(
                                      widget.leverAccountModel?.buyCoin
                                              ?.canLoanAmount
                                              ?.toDecimalString(
                                                  minDigits: widget.buyAccuracy,
                                                  scale: widget.buyAccuracy) ??
                                          '',
                                      style: context.h3(),
                                      textAlign: TextAlign.end)),
                              const SizedBox(
                                width: 16,
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                        ],
                      ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  Row(
                    children: [
                      Expanded(
                          child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push(MSXRouterManifest.marginBorrowRepayMain(widget.currentMarginSymbolConfig?.symbol ?? '',"0"));
                        },
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(5)),
                          child: Text(
                            context.l10n().loan, //借款
                            style: context
                                .h2()
                                .copyWith(color: context.cvColors().textBlack),
                          ),
                        ),
                      )),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                          child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push(MSXRouterManifest.marginBorrowRepayMain(widget.currentMarginSymbolConfig?.symbol ?? '',"1"));
                        },
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(5)),
                          child: Text(
                            context.l10n().repayment, //还款
                            style: context
                                .h2()
                                .copyWith(color: context.cvColors().textBlack),
                          ),
                        ),
                      ))
                    ],
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
