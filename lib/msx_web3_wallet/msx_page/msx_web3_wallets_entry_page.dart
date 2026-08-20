import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_entry_button.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_all_account_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_entry_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_entry_button_new.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_text_high_light.dart';

//web3 钱包首页
class MSXWeb3WalletsEntryPage extends StatefulWidget {
  const MSXWeb3WalletsEntryPage({super.key});

  @override
  State<MSXWeb3WalletsEntryPage> createState() => MSX_Web3WalletsEntryPageState();
}

class MSX_Web3WalletsEntryPageState
    extends MSXWalletBaseState<MSXWeb3WalletsEntryPage, MSXWeb3WalletsEntryController> {
  final MSXSecurityCenterInputController _securityCenterInputController =
      MSXSecurityCenterInputController();

  @override
  bool get wantKeepAlive => true;

  @override
  MSXWeb3WalletsEntryController createController() {
    return MSXWeb3WalletsEntryController();
  }

  @override
  Widget buildBody(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
        context.go(MSXRouterManifest.mainPage);
      },
      child:Column(
        children: [
          MSXWeb3SwitchButtonNew(fromWeb3: true),
          Center(
            child: Padding(
              padding: EdgeInsets.only(top: 20, left: 40, right: 40),
              child:
                  Lottie.asset(MsximageAsset.assetJsonMsxWeb3EntryLogoLottieAnimation),
            ),
          ),
          const SizedBox(
            height: 40,
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: MSXTextHighLight(
              text: context.l10n().web3_splash_text,
              keywords: ["Ju.com", "MSXWallet"],
              normalStyle:
              context.font30().copyWith(fontWeight: FontWeight.w700),
              highlightStyle: context.font30().copyWith(
                  fontWeight: FontWeight.w700, color: context.cvColors().main),
            ),
          ),
          const Expanded(child: SizedBox()),
          _buildButton(),
          const SizedBox(
            height: 20,
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateWallet() async {

    // 无Web3 钱包，弹窗选择
    final type = await showJuSelectCreateWalletTypeDialog(context, controller.isImport.value ? MSXWalletAddType.import : MSXWalletAddType.create);
    if (type != null) {
      // 确保 MSXWeb3AllAccountController 已经注册
      if (!Get.isRegistered<MSXWeb3AllAccountController>()) {
        Get.put(MSXWeb3AllAccountController());
      }
      context.push(MSXWeb3WalletsRouters.web3WalletSetPsw, extra: {
        MSXWeb3WalletsRouters.IS_IMPORT_WALLET: controller.isImport.value,
        MSXWeb3WalletsRouters.IS_VAULT: type.name == 'vault' ? true : false,
      });
    }
  }

  void setErrorView() {
    if (controller.pwdText.value.isEmpty) {
      _securityCenterInputController.setErrorText(null);
      return;
    }
    // if (controller.pwdText.value != controller.pwdAgainText.value) {
    //   _securityCenterInputController
    //       .setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    // } else {
    //   _securityCenterInputController.setErrorText(null);
    // }
  }

  Widget _buildButton() {
    return Column(
      children: [
        InkWell(
          onTap: () {
            controller.isImport.value = false;

            controller.checkWalletExists().then((value) {
              if (value) {
                context.push(MSXWeb3WalletsRouters.web3WalletHome);
                XCMToast.success(context.l10n().wallet_had_create);
              } else {
                _handleCreateWallet();
              }
            });
          },
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            alignment: Alignment.center,
            height: 48,
            decoration: BoxDecoration(
                color: context.cvColors().textFirst,
                borderRadius: BorderRadius.circular(50)),
            child: Text(context.l10n().create_wallet,
                style: context.h2().copyWith(
                    fontSize: 16,
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textInverseMain)),
          ),
        ),
        // const SizedBox(
        //   height: 20,
        // ),
        InkWell(
          onTap: () {
            controller.isImport.value = true;
            //先不验证密码弹窗，都是进入输入密码页面
            controller.checkWalletExists().then((value) {
              if (value) {
                context.push(MSXWeb3WalletsRouters.web3WalletHome);
                XCMToast.success(context.l10n().wallet_had_create);
              } else {
                _handleCreateWallet();
              }
            });
          },
          child: Text(
            context.l10n().import_wallet,
            style: context.font16().copyWith(fontWeight: FontWeight.w500),
          ),
        )
      ],
    );
  }
}
