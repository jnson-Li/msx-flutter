import 'dart:io';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_backups_private_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_clipboard_service.dart';
import 'package:msx/generated/jc_assets.dart';

///备份私钥
class MSXWeb3WalletsBackupsPrivatePage extends StatefulWidget {
  const MSXWeb3WalletsBackupsPrivatePage({super.key, required this.psw});
  final String psw;

  @override
  State<MSXWeb3WalletsBackupsPrivatePage> createState() => MSX_Web3WalletsBackupsPrivatePageState();
}

class MSX_Web3WalletsBackupsPrivatePageState
    extends MSXWalletBaseState<MSXWeb3WalletsBackupsPrivatePage, MSXWeb3WalletsBackupsPrivateController> {
  final TextEditingController _controller = TextEditingController();
  late FocusNode _focusNode;
  // final MSXClipboardService _clipboardHelper = MSXClipboardService();

  @override
  void onInit() {
    super.onInit();
    controller.getPrivateKey(widget.psw);
    _focusNode = FocusNode();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar();
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return _buildCompleteButton();
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() => Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().setups_private,
                style: context.boldNumber(),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n().setups_private_warn,
                style: context.color3Size12(),
              ),
              const SizedBox(height: 32),
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Platform.isIOS
                    ? _getTextField()
                    : Listener(
                        ///为适配鸿蒙手机obscureText导致的焦点失效问题
                        onPointerDown: (e) {
                          if (!FocusScope.of(context).hasFocus) {
                            FocusScope.of(context).requestFocus(_focusNode);
                          }
                        },
                        child: _getTextField(),
                      ),
              ),
              const SizedBox(
                height: 6,
              ),
              Visibility(
                  visible: controller.pwdText.value.isEmpty,
                  child: Text(
                    context.l10n().error_psw,
                    style: context.font12().copyWith(color: context.cvColors().red),
                  )),
              const SizedBox(
                height: 16,
              ),
              Visibility(
                  visible: controller.pwdText.value.isNotEmpty,
                  child: Row(
                    children: [
                      Spacer(),
                      InkWell(
                        onTap: () async {
                          // _clipboardHelper.copyWithAutoClear(context, controller.pwdText.value);
                          MSXClipboardService().copyWithAutoClear(context, controller.pwdText.value, seconds: 30);
                        },
                        child: Container(
                          padding: EdgeInsets.only(left: 12, right: 12, top: 5, bottom: 5),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: context.cvColors().divideSecondLine)),
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                width: 18,
                                height: 18,
                                context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
                                colorFilter:
                                    ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                              ),
                              const SizedBox(
                                width: 2,
                              ),
                              Text(
                                context.l10n().copy_private,
                                style: context.font12().copyWith(color: context.cvColors().textFirst),
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  )),
            ],
          ),
        ));
  }

  Widget _getTextField() {
    _controller.text = controller.pwdText.value;
    return TextField(
      readOnly: true,
      controller: _controller,
      decoration: InputDecoration(
        hintStyle: context.font14().copyWith(color: context.cvColors().textDisable),
        border: InputBorder.none,
        contentPadding: EdgeInsets.only(left: 5, right: 5, top: 10, bottom: 10),
      ),
      style: context.font14(),
      maxLines: null,
      expands: true,
      onChanged: (text) {
        controller.pwdText.value = text;
        controller.checkPasswordValid();
      },
      keyboardType: TextInputType.multiline,
    );
  }

  Widget _buildCompleteButton() {
    return Obx(() => InkWell(
          onTap: () {
            // context.push(MSXWeb3WalletsRouters.web3WalletVerifyMnemonic,
            //     extra: {
            //       MSXWeb3WalletsRouters.mnemonicBean: controller.mnemonicList
            //     });
            if (!controller.isPasswordValid.value) {
              context.pop();
            }
          },
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              alignment: Alignment.center,
              height: 48,
              decoration: BoxDecoration(
                  color: controller.isPasswordValid.value
                      ? context.cvColors().buttonDisabledColor
                      : context.cvColors().main,
                  borderRadius: BorderRadius.circular(24)),
              child: Text(context.l10n().continue_txt,
                  style: context.h2().copyWith(fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textWhite)),
            ),
          ),
        ));
  }

  @override
  void dispose() {
    super.dispose();
    // _clipboardHelper.dispose();
  }

  @override
  MSXWeb3WalletsBackupsPrivateController createController() {
    return MSXWeb3WalletsBackupsPrivateController();
  }
}
