import 'package:dartx/dartx.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_reset_password_controller.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

///修改密码
class MSXResetPasswordPage extends StatefulWidget {
  const MSXResetPasswordPage({super.key});

  @override
  State<MSXResetPasswordPage> createState() => MSX_ResetPasswordPageState();
}

class MSX_ResetPasswordPageState extends MSXWalletBaseState<MSXResetPasswordPage, MSXResetPasswordController> {
  final MSXSecurityCenterInputController _securityCenterInputController = MSXSecurityCenterInputController();

  final MSXSecurityCenterInputController _securityCenterInputControllerOld = MSXSecurityCenterInputController();

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().reset_psw,
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().finish,
        onClickCallback: () {
          // if(controller.checkOldPsw()){
          controller.toSetPsw().then((value) {
            if (value) {
              context.pop();
              XCMToast.success(context.l10n().psw_reset_success);
            }else{
              XCMToast.error(context.l10n().error_old_psw);
            }
          });

          // }else {
          //   _securityCenterInputControllerOld
          //       .setErrorText(context.l10n().error_psw);
          // }
        },
        isEnable: controller.buttonEnable.value,
      );
    });
    // _buildCompleteButton();
  }

  @override
  Widget buildBody(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: context.font14(),
                children: [
                  TextSpan(
                    text: context.l10n().web3_forget_psw_warn,
                  ),
                  TextSpan(
                    text: context.l10n().view_method,
                    style: TextStyle(
                      color: context.cvColors().main,
                      decoration: TextDecoration.underline,
                      fontSize: 14,
                      fontWeight: MSXFontWeightXT.regular
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        final url = MSXZendeskHelper.getWeb3ZendeskPathUrlWith(
                            MSXZendeskHelper.web3ForgetPswGuide);
                        pushToWebView(url: url);
                      },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30,),
            Text(
              context.l10n().tfa_old_pwd,
              style: context.font14(),
            ),
            const SizedBox(
              height: 8,
            ),
            MSXSecurityCenterInputWidget(
              controller: _securityCenterInputControllerOld,
              hintText: context.l10n().tfa_input_old_loginpwd,
              inputType: MSXSecurityCenterInputType.password,
              isNeedCheckPassword: true,
              viewFinishWidget: false,
              onChanged: (value) {
                controller.setOldPsw(value);
              },
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().tfa_new_pwd,
              style: context.font14(),
            ),
            const SizedBox(
              height: 8,
            ),
            MSXSecurityCenterInputWidget(
              hintText: context.l10n().safety_toast_new_login_pwd,
              inputType: MSXSecurityCenterInputType.password,
              isNeedCheckPassword: true,
              viewFinishWidget: false,
              onChanged: (value) {
                controller.validatePassword(value);
                setErrorView();
              },
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().tfa_confirm_new_pwd,
              style: context.font14(),
            ),
            const SizedBox(
              height: 8,
            ),
            MSXSecurityCenterInputWidget(
              controller: _securityCenterInputController,
              hintText: context.l10n().safety_toast_new_login_pwd,
              inputType: MSXSecurityCenterInputType.password,
              isNeedCheckPassword: true,
              viewFinishWidget: false,
              onChanged: (value) {
                controller.validateConfirmPassword(value);
                setErrorView();
              },
            ),
          ],
        ),
      ),
    );
  }

  void setErrorView() {
    if (controller.pwdAgainText.value.isNullOrEmpty == true) {
      _securityCenterInputController.setErrorText(null);
      return;
    }
    if (controller.pwdText.value != controller.pwdAgainText.value) {
      _securityCenterInputController.setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    } else {
      _securityCenterInputController.setErrorText(null);
    }
  }

  @override
  MSXResetPasswordController createController() {
    return MSXResetPasswordController();
  }
}
