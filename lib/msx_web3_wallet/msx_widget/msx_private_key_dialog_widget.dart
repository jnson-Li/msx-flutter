import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:path/path.dart';
import 'package:msx/msx_common/msx_common_export.dart';

enum MSXPrivateKeyDialogWidgetType {
  copyPrivateKey,
  showPrivateKey,
  copyMnemonic,
  showMnemonic,
  openBiometric
}

class MSXPrivateKeyDialogWidget extends StatelessWidget {
  final MSXPrivateKeyDialogWidgetType type;
  const MSXPrivateKeyDialogWidget({super.key, required this.type});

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
    if (type == MSXPrivateKeyDialogWidgetType.showPrivateKey ||
        type == MSXPrivateKeyDialogWidgetType.showMnemonic ||
        type == MSXPrivateKeyDialogWidgetType.openBiometric) {
      return SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxWeb3ImgSafePrivateKey),
        width: 78,
        height: 120,
      );
    }
    return SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxWeb3ImgCopyPrivateKey),
      width: 120,
      height: 120,
    );
  }

  _buildTitle(BuildContext context) {
    var title = "";
    if (type == MSXPrivateKeyDialogWidgetType.showPrivateKey ||
        type == MSXPrivateKeyDialogWidgetType.showMnemonic) {
      title = context.l10n().web3_show_private_title_safe;
    } else if (type == MSXPrivateKeyDialogWidgetType.openBiometric) {
      title = context.l10n().web3_open_biometric;
    } else {
      title = context.l10n().web3_show_private_title_copy;
    }
    return Text(title, style: context.cvColors().textFirst.s18W500);
  }

  _buildContent(BuildContext context) {
    var title = "";
    if (type == MSXPrivateKeyDialogWidgetType.showPrivateKey) {
      title = context.l10n().web3_show_private_content_show_prikey;
    } else if (type == MSXPrivateKeyDialogWidgetType.copyMnemonic) {
      title = context.l10n().web3_show_private_content_copy_mn;
    } else if (type == MSXPrivateKeyDialogWidgetType.showMnemonic) {
      title = context.l10n().web3_show_private_content_show_mn;
    } else if (type == MSXPrivateKeyDialogWidgetType.copyPrivateKey) {
      title = context.l10n().web3_show_private_content_copy_prikey;
    } else if (type == MSXPrivateKeyDialogWidgetType.openBiometric) {
      title = context.l10n().web3_open_biometric_info;
    }
    return Text(
      title,
      style: context.cvColors().textSecond.s14W400,
      textAlign: TextAlign.center,
    );
  }

  _buildBottom(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      child: MSXRowTwoButtonWidget2(
          leftClick: () {
            Navigator.pop(context);
          },
          rightTxt: _rightTxt(context),
          rightClick: () {
            Navigator.pop(context, true);
          }),
    );
  }

  String _rightTxt(BuildContext context) {
    if (type == MSXPrivateKeyDialogWidgetType.openBiometric) {
      return context.l10n().enable;
    }
    return context.l10n().confirm;
  }
}
