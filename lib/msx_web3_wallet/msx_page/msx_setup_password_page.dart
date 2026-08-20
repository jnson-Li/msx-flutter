import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_setup_password_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';

class MSXSetupPasswordPage extends StatefulWidget {
  const MSXSetupPasswordPage({
    super.key,
    required this.isImport,
    this.isVault = false,
  });
  final bool isImport;
  final bool isVault;

  @override
  State<MSXSetupPasswordPage> createState() => MSX_SetupPasswordPageState();
}

class MSX_SetupPasswordPageState
    extends MSXWalletBaseState<MSXSetupPasswordPage, MSXSetupPasswordController> {
  final MSXSecurityCenterInputController _securityCenterInputController =
      MSXSecurityCenterInputController();

  @override
  void initState() {
    super.initState();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar();
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnBgColor: context.cvColors().bgInversePrimary,
        btnTxt: context.l10n().next_step,
        btnTextColor: context.cvColors().textInverseMain,
        onClickCallback: () {
          if (controller.isPasswordValid.value) {
            if (widget.isImport) {
              context.push(MSXWeb3WalletsRouters.web3WalletImport, extra: {
                MSXWeb3WalletsRouters.PSW_KEY: controller.pwdText.value,
                MSXWeb3WalletsRouters.IS_VAULT: widget.isVault
              });
            } else {
              controller.createWallet(widget.isImport).then((value) {
                if (value) {
                  context.push(MSXWeb3WalletsRouters.web3WalletCreateMnemonic,
                      extra: {
                        MSXWeb3WalletsRouters.PSW_KEY: controller.pwdText.value,
                        MSXWeb3WalletsRouters.IS_VAULT: widget.isVault, // todo是否来自保险库
                      });
                } else {
                  //todo 这里应该是创建钱包失败的情况 产品暂定不处理，所以页直接跳进去，我这边做一下区分，传一个error 标识吧
                  // context.push(MSXWeb3WalletsRouters.web3WalletCreateMnemonic, extra: {
                  //   MSXWeb3WalletsRouters.PSW_KEY: controller.pwdText.value,
                  //   MSXWeb3WalletsRouters.CREATE_WALLET_ERROR: true,
                  // });
                  XCMToast.error(context.l10n().create_fail);
                }
              });
            }
          }
        },
        isEnable: controller.isPasswordValid.value,
      );
    });
  }

  @override
  Widget buildBody(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return true;
      },
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // if (!widget.isImport) _buildMnemonicWarning(widget.walletData['mnemonic']),
              _buildPasswordForm()
              // Expanded(
              //     child: _buildPasswordForm()),
              // _buildCompleteButton(widget.walletData),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().set_psw,
          style: context.boldNumber(),
        ),
        const SizedBox(height: 8),
        Text(
          context.l10n().set_psw_warn,
          style: context.color3Size12(),
        ),
        const SizedBox(height: 40),
        Text(
          context.l10n().set_psw,
          style:
              context.font14().copyWith(color: context.cvColors().textFirst),
        ),
        const SizedBox(height: 16),
        MSXSecurityCenterInputWidget(
          // title: context.l10n().set_psw,
          hintText: context.l10n().please_input_psw,
          isNeedCheckPassword: true,
          inputType: MSXSecurityCenterInputType.password,
          viewFinishWidget: false,
          onChanged: (value) {
            controller.validatePassword(value);
            setErrorView();
          },
        ),
        const SizedBox(height: 12),
        MSXSecurityCenterInputWidget(
          controller: _securityCenterInputController,
          hintText: context.l10n().input_psw_again,
          inputType: MSXSecurityCenterInputType.password,
          isNeedCheckPassword: true,
          viewFinishWidget: false,
          onChanged: (value) {
            controller.validateConfirmPassword(value);
            setErrorView();
          },
        ),
      ],
    );
  }

  @override
  MSXSetupPasswordController createController() {
    return MSXSetupPasswordController();
  }

  void setErrorView() {
    if (controller.pwdAgainText.value.isNullOrEmpty == true) {
      _securityCenterInputController.setErrorText(null);
      return;
    }
    if (controller.pwdText.value != controller.pwdAgainText.value) {
      _securityCenterInputController
          .setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    } else {
      _securityCenterInputController.setErrorText(null);
    }
  }
}
