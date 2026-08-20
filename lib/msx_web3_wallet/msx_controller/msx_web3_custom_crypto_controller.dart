import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';
import 'package:on_chain/on_chain.dart';

import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3CustomCryptoController extends MSXBaseController {
  TextEditingController textFieldController = TextEditingController();
  RxBool canNext = false.obs;
  Rx<TokenEntity?> rxTokenInfo = Rx<TokenEntity?>(null);
  RxString rxDecimal = "".obs;
  RxString address = "".obs;
  RxString errorMsg = "".obs;
  RxString symbol = "".obs;
  Rx<ChainInfo?> chainInfo = Rx<ChainInfo?>(null);
  RxList<ChainInfo> chainList = RxList();

  loadData() {
    chainList.value = MSXChainService.ins.allChainInfo;
    MSXWalletHomeTabWalletController vc =
        Get.find<MSXWalletHomeTabWalletController>();
    chainInfo.value = vc.selectChainInfo.value;
  }

  bool checkBtnEnable(BuildContext context, String value, {MSXChainType chainType = MSXChainType.evm}) {
    errorMsg.value = "";
    switch (chainType) {
      case MSXChainType.evm:
       {
         if (!isValidEthereumAddress(value.toLowerCase())) {
           errorMsg.value = context.l10n().invalid_contract_address; // "地址错误"
           symbol.value = "";
           rxDecimal.value = "";
           canNext.value = false;
           return false;
         }
         address.value = value.toLowerCase();
         return true;
       }
      case MSXChainType.sol:
        if (!validateSolanaAddress(value)) {
          errorMsg.value = context.l10n().invalid_contract_address; // "地址错误"
          symbol.value = "";
          rxDecimal.value = "";
          canNext.value = false;
          return false;
        }
        address.value = value;
        return true;
      case MSXChainType.tron:
        if (!validateTronAddress(value)) {
          errorMsg.value = context.l10n().invalid_contract_address; // "地址错误"
          symbol.value = "";
          rxDecimal.value = "";
          canNext.value = false;
          return false;
        }
        address.value = value;
        return true;
    }
  }

  void getTokenInfo2(BuildContext context, ChainInfo chainInfo,
      {String newSymbolName = ""}) async {
    canNext.value = false;
    if (address.value.isEmpty) {
      return;
    }
    MSXLoading.show();
    try {
      var userId = await MSXWeb3AccountService.ins.getUserId();
      var tokenInfo = {};
      switch (chainInfo.chainType) {
        case MSXChainType.evm:
          tokenInfo = await MSXOnChainEvm().getERC20Info(chainInfo.chain, address.value);
          break;
        case MSXChainType.sol:
          var res = await MSXWeb3WalletRepository().getTokenMetaData(chainId: gSolanaChainInfo.chainId, address: address.value);
          tokenInfo = {"symbol":res?.symbol,"decimals":res?.decimals.toString()};
          break;
        case MSXChainType.tron:
          WalletEntity wallet = await MSXWeb3AccountService.ins.getWallet();
          tokenInfo = await MSXOnChainTron().getContractInfoV2(wallet.tronAddress, address.value);
          break;
      }
      int account = await MSXWeb3AccountService.ins.getAccount();
      var symbol = tokenInfo["symbol"] as String?;
      var decimal = tokenInfo["decimals"] as String?;
      if (symbol?.isNotEmpty == true && decimal?.isNotEmpty == true) {
        rxTokenInfo.value = TokenEntity(
            chain: chainInfo.chain,
            address: address.value,
            userId: userId,
            symbol: symbol!,
            name: symbol,
            account: account,
            decimal: decimal!);
        if (newSymbolName.isEmpty) {
          this.symbol.value = symbol;
        } else {
          this.symbol.value = newSymbolName;
        }

        rxDecimal.value = decimal ?? "";
        errorMsg.value = "";
        canNext.value = true;
      }
    } catch (e) {
      if (e is SolidityAbiException) {
        errorMsg.value = context.l10n().invalid_contract_address;
      } else {
        XCMToast.error(context.l10n().http_server_error_toast);
      }
      symbol.value = "";
      rxDecimal.value = "";
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future<bool> addCoin(BuildContext context) async {
    MSXLoading.show();
    var success = false;
    try {
      if (rxTokenInfo.value != null) {
        if (symbol.value.isNotEmpty) {
          rxTokenInfo.value?.symbol = symbol.value;
        }

        var userAddress = await MSXWeb3AccountService.ins.getAddress();
        var chainId = chainInfo.value?.chainId ?? 1;
        var contractAddress = rxTokenInfo.value?.address;
        if (contractAddress == null) {
          success = false;
          return success;
        }

        //校验币种列表里面是否已经添加了
        // for (var item in allTokenList) {
        //   if (item.tokenAddress == rxTokenInfo.value!.address) {
        //     errorMsg.value = context.l10n().coin_had_add;
        //     return success;
        //   }
        // }

        success = await MSXWeb3WalletRepository().tokenManagement(
            userAddress: userAddress,
            chainId: chainId,
            type: 1,
            contractAddress: contractAddress);
        success = true;
      }
    } catch (e) {
    } finally {
      MSXLoading.dismiss();
    }

    return success;
  }
}
