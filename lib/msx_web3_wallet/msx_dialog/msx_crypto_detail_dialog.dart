import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';

typedef CallBack = Function();
typedef SendCallBack = Function();

Future showCryptoDetailDialog(BuildContext context, CallBack callBack,
    {TokenModel? model, ChainInfo? chainInfo, SendCallBack? sendCallBack}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return SafeArea(
            minimum: EdgeInsets.only(bottom: 20),
            maintainBottomViewPadding: true,
            child: SingleChildScrollView(
              child: MSXCryptoDetail(
                callBack: callBack,
                chainInfo: chainInfo,
                model: model,
                sendCallBack: sendCallBack,
              ),
            )
        );
      });
}

// ignore: must_be_immutable
class MSXCryptoDetail extends StatefulWidget {
  CallBack callBack;
  final TokenModel? model;
  final ChainInfo? chainInfo;
  final SendCallBack? sendCallBack;

  MSXCryptoDetail({super.key, required this.callBack, this.model, this.chainInfo, required this.sendCallBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_CryptoDetailState();
  }
}

class MSX_CryptoDetailState extends State<MSXCryptoDetail> {
  List<dynamic>? searchCrypto;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 16.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
            SizedBox(
              height: 36,
            ),

            MSXRoundedNetworkImage(
              context: context,
              imageUrl: widget.model?.icon,
              width: 48,
              height: 48,
            ),
            // SizedBox(
            //   width: 48,
            //   height: 48,
            //   child: MSXJCNetWorkImage(
            //     '',
            //     isCircle: true,
            //     fit: BoxFit.fill,
            //     placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
            //   ),
            // ),
            SizedBox(
              height: 12,
            ),
            Text(
              widget.model?.tokenName ?? "",
              style: context.font22().copyWith(fontWeight: MSXFontWeightXT.w700),
            ),
            SizedBox(
              height: 2,
            ),
            Text(
              widget.chainInfo?.tokenProtocol ?? "",
              style: context.font14().copyWith(
                    color: context.cvColors().textSecond,
                  ),
            ),
            SizedBox(
              height: 20,
            ),
            Container(
              decoration:
                  BoxDecoration(color: context.cvColors().bgCommonQuaternary, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  getItemWidget(context.l10n().coin_name, widget.model?.tokenName ?? "", ''),
                  getItemWidget(context.l10n().symbol, widget.model?.symbol ?? "", ''),
                  getItemWidget(
                      context.l10n().flutter_futures,
                      MSXCommonUtils.formatLongString(
                          widget.model?.tokenAddress ?? ""),
                      MsximageAsset.assetSvgMsxWeb3IcWeb3TradeCopy, copyAction: () {
                    Clipboard.setData(
                        ClipboardData(text: widget.model?.tokenAddress ?? ""));
                    XCMToast.success(context.l10n().copy_success);
                  },
                      coinLinkImg : MsximageAsset.assetSvgMsxWeb3IcWeb3CoinLink,
                    coinLink: (){
                      MSXChainService.ins.openChainBrowserWithContract(contractAddress: widget.model?.tokenAddress??"",
                          chain: widget.chainInfo?.chain??"ETH", context: context);
                    }
                  ),
                  getItemWidget(context.l10n().decimal, widget.model?.tokenDecimal.toString() ?? "", ''),
                  getItemWidget(context.l10n().my_remainder,
                      MSXNumberUtils.formatNumberWithFullInt(widget.model?.tokenBalance ?? ""), ''),
                  SizedBox(
                    height: 16,
                  )
                ],
              ),
            ),
            SizedBox(
              height: 24,
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      widget.sendCallBack?.call();
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: 48,
                      decoration:
                          BoxDecoration(color: context.cvColors().main, borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: Text(
                          context.l10n().send,
                          style:
                              context.font15().copyWith(color: context.cvColors().white, fontWeight: MSXFontWeightXT.w500),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 16,
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      widget.callBack.call();
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: Text(
                          context.l10n().receive,
                          style: context.font15().copyWith(fontWeight: MSXFontWeightXT.w500),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget getItemWidget(String title, String value, String icon, {Function()? copyAction,String coinLinkImg = "",Function()? coinLink}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: context.font14().copyWith(color: context.cvColors().textSecond),
        ),
        const SizedBox(
          width: 10,
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topRight,
            child: Text(
              value,
              style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
          ),
        ),
        Visibility(
            visible: icon.isNotEmpty,
            child: InkWell(
              onTap: copyAction ?? null,
              child: Padding(
                padding: const EdgeInsets.only(left: 9.0),
                child: SvgPicture.asset(context.asset(icon)),
              ),
            )),
        Visibility(
            visible: coinLinkImg.isNotEmpty,
            child: InkWell(
              onTap: coinLink ?? null,
              child: Padding(
                padding: const EdgeInsets.only(left: 9.0),
                child: SvgPicture.asset(context.asset(coinLinkImg),width: 14,height: 14,),
              ),
            )),
      ],
    ).intoPadding(padding: EdgeInsets.only(left: 16, right: 16, top: 12));
  }
}
