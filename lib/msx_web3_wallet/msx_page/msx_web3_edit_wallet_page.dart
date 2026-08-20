import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_user_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_edit_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_container_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_custom_input_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_input_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_one_img_roww_btn_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';

class MSXWeb3EditWalletPage extends StatefulWidget {
  const MSXWeb3EditWalletPage({super.key, required this.walletEntity});

  final WalletEntity walletEntity;

  @override
  State<MSXWeb3EditWalletPage> createState() => MSX_Web3EditWalletPageState();
}

class MSX_Web3EditWalletPageState
    extends MSXWalletBaseState<MSXWeb3EditWalletPage, MSXWeb3EditWalletController> {
  @override
  void onInit() {
    controller.getWalletInfo(widget.walletEntity);
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().edit_wallets,
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return MSXEditOneButtonWidget(
      btnTxt: context.l10n().delete_wallet,
      onClickCallback: () {
        showDeleteProcess();
      },
      isEnable: true,
      btnTextColor: context.cvColors().white,
      btnBgColor: context.cvColors().textError,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Obx(() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    _showInputDialog();
                  },
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text:
                              "${controller.walletInfo.value.displayName(context)}",
                          style: context
                              .font16()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                        WidgetSpan(child: SizedBox(width: 16)),
                        WidgetSpan(
                          child: SvgPicture.asset(
                            width: 20,
                            height: 20,
                            MsximageAsset.assetSvgMsxWalletsWab3Backups,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcIn),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(
                  height: 22,
                ),
                Divider(
                  height: 1,
                  color: context.cvColors().borderGutter,
                ),
                const SizedBox(
                  height: 16,
                ),
                item(context.l10n().wallet_address, callback: () {
                  context.push(MSXWeb3WalletsRouters.WEB3_MY_WALLET_ADDRESS,
                      extra: {
                        MSXWeb3WalletsRouters.WALLET_INFO: widget.walletEntity
                      });
                }),
                Visibility(
                    visible: controller.visMnem.value,
                    child: item(context.l10n().mnemonic,
                        txt2: controller.userInfo.value?.displayName(context),
                        callback: () {
                      toNext(context, isPrivate: false);
                    })),
                Visibility(
                    visible: controller.visPrivate.value,
                    child: item(context.l10n().private_key, callback: () {
                      toNext(context, isPrivate: true);
                    })),
              ],
            )),
      ),
    );
  }

  void _showInputDialog() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCustomInputWidget(
          confirmCallback: (input) {
            controller.updateWalletName(input).then((result) {
              if (result) {
                Get.find<MSXWalletHomeTabWalletController>()
                    .getWalletName(context);
                XCMToast.success(context.l10n().reset_success);
                context.pop();
              } else {
                XCMToast.error(context.l10n().reset_fail);
              }
            });
          },
          title: context.l10n().reset_wallet_name,
          initTextfieldTxt: controller.walletInfo.value.displayName(context),
        ));
  }

  void toNext(BuildContext context, {required bool isPrivate}) {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      if (isPrivate) {
        context.push(MSXWeb3WalletsRouters.WEB3_SHOW_PRIVATE_KEY, extra: {
          MSXWeb3WalletsRouters.PSW_KEY: psw,
          MSXWeb3WalletsRouters.WALLET_INFO: widget.walletEntity
        });
      } else {
        MSXWeb3AccountService.ins
            .getMnemonic(pwd: psw, userId: widget.walletEntity.userId)
            .then((mn) {
          if (mn.isNotEmpty) {
            MSXCommonDialogWidget.show(
                    context: context,
                    child: MSXPrivateKeyDialogWidget(
                        type: MSXPrivateKeyDialogWidgetType.showMnemonic))
                .then((value) {
              if (value == true) {
                context.push(MSXWeb3WalletsRouters.web3WalletViewMnemonic, extra: {
                  MSXWeb3WalletsRouters.PSW_KEY: psw,
                  MSXWeb3WalletsRouters.IS_TO_BACKUPS: false,
                  MSXWeb3WalletsRouters.ONLY_VIEW_MNEMONIC: true,
                  MSXWeb3WalletsRouters.ONLY_VIEW_MNEMONIC_DETAIL: mn,
                  MSXWeb3WalletsRouters.IS_VAULT: false,
                });
              }
            });
          } else {
            XCMToast.error('error');
          }
        }).catchError((err) {
          XCMToast.error(context.l10n().error_psw);
        });
      }
    });
  }

  Widget item(String txt,
      {String? txt2, bool visView = true, required Function() callback}) {
    return InkWell(
      onTap: callback,
      child: Container(
          height: 64,
          child: Row(
            children: [
              Text(
                txt,
                style:
                    context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
              ),
              const Spacer(),
              Visibility(
                  visible: txt2 != null,
                  child: Text(
                    txt2 ?? "",
                    style: context.font14().copyWith(
                        color: context.cvColors().textThird,
                        fontWeight: MSXFontWeightXT.medium),
                  )),
              const SizedBox(
                width: 5,
              ),
              SvgPicture.asset(
                width: 12,
                height: 12,
                MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,
              ),
            ],
          )),
    );
  }

  void showDeleteProcess() {
    showCommonSelfWidgetDialog(
        context,
        MSXOneImageRowBtnWidget(
          title: context.l10n().confirm_delete_wallet,
          content: context.l10n().delete_wallet_warn,
          rightClickCallback: () async {
            context.pop();
            showPswDialog();
          },
          leftClickCallback: () {
            context.pop(context);
          },
          imgPath: MsximageAsset.assetSvgMsxWeb3DeleteWalletWarn,
          rightColor: context.cvColors().bgInversePrimary,
          rightTxt: context.l10n().jc_delete,
        ));
  }

  void showPswDialog() {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      confirmToDeleteWallet();
    });
  }

  ///确认删除钱包
  void confirmToDeleteWallet() async {
    try {
      MSXLoading.show();

      var deleteResult = await controller.deleteWallet(widget.walletEntity);

      if (deleteResult) {
        MSXWeb3AccountService.ins.setWallet(null);
        Get.find<MSXWeb3ContainerController>().checkWalletExists().then((value) async {
          if (value) {
            Get.find<MSXWalletHomeTabWalletController>().getWalletName(context);
            await Get.find<MSXWalletHomeTabWalletController>().fixChainInfoList();
            Get.find<MSXWalletHomeTabWalletController>().getInitData(context);
          }
          XCMToast.success(context.l10n().delete_success);
          context.pop(context);
          context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
        });
      } else {
        XCMToast.error(context.l10n().delete_error);
      }
    } catch (e) {
      XCMToast.error(context.l10n().delete_error);
    } finally {
      MSXLoading.dismiss();
    }
  }

  @override
  MSXWeb3EditWalletController createController() {
    return MSXWeb3EditWalletController();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
