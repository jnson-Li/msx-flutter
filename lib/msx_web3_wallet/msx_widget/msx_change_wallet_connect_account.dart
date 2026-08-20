import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_connect_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';

class MSXChangeWalletConnectAccount extends StatelessWidget {
  const MSXChangeWalletConnectAccount({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: GetBuilder<MSXWeb3WalletConnectController>(builder: (controller) {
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
              padding: EdgeInsets.only(top: 12, bottom: 12),
              child: Text(
                context.l10n().select_account,
                style: context.font17().semiBold(),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: controller.walletViews.length,
              itemBuilder: (context, index) {
                final account = controller.walletViews[index];
                return Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  child: InkWell(
                    onTap: () {
                      controller.selectWallet(index);
                      Navigator.pop(context);
                    },
                    child: Stack(
                      children: [
                        Visibility(
                            visible: controller.selectedIndex.value == index,
                            child: Positioned(
                              right: 0,
                              top: 22,
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxWeb3ItemSelectImg,
                                width: 30,
                                height: 30,
                              ),
                            )),
                        Container(
                          height: 60,
                          padding: EdgeInsets.only(left: 10, right: 10),
                          margin: EdgeInsets.only(top: 22),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: controller.selectedIndex.value == index
                                      ? context.cvColors().main
                                      : context.cvColors().borderSubtle,
                                  width: controller.selectedIndex.value == index
                                      ? 2
                                      : 1)),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${account.wallet.displayName(context).length > 10 ? account.wallet.displayName(context).substring(0, 10) + '...' : account.wallet.displayName(context)}",
                                      style: context.font16().copyWith(
                                            fontWeight: MSXFontWeightXT.medium,
                                          ),
                                    ),
                                    Text(
                                      MSXCommonUtils.formatLongString(account.displayAddress),
                                      style: context.font13(),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                "${MSXNumberUtils.visSymbol(account.balance) ? "\$" : ""}"
                                "${MSXNumberUtils.totalAsset(account.balance)}",
                                style: context
                                    .font16()
                                    .copyWith(fontWeight: MSXFontWeightXT.w500),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }));
  }
}
