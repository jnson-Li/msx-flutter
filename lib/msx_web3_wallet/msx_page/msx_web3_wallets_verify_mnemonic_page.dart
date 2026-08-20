import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_container_controller.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_verify_mnemonic_controller.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_mnemonic_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_clipboard_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_focusable_text_field_container.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

///认证助记词
class MSXWeb3WalletsVerifyMnemonicPage extends StatefulWidget {
  MSXWeb3WalletsVerifyMnemonicPage({super.key, required this.mnemonicList,  this.isSetup = false, this.isVault = false, this.isBindPush = false});

  final List<MSXMnemonicEntity> mnemonicList;
  final bool isSetup;
  final bool? isVault;
  final bool isBindPush; // 从保险库绑定页Push来的

  @override
  State<MSXWeb3WalletsVerifyMnemonicPage> createState() => MSX_Web3WalletsVerifyMnemonicPageState();
}

class MSX_Web3WalletsVerifyMnemonicPageState
    extends MSXWalletBaseState<MSXWeb3WalletsVerifyMnemonicPage, MSXWeb3WalletsVerifyMnemonicController> {
  final MSXClipboardService _clipboardHelper = MSXClipboardService();

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar();
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().finish,
        onClickCallback: () {
          //方便调试，逻辑先住掉
          if (!controller.buttonEnable.value) {
            null;
          } else  {
            controller.verifyMnemonic(isVault: widget.isVault).then((value){
              if(value){
                // Get.find<MSXWeb3ContainerController>().checkWalletExists();
                if(MSXVaultAccountTool.ins.isBindPush == true){
                  MSXVaultAccountTool.ins.isBindPush = false;
                  context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
                  context.pop();
                  context.push(MSXWalletMainRouters.walletSpotSafetyWalletUnbindPagePath);
                }else {
                  Get.put(MSXWeb3ContainerController()).checkWalletExists();
                  context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
                }
                if(widget.isSetup){
                  XCMToast.success(context.l10n().setup_success);
                }else{
                  XCMToast.success(context.l10n().wallet_create_success);
                }

              }else {
                // XCMToast.error(context.l10n().input_error);
                XCMToast.error(context.l10n().error_mnemonic);
              }
            });

          }
        },
        isEnable: controller.buttonEnable.value,
      );
    });
    // _buildCompleteButton();
  }

  @override
  void onReady() {
    super.onReady();
    controller.mneList.clear();
    controller.mneList.addAll(widget.mnemonicList);
    controller.editList();
  }

  @override
  Widget buildBody(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            context.l10n().verify_mnemonic,
            style: context.boldNumber(),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n().verify_mnemonic_warn,
            style: context.color3Size12(),
          ),
          const SizedBox(height: 32),
          Obx(() {
            return GridView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: controller.mneList.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 4.2,
                ),
                itemBuilder: (context, index) {
                  if (controller.mneList[index].canEdit) {
                    return canEditWidget(index);
                  } else {
                    return canntEditWidget(index);
                  }
                });
          }),
        ]),
      ),
    );
  }

  Widget canntEditWidget(int index) {
    return Container(
      alignment: Alignment.center,
      padding: EdgeInsets.only(left: 16, right: 16, top: 5, bottom: 5),
      decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          border: Border.all(color: context.cvColors().divideSecondLine, width: 0.5),
          borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Text(
            "${controller.mneList[index].index}",
            style: context.font14().copyWith(color: context.cvColors().textThird,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(
            width: 8,
          ),
          Text(
            "|",
            style: context.font14().copyWith(fontSize: 12, color: context.cvColors().divideSecondLine),
          ),
          const SizedBox(
            width: 8,
          ),
          Text(
            controller.mneList[index].name,
            style: context.font14().copyWith(color: context.cvColors().textFirst,
                fontWeight: FontWeight.w700),
          )
        ],
      ),
    );
  }

  Widget canEditWidget(int index) {
    return Obx(() {
      return MSXFocusableTextFieldContainer(
        widgets: Row(
          children: [
            Text(
              "${controller.mneList[index].index}",
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(width: 8),
            Text(
              "|",
              style: context.font14().copyWith(
                    fontSize: 12,
                    color: context.cvColors().divideSecondLine,
                  ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        hasError: controller.errorVerifyList.contains(index),
        onChanged: (text) => controller.updateVerifyMap(index, text),
      );
    });
  }

  @override
  void onClose() {
    _clipboardHelper.dispose();
  }

  @override
  MSXWeb3WalletsVerifyMnemonicController createController() {
    return MSXWeb3WalletsVerifyMnemonicController();
  }
}


//原先的输入框的那部分
//        Container(
//         alignment: Alignment.center,
//         height: 44,
//         padding: EdgeInsets.only(left: 16, right: 16),
//         decoration: BoxDecoration(
//             border: Border.all(
//                 color: controller.errorVerifyList.contains(index)
//                     ? context.cvColors().red
//                     : context.cvColors().divideSecondLine,
//                 width: controller.errorVerifyList.contains(index) ? 2 : 0.5),
//             borderRadius: BorderRadius.circular(8)),
//         child: Row(
//           children: [
//             Text(
//               "${controller.mneList[index].index}",
//               style: context.font14().copyWith(color: context.cvColors().textThird,
//                   fontWeight: FontWeight.w500),
//             ),
//             const SizedBox(
//               width: 8,
//             ),
//             Text(
//               "|",
//               style: context.font14().copyWith(fontSize: 12, color: context.cvColors().divideSecondLine),
//             ),
//             const SizedBox(
//               width: 8,
//             ),
//             Expanded(
//                 child: TextField(
//               style: context.font14().copyWith(color: context.cvColors().textFirst,
//                   fontWeight:FontWeight.w700),
//               decoration: InputDecoration(
//                 hintText: '',
//                 border: InputBorder.none,
//                 enabledBorder: InputBorder.none,
//                 focusedBorder: InputBorder.none,
//                 disabledBorder: InputBorder.none,
//                 filled: false,
//                 contentPadding: EdgeInsets.zero,
//                 isDense: true,
//               ),
//               onChanged: (text) => controller.updateVerifyMap(index, text),
//             ))
//           ],
//         ),
//       );