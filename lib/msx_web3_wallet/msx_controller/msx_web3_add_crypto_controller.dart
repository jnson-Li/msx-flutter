import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_future_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:get/get.dart';

extension MSXTokenModelExt on CommonTokenModel {
  TokenModel toTokenModel() {
    return TokenModel(
        tokenAddress: tokenAddress,
        symbol: symbol,
        tokenName: tokenName,
        tokenBalance: "0",
        tokenOriginBalance: "0",
        tokenDecimal: tokenDecimal);
  }
}

class MSXWeb3AddCryptoController extends MSXBaseController {
  RxString keyword = "".obs;
  RxInt selectedChainId = RxInt(-1);
  MSXWeb3WalletRepository _repository = MSXWeb3WalletRepository();

  RxList<CommonTokenModel> searchAddedTokenList = RxList();
  RxList<CommonTokenModel> searchTokenList = RxList();

  MSXWeb3AddCryptoController() {}

  String? getAddressByChainId(int chainId, WalletEntity wallet) {
    ChainInfo? info = MSXChainService().findChainInfoById(chainId: chainId);
    if (info != null) {
      switch (info.chainType) {
        case MSXChainType.evm:
          return wallet.address;
        case MSXChainType.sol:
          return wallet.solAddress;
        case MSXChainType.tron:
          return wallet.tronAddress;
      }
    }
    return null;
  }

  searchToken(String keywords) async {
    searchTokenList.value = [];
    searchAddedTokenList.value = [];

    WalletEntity wallet =  await MSXWeb3AccountService.ins.getWallet();
    List<Map<String, dynamic>> addresses = [];
    if (selectedChainId.value == -1) {
      List<ChainInfo> allChains = List.from(MSXChainService.ins.allChainInfo);
      List<ChainInfo> evmChains = List.from(MSXChainService.ins.allChainInfo);
      evmChains.removeWhere((e) => e.isSol || e.isTron);
      List<int> chainIds = evmChains.map((e) => e.chainId).toList();
      if (evmChains.isNotEmpty && wallet.address.isNotEmpty) {
        addresses.add({"chainIds":chainIds,"address":wallet.address});
      }
      if (allChains.firstWhereOrNull((e) => e.isSol) != null) {
        if (wallet.solAddress.isNotEmpty) {
          addresses.add({"chainIds":[gSolanaChainInfo.chainId],"address":wallet.solAddress});
        }
      }
      if (allChains.firstWhereOrNull((e) => e.isTron) != null) {
        if (wallet.tronAddress.isNotEmpty) {
          addresses.add({"chainIds":[gTronChainInfo.chainId],"address":wallet.tronAddress});
        }
      }
    } else {
      var address = getAddressByChainId(selectedChainId.value, wallet);
      if (address?.isNotEmpty == true) {
        addresses.add({"chainIds":[selectedChainId.value],"address":address});
      }
    }

    if (addresses.isNotEmpty ) {
      var data = await _repository
          .tokenSearch(keyword: keywords, addresses: addresses)
          .atomicScope(flag: () => Future.value(keyword.value));
      var list = data["noAdded"];
      var addList = data["added"];
      searchTokenList.value = list ?? [];
      searchAddedTokenList.value = addList ?? [];
    }
  }

  Future<bool> onRemove(CommonTokenModel model, ChainInfo? chainInfo) async {
    var userAddress = await MSXWeb3AccountService.ins.getAddress();
    var chainId = chainInfo?.chainId ?? 1;
    var contractAddress = model.tokenAddress;
    bool success = await _repository.tokenManagement(
        userAddress: userAddress, chainId: chainId, type: 0, contractAddress: contractAddress);
    if (success) {
      if (!searchTokenList.contains(model)) {
        searchTokenList.add(model);
        searchAddedTokenList.removeWhere((e) => e.tokenAddress.toLowerCase() == contractAddress.toLowerCase());
      }
    }
    return success;
  }

  Future<bool> onAdd(CommonTokenModel model, ChainInfo? chainInfo) async {
    var userAddress = await MSXWeb3AccountService.ins.getAddress();
    var chainId = chainInfo?.chainId ?? 1;
    var contractAddress = model.tokenAddress;
    bool success = await _repository.tokenManagement(
        userAddress: userAddress, chainId: chainId, type: 1, contractAddress: contractAddress);
    if (success) {
      if (!searchAddedTokenList.contains(model)) {
        searchAddedTokenList.add(model);
        searchTokenList.removeWhere((e) => e.tokenAddress.toLowerCase() == contractAddress.toLowerCase());
      }
    }
    return success;
  }
}
