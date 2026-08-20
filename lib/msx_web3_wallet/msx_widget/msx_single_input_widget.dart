import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

class MSXSingleInputWidget extends StatefulWidget {
  const MSXSingleInputWidget({super.key, required this.confirmCallback});

  final Function(String) confirmCallback;

  @override
  State<MSXSingleInputWidget> createState() => MSX_SingleInputWidgetState();
}

class MSX_SingleInputWidgetState extends State<MSXSingleInputWidget> {
  final MSXSecurityCenterInputController _securityCenterInputController =
      MSXSecurityCenterInputController();

  String _inputTxt = "";
  bool enabled = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  20, 0, 20, 20 + MediaQuery.of(context).padding.bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: SizedBox(
                      height: 12.0,
                      child: SvgPicture.asset(
                        context
                            .asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  Text(
                    context.l10n().input_psw,
                    style: context.font18().semiBold(),
                  ),
                  const SizedBox(
                    height: 24,
                  ),
                  MSXSecurityCenterInputWidget(
                    controller: _securityCenterInputController,
                    hintText: context.l10n().please_input_psw,
                    inputType: MSXSecurityCenterInputType.password,
                    isNeedCheckPassword: true,
                    viewFinishWidget: false,
                    onChanged: (psw) {
                      _inputTxt = psw;
                    },
                    onEnable: (enabled) {
                      setState(() {
                        this.enabled = enabled;
                      });
                    },
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      final url = MSXZendeskHelper.getWeb3ZendeskPathUrlWith(
                          MSXZendeskHelper.web3ForgetPswGuide);
                      pushToWebView(url: url);
                    },
                    child: Row(
                      children: [
                        Text(
                          context.l10n().edit_wallet_forgot_password,
                          style: context.cvColors().textFirst.s14W400,
                        ),
                        SizedBox(width: 2),
                        SvgPicture.asset(
                            width: 16,
                            height: 16,
                            context.asset(
                                MsximageAsset.assetSvgMsxWeb3ForgotPasswordArrowRight))
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 32,
                  ),
                  MSXRowTwoButtonWidget2(
                    rightBtnEnable: enabled,
                    leftClick: () {
                      Navigator.pop(context);
                    },
                    rightTxt: context.l10n().confirm,
                    rightClick: () {
                      if (isButtonEnable()) {
                        widget.confirmCallback.call(_inputTxt);
                        Navigator.pop(context, _inputTxt);
                      }
                    },
                  ),
                ],
              ),
            )));
  }

  bool isButtonEnable() {
    return _inputTxt.isNotEmpty && MSXCommonUtils.isButtonEnable(_inputTxt);
  }

  @override
  void dispose() {
    super.dispose();
    _securityCenterInputController.dispose();
  }
}
