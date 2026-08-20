import 'dart:io';
import 'dart:math';

import 'package:dartx/dartx_io.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:on_chain/on_chain.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

const mainToken = "0xeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee";
const mainSolToken = "11111111111111111111111111111111";
const mainTronToken = "T9yD14Nj9j7xAB4dbGeiX9h8unkKHxuWwb";
RegExp solAddressExp = RegExp(
    "^[123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz]{44}\$");
RegExp trxAddressExp = RegExp(
    "^T[123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz]{33}\$");
RegExp evmAddressExp = RegExp("^0x[0-9a-fA-F]{40}\$");
RegExp evmAddressExp2 = RegExp("^$evmScheme:0x[0-9a-fA-F]{40}\$");
String evmScheme = "ethereum";

class MSXReceverCryptoContoller extends MSXBaseController {
  final RxString senderAddress = "".obs;
  final RxString symbol = "".obs;
  final Rx<TokenEntity?> fromTokenDetail = Rx(null);
  final RxString chainName = "".obs;
  final RxString coinLogoPath = "".obs;

  void getTokenInfo() {
    var chainInfo = MSXWeb3AccountService.ins.getCurrentChain();

    try {
      if (fromTokenDetail.value == null) {
        symbol.value = chainInfo.symbol;
        chainName.value = chainInfo.tokenProtocol;
        coinLogoPath.value = chainInfo.icon;
      } else {
        symbol.value = fromTokenDetail.value!.symbol;
        chainName.value = fromTokenDetail.value!.chain;
        coinLogoPath.value = fromTokenDetail.value!.data;
      }
      if (fromTokenDetail.value?.chain != chainInfo.chain &&
          (fromTokenDetail.value?.chain.isNotEmpty ?? false)) {
        //当前的chain和传过来的chain不一样 地址不一样
        MSXLoading.show();
        WalletEntity? entity = MSXWeb3SwapService.ins.getCurrentWalletWallet();
        if (entity != null) {
          senderAddress.value = entity.address;
        } else {
          senderAddress.value = '--';
        }
      } else {
        MSXWeb3AccountService().getAddress().then((value) {
          senderAddress.value = value;
        });
      }
    } catch (e) {
    } finally {
      MSXLoading.dismiss();
    }
  }
}

class MSXSendCryptoContoller extends MSXBaseController {
  final RxString sendAmount = "0.00".obs;

  final RxString senderAddress = "".obs;

  final RxString totalAmount = "".obs;

  final RxString tokenPrice = "".obs;

  bool get isMainCoin =>
      tokenAddress.value == mainToken ||
      tokenAddress.value == mainSolToken ||
      tokenAddress.value == mainTronToken;

  final RxString tokenAddress = "".obs;
  final RxString symbol = "".obs;
  final RxString decimal = "18".obs;
  final RxString addressErrorMsg = "".obs;
  final RxString amountErrorMsg = "".obs;
  final RxString coinLogo = "".obs;

  late ChainInfo chainInfo;
  bool hasRecAddress = false;
  bool canSendNum = false;

  TextEditingController receverAddressController = TextEditingController();
  TextEditingController numController = TextEditingController();

  MSXSendCryptoContoller();

  void getTokenInfo({bool reload = false}) {
    if (chainInfo.isEvm) {
      getEvmTokenInfo(tokenAddress.value);
    } else if (chainInfo.isSol) {
      getSolTokenInfo(tokenAddress.value);
    } else if (chainInfo.isTron) {
      getTronTokenInfo(tokenAddress.value);
    }
  }

  void addTextFieldListener(BuildContext context) {
    numController.addListener(() {
      var text = numController.text;
      sendAmount.value = text;
      if (text.isNotEmpty) {
        Decimal totalAmount = Decimal.parse(this.totalAmount.value)
            .floor(scale: min(decimal.value.toInt(), 8));
        Decimal sendAmount = Decimal.parse(this.sendAmount.value);
        amountErrorMsg.value = "";
        if (sendAmount <= Decimal.zero) {
          canSendNum = false;
        } else if (totalAmount < sendAmount) {
          amountErrorMsg.value = context.l10n().balance_insufficient;
          canSendNum = false;
        } else {
          canSendNum = true;
        }
      } else {
        canSendNum = false;
      }
      eventBus.fire(MSXWeb3SendReloadEvent());
    });
    receverAddressController.addListener(() {
      var text = receverAddressController.text;
      if (text.isNotEmpty) {
        addressErrorMsg.value = "";
        if (!isValidAddress(chainInfo, text)) {
          addressErrorMsg.value = context.l10n().web3_error_address_input;
          hasRecAddress = false;
        } else {
          hasRecAddress = true;
        }
      } else {
        hasRecAddress = false;
      }
      eventBus.fire(MSXWeb3SendReloadEvent());
    });
  }

