import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_self_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';

class MSXEnableVaultDialog extends StatelessWidget {

  final Function() confirmCallback;

  const MSXEnableVaultDialog({super.key, required this.confirmCallback});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        minimum: EdgeInsets.only(bottom: 20),
        maintainBottomViewPadding: true,
        child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: SizedBox(
                      height: 16.0,
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  Text(context.l10n().safety_wallet_enable_confirm,style: context.cvColors().textFirst.s18W600,),
                  const SizedBox(
                    height: 12,
                  ),
                  Text(context.l10n().safety_wallet_enable_vault_tips,style: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.w400
                  ),),

                  const SizedBox(
                    height: 16,
                  ),
                  _buildBottom(context)
                ],
              ),
            )));
  }

  _buildBottom(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      child: MSXRowTwoButtonSelfWidget(
        leftBoxDecoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().borderStrong
          ),
          borderRadius: BorderRadius.circular(100),
        ),
          leftClick: () {
            Navigator.pop(context);
          },
          rightTxt: context.l10n().confirm,
          rightClick: () {
            Navigator.pop(context, true);
            confirmCallback.call();
          }),
    );
  }
}
