import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_transfer/msx_trade_page_transfer.dart';
import 'package:msx/main.dart';

Future showAddBalanceDialog(BuildContext context, String title, String? coin,
    {String? symbol,
    MSXBizType? bizType,
    MSXSpotProduct product = MSXSpotProduct.spot,
    VoidCallback? onTransfer}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXAddBalanceDialog(
            title: title,
            coin: coin,
            bizType: bizType,
            product: product,
            symbol: symbol,
            onTransfer: onTransfer);
      });
}

class MSXAddBalanceDialog extends StatefulWidget {
  const MSXAddBalanceDialog(
      {super.key,
      this.title,
      this.coin,
      this.bizType,
      this.product = MSXSpotProduct.spot,
      this.symbol,
      this.onTransfer});

  final String? title;
  final String? coin;
  final MSXBizType? bizType;

  /// 现货弹窗用来区分币币和 RWA 现货。链上不读这个值。
  final MSXSpotProduct product;
  final String? symbol;
  final VoidCallback? onTransfer;

  @override
  State<StatefulWidget> createState() => MSXAddBalanceDialogState();
}

class MSXAddBalanceDialogState extends State<MSXAddBalanceDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.px_16,
              0,
              MSXUIConstants.px_16,
              0,
            ),
            child: Column(
              children: [
                MSXCommonDialogHeaderWidget(
                  title: widget.title ?? '',
                  isShowCloseBtn: false,
                ),
                const SizedBox(
                  height: MSXUIConstants.px_20,
                ),
                getItem(
                    img: MsximageAsset.assetSvgMsxSpotRechargeIcon,
                    title: context.l10n().wallet_recharge, //充值
                    clickBack: () {
                      pushToDeposit(coin: widget.coin);
                      Navigator.of(context).pop();
                    }),
                const SizedBox(
                  height: 10,
                ),
                if (Global.channelConfigModel?.appConfig?.showTransfer == true)
                  getItem(
                      img: MsximageAsset.assetSvgMsxSpotTransferIcon,
                      title: context.l10n().wallet_transfer_f, //划转
                      clickBack: () {
                        if (widget.onTransfer != null) {
                          widget.onTransfer?.call();
                        } else if (widget.bizType == MSXBizType.spot) {
                          // 现货从资金到现货，RWA 现货从资金到 RWA 现货，币种固定 USDT。
                          final direction = MSXTradePageTransferDirection.forSpot(
                              widget.product);
                          pushToTransfer(
                            from: direction.from,
                            to: direction.to,
                            currency: direction.currency,
                          );
                        } else {
                          pushToTransfer(
                              to: 'SPOT',
                              from: 'ONCHAIN',
                              currency: widget.coin,
                              symbol: widget.symbol);
                        }
                        Navigator.of(context).pop();
                      }),
                const SizedBox(
                  height: MSXUIConstants.px_16,
                ),
                // c2c
                // getItem(
                //     img: MsximageAsset.assetSvgMsxSpotBuyingCoinsIcon,
                //     title: context.l10n().wallet_buycoin_f, //买币
                //     clickBack: () {
                //       // pushThirdParty(context);
                //       pushP2pTrading(context);
                //       Navigator.of(context).pop();
                //     }),
              ],
            )),
      ),
    );
  }

  Widget getItem({required String img, required String title, required VoidCallback clickBack}) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(
            MSXUIConstants.px_12, MSXUIConstants.px_16, MSXUIConstants.px_20, MSXUIConstants.px_16),
        height: MSXUIConstants.px_56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
          border: Border.all(color: context.cvColors().borderSubtle),
          color: context.cvColors().bgFirst,
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(img, noDark: false),
              width: 28,
              height: 28,
            ),
            const SizedBox(
              width: 10,
            ),
            Text(
              title,
              style: context.cvColors().textFirst.s16W500,
            ),
          ],
        ),
      ),
    );
  }
}
