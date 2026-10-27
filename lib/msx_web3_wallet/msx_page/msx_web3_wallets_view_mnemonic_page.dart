import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_view_mnemonic_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

class MSXWeb3WalletsViewMnemonicPage extends StatefulWidget {
  const MSXWeb3WalletsViewMnemonicPage(
      {super.key,
      required this.psw,
      this.isToBackUp,
      this.isVault,
      this.onlyView,
      this.mnemonicDetail});

  final String psw;

  final bool? isToBackUp;
  final bool? isVault;
  final bool? onlyView;
  final String? mnemonicDetail;
  @override
  State<MSXWeb3WalletsViewMnemonicPage> createState() =>
      MSX_Web3WalletsViewMnemonicPageState();
}

class MSX_Web3WalletsViewMnemonicPageState extends MSXWalletBaseState<
    MSXWeb3WalletsViewMnemonicPage, MSXWeb3WalletsViewMnemonicController> {
  // final MSXClipboardService _clipboardHelper = MSXClipboardService();

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return const MSXJCAppBar();
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    // return _buildCompleteButton();
    return Obx(() => MSXEditOneButtonWidget(
          btnTxt: isViewMnemonic()
              ? context.l10n().finish
              : context.l10n().continue_txt,
          onClickCallback: () {
            if (controller.mnemonicList.isNotEmpty) {
              if (isViewMnemonic()) {
                context.pop(context);
              } else {
                context
                    .push(MSXWeb3WalletsRouters.web3WalletVerifyMnemonic, extra: {
                  MSXWeb3WalletsRouters.MNEMONIC_BEAN: controller.mnemonicList,
                  MSXWeb3WalletsRouters.IS_TO_BACKUPS: widget.isToBackUp,
                  MSXWeb3WalletsRouters.IS_VAULT: widget.isVault, //  todo是否来自保险库
                });
              }
            }
          },
          isEnable: controller.mnemonicList.isNotEmpty,
        ));
  }

  @override
  void onReady() {
    if (widget.onlyView == null || widget.onlyView == false) {
      controller.createMnemonic(context, widget.psw);
    } else {
      if (controller.getMnemonic(widget.mnemonicDetail)) {
      } else {
        Future.delayed(Duration.zero, () {
          setState(() {
            XCMToast.error("error mnemonic");
          });
          // context.pop();
        });
      }
    }
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() {
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              isViewMnemonic()
                  ? context.l10n().view_mnemonic
                  : context.l10n().setups_mnemonic,
              style: context.boldNumber(),
            ),
            const SizedBox(height: 8),
            Text(
              isViewMnemonic()
                  ? context.l10n().view_mnemonic_warn
                  : context.l10n().setups_mnemonic_warn,
              style: context.color3Size12(),
            ),
            const SizedBox(height: 32),
            GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.mnemonicList.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 4.2,
                ),
                itemBuilder: (context, index) {
                  return MSXItem(index);
                }),
            const SizedBox(height: 24),
            Row(
              children: [
                const Spacer(),
                InkWell(
                  onTap: () {
                    controller.onTapCopy(context);
                  },
                  child: Visibility(
                      visible: controller.mnemonicList.isNotEmpty,
                      child: Container(
                        height: 28,
                        padding: const EdgeInsets.only(left: 12, right: 12),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                                color: context.cvColors().borderStrong)),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              width: 14,
                              height: 14,
                              context.asset(MsximageAsset.assetSvgMsxWeb3Copy,
                                  noDark: true),
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().iconFillColor,
                                  BlendMode.srcATop),
                            ),
                            const SizedBox(
                              width: 4,
                            ),
                            Text(
                              context.l10n().jc_copy,
                              style: context.font12().copyWith(
                                  color: context.cvColors().textFirst),
                            ),
                          ],
                        ),
                      )),
                ),
              ],
            )
          ]),
        ),
      );
    });
  }

  Widget MSXItem(index) {
    return InkWell(
      onTap: () {
        // controller.mnemonicList[index].isSelect = !controller.mnemonicList[index].isSelect;
        // setState((){});
      },
      child: Container(
        height: 44,
        alignment: Alignment.center,
        padding: const EdgeInsets.only(
          left: 16,
          right: 16,
        ),
        decoration: BoxDecoration(
            color: controller.mnemonicList[index].isSelect
                ? context.cvColors().bgInput
                : null,
            border: Border.all(
                color: controller.mnemonicList[index].isSelect
                    ? context.cvColors().bgInput
                    : context.cvColors().borderStrong,
                width: 1),
            borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            Text(
              "${controller.mnemonicList[index].index}",
              style: context.font14().copyWith(
                  color: context.cvColors().textThird,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(
              width: 8,
            ),
            Text(
              "|",
              style: context.font14().copyWith(
                  fontSize: 12, color: context.cvColors().borderStrong),
            ),
            const SizedBox(
              width: 8,
            ),
            Text(
              controller.mnemonicList[index].name,
              style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w700),
            )
          ],
        ),
      ),
    );
  }

  bool isViewMnemonic() {
    return widget.onlyView == true;
  }

  Widget _buildCompleteButton() {
    return Obx(() {
      return InkWell(
        onTap: () {
          if (controller.mnemonicList.isNotEmpty) {
            // if (widget.isToBackUp==true) {
            //   MSXWeb3AccountService.ins.setIsBackUp(isBackup: true);
            //   context.pop();
            // } else {
            context.push(MSXWeb3WalletsRouters.web3WalletVerifyMnemonic, extra: {
              MSXWeb3WalletsRouters.MNEMONIC_BEAN: controller.mnemonicList,
              MSXWeb3WalletsRouters.IS_TO_BACKUPS: widget.isToBackUp,
              MSXWeb3WalletsRouters.IS_VAULT: widget.isVault,
            });
            // }

            //todo 这里是否需要判断备份过了，然后走不通流程，还是统一走再验证一次助记词流程
            // MSXWeb3AccountService.ins.isBackUp().then((value){
            //   if(value){
            //     context.pop();
            //   }else{
            //     context.push(MSXWeb3WalletsRouters.web3WalletVerifyMnemonic, extra: {
            //       MSXWeb3WalletsRouters.MNEMONIC_BEAN: controller.mnemonicList,
            //       MSXWeb3WalletsRouters.IS_TO_BACKUPS:widget.isToBackUp
            //     });
            //   }
            // });
          }
        },
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          alignment: Alignment.center,
          height: 48,
          decoration: BoxDecoration(
              color: controller.mnemonicList.isEmpty
                  ? context.cvColors().buttonDisabledColor
                  : context.cvColors().main,
              borderRadius: BorderRadius.circular(24)),
          child: Text(context.l10n().continue_txt,
              style: context.h2().copyWith(
                  fontWeight: MSXFontWeightXT.medium,
                  color: context.cvColors().textWhite)),
        ),
      );
    });
  }

  @override
  void onClose() {
    // _clipboardHelper.dispose();
  }

  @override
  createController() {
    return MSXWeb3WalletsViewMnemonicController();
  }
}
