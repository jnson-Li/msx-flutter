import 'dart:io';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_container_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_all_account_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_import_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/generated/jc_assets.dart';

///备份私钥
class MSXWeb3WalletsImportPage extends StatefulWidget {
  const MSXWeb3WalletsImportPage(
      {super.key, required this.psw, this.isVault = false, this.createWalletError, this.isToBackUp});

  final String psw;
  final bool? createWalletError;
  final bool? isToBackUp;
  final bool isVault;

  @override
  State<MSXWeb3WalletsImportPage> createState() => MSX_Web3WalletsImportPageState();
}

class MSX_Web3WalletsImportPageState extends MSXWalletBaseState<MSXWeb3WalletsImportPage,
    MSXWeb3WalletsImportController> {
  TextEditingController get _controller => controller.controller;
  late FocusNode _focusNode;

  @override
  void onInit() {
    super.onInit();
    controller.psw.value = widget.psw;
    _focusNode = FocusNode();

    // 确保注册
    if (!Get.isRegistered<MSXWeb3AllAccountController>()) {
      Get.put(MSXWeb3AllAccountController());
    }
    if (!Get.isRegistered<MSXWeb3ContainerController>()) {
      Get.put(MSXWeb3ContainerController());
    }
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().web3_import_title,
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().import_txt,
        onClickCallback: () async {
          await Clipboard.setData(ClipboardData(text: ''));
          controller.importWallet().then((value) {
            if (value == true) {
              if(MSXVaultAccountTool.ins.isBindPush == true){
                MSXVaultAccountTool.ins.isBindPush = false;
                context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
                context.pop();
                context.push(MSXWalletMainRouters.walletSpotSafetyWalletUnbindPagePath);
              }else {
                context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
                Get.find<MSXWeb3ContainerController>().checkWalletExists();
                Get.find<MSXWeb3AllAccountController>()
                    .getWalletList(isCreate: true);
              }
              XCMToast.success(context.l10n().wallet_import_success);
            } else if (value == false) {
              XCMToast.error(context.l10n().input_error);
            }
          });
        },
        isEnable: controller.isPasswordValid.value,
      );
    });
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().input_privete_or_mnemonic,
            style: context.font26().medium().copyWith(
                  color: context.cvColors().textFirst,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n().input_private_or_mnemonic_warn,
            style: context.color3Size12(),
          ),
          const SizedBox(height: 28),
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: context.cvColors().bgInput,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: EdgeInsets.symmetric(horizontal: 11),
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
          Obx(() => Visibility(
              visible: controller.errorMsg.value.isNotEmpty,
              child: Text(
                controller.errorMsg.value,
                style: context.font12().copyWith(color: context.cvColors().red),
              ))),
          const SizedBox(
            height: 16,
          ),
          _getBtn()
        ],
      ),
    );
  }

  Widget _getBtn() {
    return Obx(() {
      if (controller.showClean.value) {
        return Row(
          children: [
            Spacer(),
            InkWell(
              onTap: () async {
                controller.delete();
              },
              child: Container(
                padding:
                    EdgeInsets.only(left: 12, right: 12, top: 5, bottom: 5),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: context.cvColors().borderStrong)),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      width: 12,
                      height: 12,
                      context.asset(MsximageAsset.assetSvgMsxSecurityDelete,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop),
                    ),
                    const SizedBox(
                      width: 2,
                    ),
                    Text(
                      context.l10n().clear_data,
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textFirst),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          Spacer(),
          InkWell(
            onTap: () async {
              controller.onScan();
            },
            child: Container(
              padding: EdgeInsets.only(left: 12, right: 12, top: 5, bottom: 5),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: context.cvColors().borderStrong)),
              child: Row(
                children: [
                  SvgPicture.asset(
                    width: 12,
                    height: 12,
                    context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeScan,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                  const SizedBox(
                    width: 2,
                  ),
                  Text(
                    context.l10n().web3_scan,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          InkWell(
            onTap: () async {
              ClipboardData? data = await Clipboard.getData('text/plain');
              if (data != null && data.text != null) {
                _controller.text = data.text!;
                controller.inputTxt.value = _controller.text;
              }
            },
            child: Container(
              padding: EdgeInsets.only(left: 12, right: 12, top: 5, bottom: 5),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: context.cvColors().borderStrong)),
              child: Row(
                children: [
                  SvgPicture.asset(
                    width: 14,
                    height: 14,
                    context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                  const SizedBox(
                    width: 2,
                  ),
                  Text(
                    context.l10n().paste,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                ],
              ),
            ),
          )
        ],
      );
    });
  }

  Widget _getTextField() {
    return TextField(
      controller: _controller,
      decoration: InputDecoration(
        hintText: context.l10n().input_private_or_mnemonic_warn2,
        hintStyle: context
            .font14()
            .medium()
            .copyWith(color: context.cvColors().textDisable),
        border: InputBorder.none,
        contentPadding: EdgeInsets.only(left: 5, right: 5, top: 10, bottom: 10),
      ),
      style: context.font14(),
      maxLines: null,
      // 允许多行
      expands: true,
      keyboardType: TextInputType.multiline,
    );
  }

  @override
  void onClose() {
    super.onClose();
  }

  @override
  MSXWeb3WalletsImportController createController() {
    return MSXWeb3WalletsImportController(context: context, isVault: widget.isVault);
  }
}
