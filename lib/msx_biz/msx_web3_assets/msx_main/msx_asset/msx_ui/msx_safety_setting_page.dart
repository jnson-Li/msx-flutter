import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_home_asset_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_setting_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_enable_vault_dialog_widget.dart';

class MSXSafetySettingPage extends StatefulWidget {


  const MSXSafetySettingPage({super.key, this.bindSafety, this.startSafety});

  final bool? bindSafety;
  final bool? startSafety;

  @override
  State<MSXSafetySettingPage> createState() => MSX_SafetySettingPageState();
}

class MSX_SafetySettingPageState
    extends MSXWalletBaseState<MSXSafetySettingPage, MSXSafetySettingController> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().setting,
    );
  }



  @override
  void onReady(){
    if (widget.bindSafety != null && widget.startSafety != null) {
      controller.getResult.value = true;
      controller.startValut.value = widget.startSafety!;
      controller.bindValut.value = widget.bindSafety!;
    } else {
      controller.getSafetyStatus(context);
    }
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Obx((){
        return Visibility(
            visible: controller.getResult.value,
            child: Column(
              children: [
                Obx(() {
                  return Visibility(
                      visible: controller.bindValut.value,
                      child: items(
                          txt: context.l10n().safety_wallet_stop_vault_tip,
                          switchBtn: MSXJCSwitch(
                            onToggle: (isOpen) {
                              if (isOpen) {
                                showCustomDialogWithContent(
                                    title: context.l10n().safety_wallet_confirm_disable,
                                    content:
                                    context.l10n().safety_wallet_disable_vault_tip,
                                    content2:
                                    context.l10n().safety_wallet_vault_restart_tip,
                                    confirmCLick: () async{
                                      //停用资产库
                                      var value =  await controller.toStopSafety();
                                      if(value!=null){
                                        if(value){
                                          XCMToast.success(context.l10n().safety_wallet_stop_success);
                                          controller.getSafetyStatus(context);
                                          Get.find<MSXSafetyHomeAssetController>().getSafetyStatus();
                                        }else{
                                          XCMToast.error(context.l10n().safety_wallet_stop_fail);
                                        }
                                      }else{
                                        XCMToast.error(context.l10n().network_error_and_retry);
                                      }
                                    });
                              } else {
                                _toEnableVault();
                              }
                            },
                            value: !controller.startValut.value,
                          ))
                  )
                  ;
                }),
                Obx(() {
                  return
                    items(
                        txt: context.l10n().safety_wallet_unbind_vault,
                        switchBtn: MSXJCSwitch(
                          onToggle: (isOpen) {
                            if (isOpen) {
                              showCustomDialogWithContent(
                                  title: context.l10n().safety_wallet_confirm_unlink,
                                  content:
                                  context.l10n().safety_wallet_confirm_unbind_vault_tip,
                                  confirmCLick: () {
                                    controller.unbindSafety().then((value){

                                      if(value!=null){
                                        if(value){
                                          XCMToast.success(context.l10n().unbind_success);

                                          context.popUntil(MSXWalletMainRouters
                                              .walletSpotSafetyWalletUnbindPagePath);
                                          context.push(MSXWalletMainRouters
                                              .walletSpotSafetyWalletUnbindPagePath);
                                        }else{
                                          XCMToast.error(context.l10n().safety_wallet_unbind_fail);
                                        }
                                      }else{
                                        XCMToast.error(context.l10n().network_error_and_retry);
                                      }

                                    });
                                  });
                            }else{
                              XCMToast.error(context.l10n().network_error_and_retry);
                            }
                          },
                          value: !controller.bindValut.value,
                        ));
                }),
              ],
            )
        );
      })
      ,
    );
  }

  Widget items({required String txt, required Widget switchBtn}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Text(
            txt,
            style: context.cvColors().textFirst.s16W400,
          ),
          const Spacer(),
          switchBtn,
        ],
      ),
    );
  }

  void showCustomDialogWithContent({
    required String title,
    required String content,
    String? content2,
    required VoidCallback confirmCLick,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8))),
          backgroundColor: context.cvColors().bgFirst,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.cvColors().textFirst.s16W500,
                ),
                const SizedBox(height: 8),
                Text(
                  content,
                  style: context.cvColors().textFirst.s14W400,
                ),
                content2 == null
                    ? const SizedBox()
                    : Container(
                        margin: const EdgeInsets.only(top: 8),
                        child: Text(
                          content2,
                          style: context.cvColors().textFirst.s14W500,
                        ),
                      ),
                const SizedBox(height: 24),
                MSXRowTwoButtonWidget2(
                    btnHeight: 40,
                    leftClick: () {
                      context.pop(context);
                    },
                    rightTxt: context.l10n().confirm,
                    rightClick: () {
                      context.pop(context);
                      confirmCLick.call();
                    })
              ],
            ),
          ),
        );
      },
    );
  }

  _toEnableVault() async {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXEnableVaultDialog(
          confirmCallback: () async{
            try{
              var value = await  controller.toStartSafety();
              if(value!=null){
                if(value){
                  XCMToast.success(context.l10n().safety_wallet_start_success);
                  controller.getSafetyStatus(context);
                  Get.find<MSXSafetyHomeAssetController>().getSafetyStatus();
                }else{
                  XCMToast.error(context.l10n().start_fail);
                }
              }else{
                XCMToast.error(context.l10n().network_error_and_retry);
              }

            }catch(e){

            }

          },
        ));
  }

  @override
  MSXSafetySettingController createController() {
    return MSXSafetySettingController();
  }
}