  void getTronTokenInfo(String tokenAddress) async {
    try {
      MSXLoading.show();
      var address = await MSXWeb3AccountService.ins.getAddress();
      senderAddress.value = address;
      if (isMainCoin) {
        symbol.value = gTronChainInfo.symbol;
        decimal.value = gTronChainInfo.decimal.toString();
        var balanceBigInt = await MSXOnChainTron().getBalance(address);
        var balance = TronHelper.fromSun(balanceBigInt);
        totalAmount.value = balance;
      } else {
        var res = await MSXOnChainTron().getContractInfoV2(address, tokenAddress);
        var balanceBigInt =
            await MSXOnChainTron().getTokenBalanceV2(address, tokenAddress);
        symbol.value = res["symbol"];
        decimal.value = res["decimals"];
        var decimalInt = decimal.value.toInt();
        Decimal balance = Decimal.fromBigInt(balanceBigInt);
        Decimal value =
            (balance / (Decimal.ten.pow(decimalInt)).toDecimal()).toDecimal();
        totalAmount.value = value.toString();
      }
      var metaData = await MSXWeb3WalletRepository()
          .getTokenMetaData(chainId: chainInfo.chainId, address: tokenAddress);
      if (metaData?.logo != null) {
        coinLogo.value = metaData?.logo ?? "";
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  void getSolTokenInfo(String tokenAddress, {bool reload = false}) async {
    try {
      MSXLoading.show();
      var address = await MSXWeb3AccountService.ins.getAddress();
      senderAddress.value = address;
      if (isMainCoin) {
        symbol.value = gSolanaChainInfo.symbol;
        decimal.value = gSolanaChainInfo.decimal.toString();
        var balanceBigInt = await MSXOnChainSolana().getBalance(address);
        Decimal balance = Decimal.fromBigInt(balanceBigInt);
        Decimal value =
            (balance / (Decimal.fromInt(SolanaUtils.lamportsPerSol)))
                .toDecimal(scaleOnInfinitePrecision: SolanaUtils.decimal);
        totalAmount.value = value.toString();
      } else {
        var res = await MSXOnChainSolana().getTokenDecimals(tokenAddress);
        decimal.value = res;
        var decimalInt = decimal.value.toInt();
        var balanceBigInt =
            await MSXOnChainSolana().getTokenBalance(address, tokenAddress);
        Decimal balance = Decimal.fromBigInt(balanceBigInt);
        Decimal value =
            (balance / (Decimal.ten.pow(decimalInt)).toDecimal()).toDecimal();
        totalAmount.value = value.toString();
      }
      var metaData = await MSXWeb3WalletRepository()
          .getTokenMetaData(chainId: chainInfo.chainId, address: tokenAddress);
      if (metaData?.logo != null) {
        coinLogo.value = metaData?.logo ?? "";
      }
      if (!isMainCoin) {
        symbol.value = metaData?.symbol ?? "";
        decimal.value = metaData?.decimals.toString() ?? "";
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  void getEvmTokenInfo(String tokenAddress, {bool reload = false}) async {
    try {
      MSXLoading.show();
      var address = await MSXWeb3AccountService.ins.getAddress();
      senderAddress.value = address;
      var chainInfo = MSXWeb3AccountService.ins.getCurrentChain();

      MSXWeb3WalletRepository().getTokenBalances(
          chainId: chainInfo.chainId.toString(),
          address: address,
          tokenAddressesList: [tokenAddress]).then((res) {
        this.tokenAddress.value = tokenAddress;
        var model = res.first.assetDetail
            .firstWhere((e) => e.tokenAddress == tokenAddress);
        totalAmount.value = model.tokenBalance;
        if (model.icon != null) {
          coinLogo.value = model.icon!;
        }
        if (model.tokenPrice != null) {
          tokenPrice.value = model.tokenPrice!;
        }
        // symbol.value = model.symbol;
        // decimal.value = model.tokenDecimal.toString();
        // if (reload == true || symbol.value.isEmpty || decimal.value.isEmpty) {
        if (isMainCoin) {
          symbol.value = chainInfo.symbol;
          decimal.value = chainInfo.decimal.toString();
          MSXLoading.dismiss();
        } else {
          try {
            MSXOnChainEvm()
                .getERC20Info(chainInfo.chain, tokenAddress)
                .then((res) {
              symbol.value = res["symbol"];
              decimal.value = res["decimals"];
            });
          } catch (e) {
          } finally {
            MSXLoading.dismiss();
          }
        }
      }).onError((e, s) {
        MSXLoading.dismiss();
      });
    } catch (e) {}
  }

  bool isValidAddress(ChainInfo chainInfo, String address) {
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        return isValidEthereumAddress(address);
      case MSXChainType.sol:
        return validateSolanaAddress(address);
      case MSXChainType.tron:
        {
          if (address == senderAddress.value) {
            return false;
          }
          return validateTronAddress(address);
        }
    }
  }

  /// 扫码
  void onAddressBook(BuildContext context) {
    //QrScan.scanBarcode()
    context.push(MSXWeb3WalletsRouters.WEB3_ADDRESS_BOOK,
        extra: {MSXWeb3WalletsRouters.IS_FROM_SEND: true}).then((value) {
      if (value is MSXAddressBook) {
        receverAddressController.text = value.address;
      }
    }).onError((error, stackTrace) {});
  }

  /// 扫码
  void onScan(BuildContext context) {
    //QrScan.scanBarcode()
    context.push(MSXRouterManifest.scanQrPage).then((value) {
      if (value is String) {
        var parseResult =
            MSXQrScanHelper.parseQrData(value, chainType: chainInfo.chainType);
        if (parseResult?.address?.isNotEmpty == true) {
          if (chainInfo.isEvm) {
            receverAddressController.text =
                parseResult?.address?.toLowerCase() ?? "";
          } else {
            receverAddressController.text = parseResult?.address ?? "";
          }
        }
      }
    }).onError((error, stackTrace) {});
  }

  void onPaste() async {
    ClipboardData? data = await Clipboard.getData('text/plain');
    if (data != null && data.text != null) {
      var parseResult =
          MSXQrScanHelper.parseQrData(data.text, chainType: chainInfo.chainType);
      if (parseResult?.address?.isNotEmpty == true) {
        if (chainInfo.isEvm) {
          receverAddressController.text =
              parseResult?.address?.toLowerCase() ?? "";
        } else {
          receverAddressController.text = parseResult?.address ?? "";
        }
      }
    }
  }

  // 转账提交Txhash用作神策分析
  Future<void> trackTransferTxCommit({
    required int chainId,
    required String txhash,
    required String fromAddress,
    required String toAddress,
    required String amount,
    required String token,
    required String tokenSymbol,
    required int tokenDecimals,
    required String assetType,
  }) async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final appVersion = packageInfo.version;
      final platform = Platform.isIOS ? 'ios' : 'android';
      await MSXWeb3WalletRepository().trackTransferTxCommit(
          chainId: chainId,
          txhash: txhash,
          fromAddress: fromAddress,
          toAddress: toAddress,
          amount: amount,
          token: token,
          tokenSymbol: tokenSymbol,
          tokenDecimals: tokenDecimals,
          appVersion: appVersion,
          platform: platform,
          assetType: assetType);
    } catch (e) {
      rethrow;
    }
  }
}

class MSXQrScanHelper {
  static List<MSXAddressRule> evmRules = [MSXEVMRule(), MSXMetaMaskRule()];
  static List<MSXAddressRule> solRules = [MSXSOLRule()];
  static List<MSXAddressRule> trxRules = [MSXTRXRule()];

  static MSXScanResult? parseHomeQrData(String? data) {
    List<MSXAddressRule> rules = [MSXEVMRule(), MSXMetaMaskRule(),MSXSOLRule(),MSXTRXRule()];
    if (data is String) {
      for (var rule in rules) {
        if (rule.isMatch(data)) {
          var address = rule.address;
          if (rule.type == MSXChainType.evm) {
            address = rule.address?.toLowerCase();
          }
          return MSXScanResult()
            ..chain = rule.chain
            ..address = address
            ..contractAddress = rule.contractAddress
            ..value = rule.value
            ..type = rule.type;
        }
      }
    }
    return null;
  }

  static MSXScanResult? parseQrData(String? data,
      {MSXChainType chainType = MSXChainType.evm}) {
    List<MSXAddressRule> rules = [];
    switch (chainType) {
      case MSXChainType.evm:
        rules = evmRules;
        break;
      case MSXChainType.sol:
        rules = solRules;
        break;
      case MSXChainType.tron:
        rules = trxRules;
        break;
    }

    if (data is String) {
      for (var rule in rules) {
        if (rule.isMatch(data)) {
          return MSXScanResult()
            ..chain = rule.chain
            ..address = rule.address
            ..contractAddress = rule.contractAddress
            ..value = rule.value
            ..type = rule.type;
        }
      }
    }
    return null;
  }

  /// 是否事isEthereumQr
  static bool checkData(String data) {
    return evmAddressExp.hasMatch(data) || data.startsWith("$evmScheme:");
  }
}

class MSXScanResult {
  String? chain;
  String? address;
  String? contractAddress;
  String? value;
  String? data;
  MSXChainType? type;

  @override
  String toString() {
    return 'MSXScanResult{chain: $chain, address: $address, contractAddress: $contractAddress, value: $value, data: $data}';
  }
}

abstract class MSXRule {
  bool isMatch(String data);
}

abstract class MSXAddressRule extends MSXRule {
  String? chain;
  String? address;
  String? contractAddress;
  String? value;
  MSXChainType? type;
}

/// SOL 地址正则
class MSXTRXRule extends MSXAddressRule {
  @override
  bool isMatch(String data) {
    if (validateTronAddress(data)) {
      address = data;
      type = MSXChainType.tron;
      return true;
    }
    return false;
  }
}

/// SOL 地址正则
class MSXSOLRule extends MSXAddressRule {
  @override
  bool isMatch(String data) {
    if (validateSolanaAddress(data)) {
      address = data;
      type = MSXChainType.sol;
      return true;
    }
    return false;
  }
}

/// EVM 地址正则
class MSXEVMRule extends MSXAddressRule {
  @override
  bool isMatch(String data) {
    if (evmAddressExp.hasMatch(data)) {
      address = data;
      type = MSXChainType.evm;
      return true;
    }
    if (evmAddressExp2.hasMatch(data)) {
      address = data.substring(evmScheme.length + 1);
      type = MSXChainType.evm;
      return true;
    }
    return false;
  }
}

/// ethereum:0x6BE2de68a27c8cb655BC2FF18d5cDc2932c4033B@1
/// ethereum:0x6BE2de68a27c8cb655BC2FF18d5cDc2932c4033B@1?value=1e18
/// ethereum:0xdAC17F958D2ee523a2206206994597C13D831ec7@1/transfer?address=0x6BE2de68a27c8cb655BC2FF18d5cDc2932c4033B&uint256=1e7
class MSXMetaMaskRule extends MSXAddressRule {
  RegExp mainTokenPathExp = RegExp("^0x[0-9a-fA-F]{40}@[0-9]*\$");
  RegExp erc20TokenPathExp = RegExp("^0x[0-9a-fA-F]{40}@[0-9]*/transfer\$");

  @override
  bool isMatch(String data) {
    var uri = Uri.parse(data);

    /// 主币
    if (uri.scheme == evmScheme && mainTokenPathExp.hasMatch(uri.path)) {
      List<String> parts = uri.path.split("@");
      address = parts[0];
      var chainId = parts[1];
      var chainInfo = MSXChainService.ins.allChainInfo
          .firstWhereOr((it) => it.chainId == (int.tryParse(chainId) ?? 1));
      chain = chainInfo?.chain;

      /// 支持的链继续解析
      if (chain != null) {
        value = Decimal.tryParse(uri.queryParameters["value"] ?? "0")
                ?.toBigInt()
                .toString() ??
            "0";
        type = MSXChainType.evm;
        return true;
      } else {
        chain = '-1';
        type = MSXChainType.evm;
        return true;
      }
    } else

    /// erc20代币
    if (uri.scheme == evmScheme && erc20TokenPathExp.hasMatch(uri.path)) {
      List<String> parts = uri.path.split("@");

      var chainId = parts[1].split("/")[0];
      var chainInfo = MSXChainService.ins.allChainInfo
          .firstWhereOr((it) => it.chainId == (int.tryParse(chainId) ?? 1));
      chain = chainInfo?.chain;

      /// 支持的链继续解析
      if (chain != null) {
        contractAddress = parts[0];
        address = uri.queryParameters["address"];
        value = Decimal.tryParse(uri.queryParameters["uint256"] ?? "0")
                ?.toBigInt()
                .toString() ??
            "0";
        type = MSXChainType.evm;
        return true;
      } else {
        chain = '-1';
        type = MSXChainType.evm;
        return true;
      }
    }
    return false;
  }
}
