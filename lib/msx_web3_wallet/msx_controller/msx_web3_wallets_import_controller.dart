import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_import_private_key_by_chain_widget.dart';
import 'package:get/get.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3WalletsImportController extends MSXBaseController {
  final isPasswordValid = false.obs;
  final inputTxt = "".obs;
  final psw = "".obs;
  final importByMnemonic = false.obs;
  final showClean = false.obs;
  final errorMsg = "".obs;
  final BuildContext context;
  final bool isVault;
  Rx<MSXImportChainType> importType = MSXImportChainType.evm.obs;

  TextEditingController controller = TextEditingController();

  MSXWeb3WalletsImportController({required this.context, this.isVault = false}) {
    controller.addListener(() {
      inputTxt.value = controller.text.trim();
      showClean.value = controller.text.isNotEmpty;
      errorMsg.value = "";
      if (controller.text.isNotEmpty) {
        checkPasswordValid();
      }
    });
  }

  Future<bool> checkPasswordValid() async {
    importByMnemonic.value = inputTxt.value.split(" ").length >= 12;
    isPasswordValid.value = false;
    if (importByMnemonic.value) {
      if (!validateMnemonic(inputTxt.value)) {
        errorMsg.value = context.l10n().web3_import_error_mn_prikey;
      } else {
        isPasswordValid.value = await checkWalletRepeat(isMnemonic: importByMnemonic.value, value: inputTxt.value);
      }
    } else {
      if (!isValidatePrivateKey(inputTxt.value)) {
        errorMsg.value = context.l10n().web3_import_error_mn_prikey;
      } else {
        isPasswordValid.value = await checkWalletRepeat(isMnemonic: importByMnemonic.value, value: inputTxt.value);
      }
    }
    return isPasswordValid.value;
  }

  Future<bool> checkWalletRepeat({required bool isMnemonic, required String value, String type = "all"}) async {
    if (isMnemonic) {
      WalletEntity? walletData1;
      WalletEntity? walletData2;
      WalletEntity? walletData3;
      var wallet1 = await WalletCoreApi().importWalletByMnemonic('evm', value);
      var wallet2 = await WalletCoreApi().importWalletByMnemonic('solana', value);
      var wallet3 = await WalletCoreApi().importWalletByMnemonic('tron', value);
      walletData1 = await MSXDao.ins.wallet.getWalletsByAddress(wallet1.address.toLowerCase());
      walletData2 = await MSXDao.ins.wallet.getSolWalletsByAddress(wallet2.address);
      walletData3 = await MSXDao.ins.wallet.getTronWalletsByAddress(wallet3.address);
      if (walletData1 != null || walletData2 != null || walletData3 != null) {
        errorMsg.value = context.l10n().web3_import_error_address_repeat;
        return false;
      }
    } else {
      WalletEntity? walletData;
      //这里需要判断私钥格式
      Wallet? wallet;
      if (isValidateSolPrivateKey(value)) {
        wallet = await WalletCoreApi().importWalletByPrivateKey("solana", value);
        walletData = await MSXDao.ins.wallet.getSolWalletsByAddress(wallet.address);
        if (walletData != null) {
          errorMsg.value = context.l10n().web3_import_error_address_repeat;
          return false;
        }
      }
      if (isVault) {
        if (isValidateEvmPrivateKey(value.trim()) || isValidateTronPrivateKey(value.trim())) {
          wallet = await WalletCoreApi().importWalletByPrivateKey("evm", value);
          walletData = await MSXDao.ins.wallet.getWalletsByAddress(wallet.address.toLowerCase());
          if (walletData != null) {
            errorMsg.value = context.l10n().web3_import_error_address_repeat;
            return false;
          }
        }
      }
    }
    return true;
  }

  Future<bool> _importWallet({MSXChainType importType = MSXChainType.evm}) async {
    MSXLoading.show();
    try {
      var result;
      if (importByMnemonic.value) {
        result = await MSXWeb3AccountService.ins.addUser(false, psw.value, mnemonic: inputTxt.value.trim(), isVault: isVault, importType: importType);
      } else {
        result = await MSXWeb3AccountService.ins.addUser(false, psw.value, privateKey: inputTxt.value.trim(), isVault: isVault, importType: importType);
      }
      if (result) {
        if (Get.isRegistered<MSXWalletHomeTabWalletController>()) {
          Get.find<MSXWalletHomeTabWalletController>().switchAccount(context);
          //这里备份成功不成功没事，调一下这个方法就好，后面没有备份可以再备份
        }
        await MSXWeb3AccountService.ins.setIsBackUp(isBackup: true, isVault: isVault);
      }
      return result;
    } catch (e) {
      return false;
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future<bool?> importWallet() async {
    if (!importByMnemonic.value) {
      //sol直接进入导入流程
      if (isValidateSolPrivateKey(inputTxt.value.trim())) {
        return _importWallet(importType:  MSXChainType.sol);
      }
      //evm tron由于私钥格式一样需要用户选择一下
      if (isValidateEvmPrivateKey(inputTxt.value.trim()) || isValidateTronPrivateKey(inputTxt.value.trim())) {
        if (isVault == true) {
          return _importWallet(importType:  MSXChainType.evm);
        }else {
          return showImportPriKeyByChainWidget(context).then((importType) {
            if (importType == MSXImportChainType.evm) {
              return _importWallet(
                  importType: MSXChainType.evm);
            } else if (importType == MSXImportChainType.tron) {
              return _importWallet(
                  importType: MSXChainType.tron);
            }
            return null;
          });
        }
      }
    }
    return _importWallet();
  }

  /// 扫码
  void onScan() {
    //QrScan.scanBarcode()
    context.push(MSXRouterManifest.scanQrPage).then((value) {
      if (value is String) {
        inputTxt.value = value;
        controller.text = value;
      }
    }).onError((error, stackTrace) {});
  }

  void delete() {
    inputTxt.value = "";
    controller.text = "";
  }
}
