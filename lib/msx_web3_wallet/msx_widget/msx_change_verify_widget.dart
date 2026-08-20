import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXChangeVerifyWidget extends StatelessWidget {
  final bool canCheckBiometrics;
  const MSXChangeVerifyWidget({super.key, required this.canCheckBiometrics});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        minimum: EdgeInsets.only(bottom: 20),
        maintainBottomViewPadding: true,
        child: SingleChildScrollView(
            child: Stack(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: SizedBox(
                      height: 16.0,
                      child: SvgPicture.asset(
                        context
                            .asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 11,
                  ),
                  Text(
                    context.l10n().web3_verify_method,
                    textAlign: TextAlign.center,
                    style: context.font18().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                  ),
                  const SizedBox(
                    height: 32,
                  ),
                  Visibility(
                    visible: canCheckBiometrics,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: buildItem(
                          context: context,
                          title: context.l10n().web3_biometric,
                          content: context.l10n().web3_biometric_info,
                          onTap: () {
                            Navigator.pop(context, 1);
                          },
                          selected:
                              MSXWeb3AccountService.ins.getBiometricIndex() == 1),
                    ),
                  ),
                  buildItem(
                      context: context,
                      title: context.l10n().web3_pwd_verify,
                      content: context.l10n().wen3_pwd_verify_info,
                      onTap: () {
                        Navigator.pop(context, 0);
                      },
                      selected:
                          MSXWeb3AccountService.ins.getBiometricIndex() == 0),
                ],
              ),
            ),
            // InkWell(
            //   onTap: () {
            //     Navigator.pop(context);
            //   },
            //   child: SvgPicture.asset(
            //     MsximageAsset.assetSvgMsxWeb3IcWeb3TradeClose,
            //     width: 14,
            //     height: 14,
            //   ),
            // )
            //     .extStyle(padding: const EdgeInsets.all(10))
            //     .positioned(right: 20, top: 17)
          ],
        )));
  }

  Widget buildItem(
      {required BuildContext context,
      required String title,
      required String content,
      required VoidCallback onTap,
      required bool selected}) {
    return InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Visibility(
                visible: selected,
                child: Positioned(
                  right: 0,
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3ItemSelectImg,
                    width: 30,
                    height: 30,
                  ),
                )),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: selected
                      ? Border.all(color: context.cvColors().main, width: 2)
                      : null),
              child: Row(
                children: [
                  Expanded(
                      child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        content,
                        style: context.font12().copyWith(
                              color: context.cvColors().textThird,
                              fontWeight: MSXFontWeightXT.regular,
                            ),
                      ),
                    ],
                  )),
                ],
              ),
            ),
          ],
        ));
  }
}
