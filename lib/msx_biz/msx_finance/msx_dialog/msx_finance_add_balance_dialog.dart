import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_routers_host.dart';
import 'package:msx/generated/jc_assets.dart';

Future showFinanceAddBalanceDialog(BuildContext context, String title, String? coin,
    {String? symbol, String? bizType}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXFinanceAddBalanceDialog(title: title, coin: coin, bizType: bizType, symbol: symbol);
      });
}

class MSXFinanceAddBalanceDialog extends StatefulWidget {
  const MSXFinanceAddBalanceDialog({super.key, this.title, this.coin, this.bizType, this.symbol});

  final String? title;
  final String? coin;
  final String? bizType;
  final String? symbol;

  @override
  State<StatefulWidget> createState() => MSX_FinanceAddBalanceDialogState();
}

class MSX_FinanceAddBalanceDialogState extends State<MSXFinanceAddBalanceDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, Platform.isAndroid ? 20 : 32),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(
                          widget.title ?? '',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: context.cvColors().textFirst),
                        )),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child:
                              SvgPicture.asset(width: 20, height: 20, context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon))
                        )
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    getItem(
                        img: MsximageAsset.assetSvgMsxSpotRechargeIcon,
                        title: context.l10n().wallet_recharge, //充值
                        value: context.l10n().jc_add_coin_recharge_value,
                        clickBack: () {
                          pushToDeposit(coin: widget.coin);
                          Navigator.of(context).pop();
                        }),
                    const SizedBox(
                      height: 10,
                    ),
                    getItem(
                        img: MsximageAsset.assetSvgMsxSpotBuyingCoinsIcon,
                        title: context.l10n().wallet_buycoin_f, //买币
                        value: context.l10n().jc_add_coin_buy_value,
                        clickBack: () {
                          pushP2pTrading(context);
                          Navigator.of(context).pop();
                        }),
                    const SizedBox(
                      height: 10,
                    ),
                    getItem(
                        img: MsximageAsset.assetSvgMsxWalletsWalletBuy,
                        title: context.l10n().home_trade, //交易
                        value: context.l10n().jc_add_coin_trade_value,
                        clickBack: () {
                          Navigator.of(context).popUntil((route) => route.isFirst);
                          pushToSpotTrade(symbol: widget.coin == "usdt" ? null : "${widget.coin}_usdt");
                        }),
                    const SizedBox(
                      height: 20,
                    ),
                  ],
                )),
          )
        ],
      ),
    );
  }

  Widget getItem({
    required String img,
    required String title,
    required String value,
    required VoidCallback clickBack,
  }) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
        decoration: BoxDecoration(
            // color: context.cvColors().bgInputBoxBg,
          border: Border.all(
            color: context.cvColors().divideSecondLine,
            width: 0.5
          ),
            borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding:  const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: context.cvColors().bgSecond
              ),
              child: SvgPicture.asset(context.asset(img),width: 17,height: 17,),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.font16().copyWith(fontWeight: MSXFontWeightXT.medium2,
                    color: context.cvColors().textFirst),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: context.h3().copyWith(color: context.cvColors().textIconRebateHints,
                    fontSize: 12,
                    fontWeight: MSXFontWeightXT.w400,),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
