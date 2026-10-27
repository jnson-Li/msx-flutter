import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_mnemonic_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_clipboard_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';

import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3WalletsViewMnemonicController extends MSXBaseController {
  final isPasswordValid = true.obs;
  RxList<MSXMnemonicEntity> mnemonicList = <MSXMnemonicEntity>[].obs;

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> createMnemonic(BuildContext context, String psw) async {
    mnemonicList.clear();

    MSXLoading.show();
    try {
      var mnemonicStr = await MSXWeb3AccountService.ins.getMnemonic(pwd: psw);

      var list = mnemonicStr.split(" ");
      if (list.isNotEmpty) {
        for (int i = 0; i < list.length; i++) {
          MSXMnemonicEntity bean;
          if (i < 9) {
            bean = MSXMnemonicEntity(
                index: "0${i + 1}", name: list[i], isSelect: true);
          } else {
            bean = MSXMnemonicEntity(
                index: "${i + 1}", name: list[i], isSelect: true);
          }
          mnemonicList.add(bean);
        }
      }
    } catch (e) {
      XCMToast.error(context.l10n().error_psw);
    } finally {
      MSXLoading.dismiss();
    }
  }

  bool getMnemonic(String? mnemonic) {
    mnemonicList.clear();
    MSXLoading.show();
    try {
      if (mnemonic != null && mnemonic.isNotEmpty) {
        var list = mnemonic.split(" ");
        if (list.isNotEmpty) {
          for (int i = 0; i < list.length; i++) {
            MSXMnemonicEntity bean;
            if (i < 9) {
              bean = MSXMnemonicEntity(
                  index: "0${i + 1}", name: list[i], isSelect: true);
            } else {
              bean = MSXMnemonicEntity(
                  index: "${i + 1}", name: list[i], isSelect: true);
            }
            mnemonicList.add(bean);
          }
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      MSXLoading.dismiss();
    }
  }

  onTapCopy(BuildContext context) {
    MSXCommonDialogWidget.show(
            context: context,
            child: const MSXPrivateKeyDialogWidget(
                type: MSXPrivateKeyDialogWidgetType.copyMnemonic))
        .then((value) {
      if (value == true) {
        MSXClipboardService()
            .copyMnemoniceNameAutoClear(context, mnemonicList, seconds: 30);
      }
    });
  }
}
