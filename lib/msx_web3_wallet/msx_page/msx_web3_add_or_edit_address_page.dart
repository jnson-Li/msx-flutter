import 'dart:math';

import 'package:msx/msx_common/msx_basic_extension.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_add_or_edit_address_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_address_book_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_chain_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_input_crpyto_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';

class MSXWeb3AddOrEditAddressBookPage extends StatefulWidget {
  const MSXWeb3AddOrEditAddressBookPage(
      {super.key, required this.addressModel});

  final MSXAddressBook? addressModel;

  @override
  State<MSXWeb3AddOrEditAddressBookPage> createState() =>
      MSX_Web3AddOrEditAddressBookPageState();
}

class MSX_Web3AddOrEditAddressBookPageState extends MSXWalletBaseState<
    MSXWeb3AddOrEditAddressBookPage, MSXWeb3AddOrEditAddressController> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: controller.hasModel.value
          ? context.l10n().edit_address
          : context.l10n().wallet_add_adress,
      actions: [
        Obx(() {
          return controller.hasModel.value
              ? InkWell(
                  onTap: () {
                    //删除操作
                    if (widget.addressModel != null)
                      controller
                          .deleteData(widget.addressModel!)
                          .then((value) {
                        if (value) {
                          Get.find<MSXWeb3AddressBookController>()
                              .getAddressBookList();
                          XCMToast.success(context.l10n().delete_success);
                          context.pop();
                        } else {
                          XCMToast.success(context.l10n().deal_fail);
                        }
                      });
                    else {
                      XCMToast.success(context.l10n().deal_fail);
                    }
                  },
                  child: SvgPicture.asset(
                    width: 24,
                    height: 24,
                    context.asset(MsximageAsset.assetSvgMsxWeb3DeleteAddressImg,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcIn,
                    ),
                  ),
                )
              : SizedBox();
        }),
      ],
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().wallet_save_address,
        onClickCallback: () {
          controller
              .saveData(oldAddress: widget.addressModel)
              .then((value) {
            _showSaveResult(value);
          });
        },
        isEnable: controller.saveEnable.value,
      );
    });
  }

  void _showSaveResult(MSXSaveResult result) {
    switch (result) {
      case MSXSaveResult.success:
        Get.find<MSXWeb3AddressBookController>().getAddressBookList();
        XCMToast.success(context.l10n().save_success);
        context.pop();
        break;
      case MSXSaveResult.failed:
        XCMToast.error(context.l10n().save_fail);
        break;
      case MSXSaveResult.repeat:
        XCMToast.error("已有相同地址");
        break;
    }
  }

  @override
  void onReady() {
    super.onReady();
    controller.hasModel.value = widget.addressModel != null;
    if (controller.hasModel.value) {
      controller.selectChainId.value =
          widget.addressModel!.chainInfo.chainId;
      controller.selectChainInfo.value = widget.addressModel!.chainInfo;
      controller.addTextFieldListener(context);
      controller.nameController.text = widget.addressModel!.name;
      controller.addressController.text = widget.addressModel!.address;
      controller.isSaveEnable();
    } else {
      controller.selectChainInfo.value =
          MSXWeb3AccountService.ins.getCurrentChain();
      controller.selectChainId.value =
          MSXWeb3AccountService.ins.getCurrentChain().chainId;
      controller.addTextFieldListener(context);
    }
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            showChangeChainWidget(
              context,
              selectChainId: controller.selectChainId.value,
            ).then((chainId) async {
              if (chainId != null) {
                await controller.changeDiffChain(chainId, context);
              }
            });
          },
          child: Obx(() => MSXInputTextWidget(
                title: context.l10n().network,
                leftIconWidget: MSXRoundedNetworkImage(
                  context: context,
                  imageUrl: controller.selectChainInfo.value?.icon,
                  width: 16,
                  height: 16,
                ),
                leftText: controller.selectChainInfo.value?.symbol ?? "",
                rightWidget: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxUserArrowRight,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop)),
                marginTop: 12,
              ).intoPadding(
                  padding: const EdgeInsets.only(left: 20, right: 20))),
        ),
        // Obx(
        //   () =>
        MSXInputTextWidget(
          title: context.l10n().coin_name,
          hint: context.l10n().address_name,
          canInput: true,
          mController: controller.nameController,
        ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20)),
        // ),
        Obx(
          () => MSXInputTextWidget(
            title: context.l10n().address,
            canInput: true,
            mController: controller.addressController,
            rightWidget: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onPaste(),
              child: Text(
                context.l10n().paste,
                style: context.font14().copyWith(
                    color: context.cvColors().main,
                    fontWeight: MSXFontWeightXT.w500),
              ),
            ),
            inputRightTextIconClick: () async {
              _onPaste();
            },
            errorMsg: controller.addressErrorMsg.value,
          ).intoPadding(
              padding: const EdgeInsets.only(left: 20, right: 20)),
        ),
      ],
    );
  }

  void _onPaste() {
    controller.onPaste();
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() {
     showBackupWalletWidget(context, toBackup: () {
      Navigator.pop(context);
      inputPswAndNext();
    });
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXCommonUtils.checkPsw(context, controller.chainType.value, psw)
          .then((value) {
        if (value) {
          MSXCommonUtils.toNext(context, controller.chainType.value, psw,
              isBackups: true);
        }
      });
    });
  }

  @override
  MSXWeb3AddOrEditAddressController createController() {
    return MSXWeb3AddOrEditAddressController();
  }
}
