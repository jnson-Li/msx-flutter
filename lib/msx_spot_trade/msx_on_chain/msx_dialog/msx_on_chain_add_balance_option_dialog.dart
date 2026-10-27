import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';

Future showOnChainAddBalanceDialog(BuildContext context, String title, String? coin,
    {String? symbol, MSXBizType? bizType}) {
  MSXOnChainTracker.trackPageView(
    'OnChain添加可用余额底部弹窗',
    isDialog: true,
    extraData: {
      'title': title,
      'coin': coin,
      'symbol': symbol,
      'bizType': bizType?.value,
    },
  );
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      builder: (context) {
        return MSXOnChainAddBalanceDialog(
            title: title, coin: coin, bizType: bizType, symbol: symbol);
      });
}

class MSXOnChainAddBalanceDialog extends StatefulWidget {
  const MSXOnChainAddBalanceDialog(
      {super.key, this.title, this.coin, this.bizType, this.symbol});

  final String? title;
  final String? coin;
  final MSXBizType? bizType;
  final String? symbol;

  @override
  State<StatefulWidget> createState() => MSXOnChainAddBalanceDialogState();
}

class MSXOnChainAddBalanceDialogState extends State<MSXOnChainAddBalanceDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
          padding: EdgeInsets.fromLTRB(
            MSXUIConstants.px_20,
            0,
            MSXUIConstants.px_20,
            MediaQuery.of(context).padding.bottom,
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
                  img: MsximageAsset.assetSvgMsxSpotBuyingCoinsIcon,
                  title: context.l10n().on_chain_trade_buy_spot, //现货买入
                  clickBack: () {
                    MSXOnChainTracker.trackButtonClick('OnChain添加可用余额弹窗点击现货买入');
                    Navigator.of(context).pop();
                    pushToSpotTrade(symbol: '${widget.coin?.toLowerCase()}_usdt', side: 'buy');
                  }),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              getItem(
                  img: MsximageAsset.assetSvgMsxSpotRechargeIcon,
                  title: context.l10n().wallet_recharge, //充值
                  clickBack: () {
                    MSXOnChainTracker.trackButtonClick('OnChain添加可用余额弹窗点击充值');
                    pushToDeposit(coin: widget.coin);
                    Navigator.of(context).pop();
                  }),
              if (Global.channelConfigModel?.appConfig?.showTransfer == true) ...[
                const SizedBox(
                  height: MSXUIConstants.px_16,
                ),
                getItem(
                    img: MsximageAsset.assetSvgMsxSpotTransferIcon,
                    title: context.l10n().wallet_transfer_f, //划转
                    clickBack: () {
                      MSXOnChainTracker.trackButtonClick('OnChain添加可用余额弹窗点击划转');
                      pushToTransfer(
                          to: widget.bizType == MSXBizType.spot ? 'SPOT' : 'SPOT',
                          from: widget.bizType == MSXBizType.spot
                              ? 'FINANCE'
                              : 'ONCHAIN',
                          currency: widget.coin,
                          symbol: widget.symbol);
                      Navigator.of(context).pop();
                    }),
              ],
              const SizedBox(
                height: MSXUIConstants.px_20,
              ),
            ],
          )),
    );
  }

  Widget getItem(
      {required String img,
      required String title,
      required VoidCallback clickBack}) {
    return InkWell(
      onTap: () {
        clickBack();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_20, MSXUIConstants.px_16,
            MSXUIConstants.px_20, MSXUIConstants.px_16),
        height: MSXUIConstants.px_60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
          border: Border.all(color: context.cvColors().bgSecond),
          color: context.cvColors().bgFirst,
        ),
        child: Row(
          children: [
            SvgPicture.asset(context.asset(img, noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop)),
            const SizedBox(
              width: 12,
            ),
            Text(
              title,
              style: context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
            ),
            const Spacer(),
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowNextRight,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop))
          ],
        ),
      ),
    );
  }
}
