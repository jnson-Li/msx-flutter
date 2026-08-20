import 'dart:io';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:get/get.dart';

void showAddChainBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return const MSX_AddChainDialog();
    },
  );
}

class MSX_AddChainDialog extends StatelessWidget {
  const MSX_AddChainDialog();

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height: 6.0,
              ),
              SizedBox(
                height: 3.0,
                width: 31,
                child: SvgPicture.asset(
                  context
                      .asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
              const SizedBox(
                height: 3.0,
              ),
              const SizedBox(
                height: 14,
              ),
              Align(
                  alignment: AlignmentDirectional.center,
                  child: Text(
                    context.l10n().web3_add_network_title,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 26 / 18,
                        color: context.cvColors().textFirst),
                  )),
              const SizedBox(
                height: 20,
              ), // 内容选项
              Column(
                children: [
                  _buildModeItem(
                    context,
                    svgAsset: MsximageAsset.assetSvgMsxWeb3AddChain1,
                    title: context.l10n().web3_add_network_content_1,
                  ),
                  const SizedBox(height: 8),
                  _buildModeItem(
                    context,
                    svgAsset: MsximageAsset.assetSvgMsxWeb3AddChain2,
                    title: context.l10n().web3_add_network_content_2,
                  ),
                  const SizedBox(height: 8),
                  _buildModeItem(
                    context,
                    svgAsset: MsximageAsset.assetSvgMsxWeb3AddChain3,
                    title: context.l10n().web3_add_network_content_3,
                  ),
                  const SizedBox(height: 8),
                  _buildModeItem(
                    context,
                    svgAsset: MsximageAsset.assetSvgMsxWeb3AddChain4,
                    title: context.l10n().web3_add_network_content_4,
                  ),
                  const SizedBox(height: 24),
                  MSXRowTwoButtonWidget2(
                    leftClick: () {
                      Navigator.pop(context);
                    },
                    rightTxt: context.l10n().otc_add_pay_method_add_text,
                    rightClick: () {
                      _onTap(context);
                    },
                  ),
                  Platform.isIOS
                      ? const SizedBox(height: 20)
                      : const SizedBox(height: 0),
                ],
              ),
            ],
          ),
        ));
  }

  Widget _buildModeItem(BuildContext context, {
    required String svgAsset,
    required String title,
  }) {
    return GestureDetector(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: context.cvColors().borderSubtle, width: 1)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 48,
              height: 48,
              child: SvgPicture.asset(
                context.asset(svgAsset),
                width: 48,
                height: 48,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onTap(BuildContext context) {
    MSXWeb3AccountService.ins.getPwd(context).then((pwd) {
      MSXWeb3AccountService.ins.getWallet().then((wallet) {
        MSXWeb3AccountService.ins
            .addSolTronAccount(
            pwd: pwd, userId: wallet.userId, account: wallet.account)
            .then((res) {
          if (res == true) {
            Get.find<MSXWalletHomeTabWalletController>().fixChainInfoList();
            context.popHybrid();
          }
        });
      });
    });
  }
}
