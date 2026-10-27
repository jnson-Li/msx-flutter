import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXSwapAddTokenWidget extends StatelessWidget {
  final VoidCallback? leftClick;
  final VoidCallback? rightClick;
  final String tokenSymbol;
  final bool btnEnable;
  final bool? showLoading;
  const MSXSwapAddTokenWidget(
      {super.key,
      required this.tokenSymbol,
      required this.btnEnable,
      this.leftClick,
      this.rightClick,
      this.showLoading});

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
                    context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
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

  _buildIcon(BuildContext context) {
    return SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxWeb3SwapAddTokenDialogLogo),
      width: 120,
      height: 120,
    );
  }

  _buildTitle(BuildContext context) {
    var title = context.l10n().swap_token_not_found;
    return Text(title, style: context.cvColors().textFirst.s18W500);
  }

  _buildContent(BuildContext context) {
    var content = context.l10n().swap_add_token_desc.format([tokenSymbol]);
    return Text(
      content,
      style: context.cvColors().textSecond.s14W400,
      textAlign: TextAlign.center,
    );
  }

  _buildBottom(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      child: MSXRowTwoButtonWidget2(
          rightshowLoading: showLoading,
          rightBtnEnable: btnEnable,
          leftClick: leftClick,
          rightTxt: _rightTxt(context),
          rightClick: rightClick),
    );
  }

  String _rightTxt(BuildContext context) {
    return context.l10n().swap_add_token_continue;
  }
}
