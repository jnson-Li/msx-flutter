import 'package:flutter/cupertino.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_common_token_and_chain_icon_widget.dart';

class MSXWeb3SwapHistorySubitemWidget extends StatelessWidget {

  final String amount;
  final String chainName;
  final String chainLog;
  final String tokenSymbol;
  final String tokenAddress;
  final String tokenIcon;

  const MSXWeb3SwapHistorySubitemWidget({super.key, required this.amount, required this.chainName, required this.chainLog, required this.tokenSymbol, required this.tokenAddress, required this.tokenIcon});


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 12, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // icon + 名称
          Expanded(child: cryptoIconAndNameWidget(context),),
          SizedBox(width: 20),
          // 金额
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.5,
                ),
                child: Text(
                  amount,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget cryptoIconAndNameWidget(BuildContext context) {
    return SizedBox(
      height: 40.0,
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: MSXWeb3CommonTokenAndChainIconWidget(
                  tokenLogUrl: tokenIcon,
                  chainLogVisible:true,
                  chainLogUrl: chainLog,
                ),
              ),
              const SizedBox(
                width: 14,
              ),
              Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      tokenSymbol,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: context
                          .font16()
                          .copyWith(fontWeight: MSXFontWeightXT.w500),
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      chainName,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: context.color3Size12(),
                    ),
                  ])
            ],
          ),
        ],
      ),
    );
  }


}