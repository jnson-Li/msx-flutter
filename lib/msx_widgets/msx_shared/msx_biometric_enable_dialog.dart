import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_shared/msx_row_two_button_widget2.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 普通身份认证共用的生物识别启用提示，不包含私钥或助记词操作。
class MSXBiometricEnableDialog extends StatelessWidget {
  const MSXBiometricEnableDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        minimum: const EdgeInsets.only(bottom: 20),
        maintainBottomViewPadding: true,
        child: SingleChildScrollView(
            child: Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: SizedBox(
                  height: 16.0,
                  child: SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                  ),
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              _buildIcon(context),
              const SizedBox(
                height: 20,
              ),
              _buildTitle(context),
              const SizedBox(
                height: 12,
              ),
              _buildContent(context),
              const SizedBox(
                height: 16,
              ),
              _buildBottom(context)
            ],
          ),
        )));
  }

  Widget _buildIcon(BuildContext context) => SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxWeb3ImgSafePrivateKey),
        width: 78,
        height: 120,
      );

  Widget _buildTitle(BuildContext context) => Text(
        context.l10n().web3_open_biometric,
        style: context.cvColors().textFirst.s18W500,
      );

  Widget _buildContent(BuildContext context) => Text(
        context.l10n().web3_open_biometric_info,
        style: context.cvColors().textSecond.s14W400,
        textAlign: TextAlign.center,
      );

  _buildBottom(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      child: MSXRowTwoButtonWidget2(
          leftClick: () {
            Navigator.pop(context);
          },
          rightTxt: context.l10n().enable,
          rightClick: () {
            Navigator.pop(context, true);
          }),
    );
  }
}
