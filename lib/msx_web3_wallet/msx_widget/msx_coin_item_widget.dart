import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_common_token_and_chain_icon_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_crypto_detail_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';

class MSXCoinItemWidget extends StatelessWidget {
  const MSXCoinItemWidget(
      {super.key,
      required this.chainInfo,
      required this.model,
      required this.userId,
      required this.account,
      required this.clickCallback});

  final ChainInfo? chainInfo;

  final Web3NewHomeDataAssets model;

  final String userId;
  final int account;

  final Function() clickCallback;

  @override
  Widget build(BuildContext context) {
    // 9月29号产品在群“Web3钱包需求（第三期）” 同步，钱包的Token 图标统一带公链图标，之前是主币不带，showChainIcon注释
    // bool showChainIcon = chainInfo != null && model.contractAddress != mainToken;
    return InkWell(
      onTap: clickCallback,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 12),
        child: Row(
          children: [
            MSXWeb3CommonTokenAndChainIconWidget(
              tokenLogUrl: model.icon,
              chainLogVisible:true,
              chainLogUrl: chainInfo?.icon,
            ),
            const SizedBox(
              width: 8,
            ),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.symbol ?? "--",
                  style: context.font16().copyWith(
                    fontWeight: FontWeight.w600
                  ),
                ),
                Visibility(
                    visible: true,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                              // text: "\$${model.usdtPrice??"--"}",
                              text: "\$${MSXNumberUtils.formatPriceAmount(model.usdtPrice)}",
                              style: context.font12().copyWith(
                                  color: context.cvColors().textThird,
                                  fontWeight: FontWeight.w400)),
                          WidgetSpan(
                            child: SizedBox(
                              width: 2,
                            ),
                          ),
                          TextSpan(
                              text: "${MSXNumberUtils.getSymbol(model.ratePercent)}${MSXNumberUtils.otherRate(model.ratePercent)}%",
                              style: context.font12().copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: MSXCommonUtils.limitPriceStrColor(context, model.ratePercent))),
                        ],
                      ),
                    ))
              ],
            )),
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    MSXNumberUtils.commonAmountFormatNumber(input: model.amount, decimalDigits: /*model.tokenDecimal??*/ 8),
                    style: context.font16().copyWith(
                        fontWeight: FontWeight.w600
                    ),
                  ),
                  Visibility(
                      visible: true,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                                text: "\$${MSXNumberUtils.formatPriceAmount( model.usdtAmount)}",
                                style: context.font12().copyWith(
                                    color: context.cvColors().textThird,
                                    fontWeight: FontWeight.w400)),
                            // WidgetSpan(
                            //   child: SizedBox(
                            //     width: 2,
                            //   ),
                            // ),
                            // TextSpan(
                            //     text: "----",
                            //     style: context
                            //         .font12()
                            //         .copyWith(fontWeight: FontWeight.w400)),
                          ],
                        ),
                      ))
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
