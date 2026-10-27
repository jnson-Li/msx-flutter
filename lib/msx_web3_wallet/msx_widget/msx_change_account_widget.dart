import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

class MSXChangeAccountWidget extends StatelessWidget {
  const MSXChangeAccountWidget({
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
              style: context.font17().medium(),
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
        onConfirm?.call(index);
        context.pop();
      },
      child: Container(
        margin: EdgeInsets.only(top: index == 0 ? 16 : 0),
        padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
        child: Row(
          children: [
            Image.asset(
              chain.icon,
              width: 32,
              height: 32,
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
                Text(
                  MSXCommonUtils.formatLongString(MSXWeb3AccountService.ins.getAddressByType(chain.chainType, walletData)),
                  style: context.font12().copyWith(
                        color: context.cvColors().textThird,
                        fontWeight: MSXFontWeightXT.regular,
                      ),
                )
              ],
            ),
            const Spacer(),
            InkWell(
              onTap: () {
                var address = MSXWeb3AccountService.ins.getAddressByType(chain.chainType, walletData);
                Clipboard.setData(ClipboardData(text: address));
                XCMToast.success(context.l10n().copy_success);
                context.pop();
              },
              child: SvgPicture.asset(
                width: 18,
                height: 18,
                context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop),
              ),
            )
          ],
        ),
      ),
    );
  }
}
