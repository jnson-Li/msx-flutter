import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

class MSXDisplayWalletConnectSupportedChains extends StatelessWidget {
  const MSXDisplayWalletConnectSupportedChains({
    super.key,
    required this.chainList,
    this.onConfirm,
    required this.walletData,
    this.title,
  });

  final String? title;
  final List<ChainInfo> chainList;
  final WalletEntity walletData;
  final Function(int)? onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: SizedBox(
            height: 16.0,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: Text(
              title ?? "",
              style: context.font17().semiBold(),
            ),
          ),
        ),
        Expanded(
            child: ListView.builder(
                itemCount: chainList.length,
                itemBuilder: (context, index) {
                  return item(context, index);
                })),
      ],
    );
  }

  Widget item(BuildContext context, int index) {
    var chain = chainList[index];
    return InkWell(
      onTap: () {
        context.pop();
      },
      child: Container(
        margin: EdgeInsets.only(top: index == 0 ? 16 : 0),
        padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
        child: Row(
          children: [
            Image.asset(
              chain.icon,
              width: 36,
              height: 36,
            ),
            const SizedBox(
              width: 12,
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chain.chain,
                  style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
                Row(
                  children: [
                    Text(
                      '${context.l10n().authorize_address}: ',
                      style: context.font13().copyWith(
                            color: context.cvColors().textThird,
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                    ),
                    Text(
                      MSXCommonUtils.formatLongString(MSXWeb3AccountService.ins
                          .getAddressByType(chain.chainType, walletData)),
                      style: context.font13().copyWith(
                            color: context.cvColors().textThird,
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                    ),
                  ],
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}
