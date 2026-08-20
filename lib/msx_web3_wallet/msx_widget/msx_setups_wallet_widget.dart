import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

Future showBackupWalletWidget(BuildContext context,
    {required VoidCallback toBackup}) {
  return MSXCommonDialogWidget.show(
      context: context,
      child: MSXSetupsWalletWidget(aboveClickCallback: toBackup));
}

class MSXSetupsWalletWidget extends StatelessWidget {
  const MSXSetupsWalletWidget({super.key, required this.aboveClickCallback});

  final VoidCallback aboveClickCallback;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Container(
            margin:
                const EdgeInsets.symmetric(horizontal: 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Center(
                child: SizedBox(
                  height: 12.0,
                  child: SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 24),
                  width: 120,
                  height: 120,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxWalletsUnsetupsImg),
                  ),
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              Center(
                child: Text(
                  textAlign: TextAlign.center,
                  context.l10n().has_not_setup_mnemonic,
                  style: context
                      .font18()
                      .copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              Center(
                child: Text(
                  textAlign: TextAlign.center,
                  context.l10n().had_not_setup_mnemonic_warn,
                  style: context.font14().copyWith(
                        color: context.cvColors().textIconRebateHints,
                      ),
                ),
              ),
              const SizedBox(
                height: 16,
              ),
              _buildButton(context),
            ])));
  }

  Widget _buildButton(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: aboveClickCallback,
          child: Container(
            width: double.infinity,
            alignment: Alignment.center,
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 20),
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(50)),
            child: Text(context.l10n().immediately_setups,
                style: context.h2().copyWith(
                    fontSize: 16,
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textWhite)),
          ),
        ),
        InkWell(
          onTap: () {
            context.popHybrid();
          },
          child: Container(
            alignment: Alignment.center,
            child: Text(
              context.l10n().not_yet_setups,
              style:
                  context.font16().copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        )
      ],
    );
  }
}
