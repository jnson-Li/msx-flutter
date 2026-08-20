import 'dart:io';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_user_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_mnemonic_list_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_all_account_controller.dart';

class MSXWeb3NewAccountPage extends StatefulWidget {
  final String pwd;
  const MSXWeb3NewAccountPage({super.key, required this.pwd});

  @override
  State<StatefulWidget> createState() {
    return MSX_Web3NewAccountPageState();
  }
}

class MSXWeb3NewAccountPageController extends MSXBaseController {
  MSXSecurityCenterInputController textController =
      MSXSecurityCenterInputController();

  List<UserEntity> userList = [];

  Rx<UserEntity?> selectedItem = Rx(null);

  RxBool enabled = RxBool(false);

  Rx<String?> text = Rx(null);

  void loadUserList() async {
    var list = await MSXWeb3AccountService.ins.getUserList();
    userList = list;
    if (userList.isNotEmpty) {
      selectedItem.value = userList.first;
    }
  }
}

class MSX_Web3NewAccountPageState
    extends MSXWalletBaseState<MSXWeb3NewAccountPage, MSXWeb3NewAccountPageController> {
  @override
  MSXWeb3NewAccountPageController createController() {
    return MSXWeb3NewAccountPageController();
  }

  @override
  void onReady() {
    int index = MSXWeb3AccountService.ins.getWalletNameIndex();
    index += 1;
    controller.textController
        .setInputValue("${context.l10n().wallet_fiat_account}${index}");
    controller.loadUserList();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().create_new_account,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXSecurityCenterInputWidget(
          controller: controller.textController,
          inputType: MSXSecurityCenterInputType.normal,
          isNeedCheckPassword: false,
          viewFinishWidget: false,
          inputFormatters: [
            LengthLimitingTextInputFormatter(35),
          ],
          onEnable: (enabled) {
            controller.enabled.value = enabled;
          },
          onChanged: (text) {
            controller.text.value = text;
          },
        ),
        Obx(() {
          controller.selectedItem.value;
          return Container(
            margin: const EdgeInsets.only(top: 20),
            padding: const EdgeInsets.only(left: 16.0, right: 16.0),
            height: 48,
            decoration: BoxDecoration(
              border: Border.all(
                width: 2,
                color: context.cvColors().bgSecond,
              ),
              color: context.cvColors().bgSecond,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n().mnemonic,
                    style: context
                        .font14()
                        .medium()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                ),
                SizedBox(
                  width: 12,
                ),
                Builder(builder: (context) {
                  if (controller.selectedItem.value != null) {
                    if (controller.userList.length > 1) {
                      return Row(
                        children: [
                          Text(
                            controller.selectedItem.value
                                    ?.displayName(context) ??
                                "${context.l10n().mnemonic}1",
                            style: context.font14().medium().copyWith(
                                color: context.cvColors().textSecond),
                          ),
                          SizedBox(width: 4),
                          context.walletDropDownImage()
                        ],
                      );
                    }
                    return Text(
                      controller.selectedItem.value?.displayName(context) ??
                          "${context.l10n().mnemonic}1",
                      style: context
                          .font14()
                          .medium()
                          .copyWith(color: context.cvColors().textSecond),
                    );
                  }
                  return Text(
                    "${context.l10n().mnemonic}1",
                    style: context
                        .font14()
                        .medium()
                        .copyWith(color: context.cvColors().textSecond),
                  );
                }),
              ],
            ),
          ).onTap(() {
            if (controller.userList.length > 1) {
              MSXCommonDialogWidget.show(
                  context: context,
                  child: MSXMnemonicListWidget(
                      confirmCallback: (u) {
                        controller.selectedItem.value = u;
                      },
                      list: controller.userList));
            }
          });
        }),
        SizedBox(
          height: 6,
        ),
        Text(
          context.l10n().mnemonic_generate_account,
          style:
              context.font12().copyWith(color: context.cvColors().textThird),
        ),
        Expanded(child: SizedBox()),
      ],
    ).intoPadding(
      padding: EdgeInsets.only(
          left: 20, right: 20, top: 16, bottom: Platform.isAndroid ? 16 : 0),
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() => MSXEditOneButtonWidget(
          btnTxt: context.l10n().futures_create,
          isEnable: controller.enabled.value,
          onClickCallback: () {
            if (controller.selectedItem.value != null) {
              createAccount(widget.pwd, controller.text.value).then((onValue) {
                context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
                Get.find<MSXWeb3AllAccountController>()
                    .getWalletList(isCreate: true);
                XCMToast.success(context.l10n().wallet_create_success);
              });
            } else {
              createWallet(widget.pwd, controller.text.value).then((success) {
                context.push(MSXWeb3WalletsRouters.web3WalletCreateMnemonic,
                    extra: {MSXWeb3WalletsRouters.PSW_KEY: widget.pwd});
                return;
              }).catchError((err) {
                XCMToast.error(context.l10n().error_psw);
              });
            }
          },
        ));
  }

  Future<bool> createWallet(String pwd, String? walletName) async {
    MSXLoading.show();
    try {
      controller.enabled.value = false;
      await MSXWeb3AccountService.ins.addUser(true, pwd, walletName: walletName);
      Get.find<MSXWalletHomeTabWalletController>().switchAccount(context);
      return true;
    } catch (e) {
      XCMToast.error("${e.toString()}");
      return false;
    } finally {
      MSXLoading.dismiss();
      controller.enabled.value = true;
    }
  }

  Future<bool> createAccount(String pwd, String? walletName) async {
    MSXLoading.show();
    try {
      controller.enabled.value = false;
      await MSXWeb3AccountService.ins.addAccount(
          pwd: pwd,
          user: controller.selectedItem.value!,
          walletName: walletName);
      Get.find<MSXWalletHomeTabWalletController>().switchAccount(context);
      MSXLoading.dismiss();
      return true;
    } catch (e) {
      XCMToast.error("${e.toString()}");
    } finally {
      controller.enabled.value = true;
    }
    return false;
  }

  @override
  void dispose() {
    super.dispose();
  }
}
