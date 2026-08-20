import 'package:pigeon/pigeon.dart';

//dart run pigeon --input lib/wallet_core.dart
// https://github.com/flutter/packages/blob/main/packages/pigeon/example/README.md
@ConfigurePigeon(PigeonOptions(
    dartOut: 'lib/plugin/wallet_core.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/jc/wallet_core/gen/WalletCore.g.kt',
    swiftOut: 'ios/Classes/gen/WalletCore.g.swift'))

// enum ChainType { evm }
//
// enum WalletType { create, importByMnemonic, importByPriKey }
//
// // 签名类型
// enum SignMessageType {
//   personalMessage,
//   message,
//   typedMessage, //ETH_SIGN_TYPE_DATA V4
// }

class Wallet {
  Wallet(
      {required this.address,
      required this.privateKey,
      required this.publicKey,
      required this.chainType,
      required this.walletType,
      required this.account,
      this.mnemonic});
  String? mnemonic;
  String address;
  String privateKey;
  String publicKey;
  String chainType;
  String walletType;
  int account;
}

class JTxResult {
  JTxResult({required this.txHash, required this.encodedTx});
  String txHash;
  String encodedTx;
}

class JTronBlockHeader {
  JTronBlockHeader(
      {required this.timestamp,
      required this.txTrieRoot,
      required this.parentHash,
      required this.number,
      required this.witnessAddress,
      required this.version});
  String timestamp;
  String txTrieRoot;
  String parentHash;
  String number;
  String witnessAddress;
  String version;
}

@HostApi()
abstract class WalletCoreApi {
  ///用于测试
  void abc();

  Wallet createWallet(String chainType);

  Wallet createWalletByAccount(
      String chainType, String mnemonic, int account);

  Wallet importWalletByMnemonic(String chainType, String mnemonic);

  Wallet importWalletByPrivateKey(String chainType, String privateKey);

  String ethSignTransaction(
      {required String privateKey,
      required String chainId,
      required String toAddress,
      required String gasLimit,
      required String nonce,
      String? gasPrice,
      String? maxPriorityFeePerGas,
      String? maxFeePerGas,
      String? value,
      Uint8List? data});

  String ethSignMessage(
      {required String privateKey,
      required String messageType,
      required String chainId,
      required String message});

  //sol 主网币转账
  String solSignTransfer(
      {required String privateKey,
      required String recipient,
      required String amount,
      required String blockHash,
      String? priorityFeeLimit,
      String? priorityFeePrice});

  //sol SPL代币转账
  String solSignTransferToken(
      {required String privateKey,
      required String recipientMainAddress,
      required String tokenMintAddress,
      required String senderTokenAddress,
      required String amount,
      required String decimals,
      required String blockHash,
      String? recipientTokenAddress,
      String? priorityFeeLimit,
      String? priorityFeePrice});

  //签名交易 encodedTx:base64encode
  String solSignTx(
      {required String privateKey, required String encodedTx});

  //签名交易 json
  String solSignJson({required String privateKey, required String json});

  //签名message
  String solSignMessage(
      {required String privateKey, required String message});

  //签名交易 txId
  String tronSignTxId({required String privateKey, required String txId});

  //签名Message
  String tronSignMessage(
      {required String privateKey, required String message});

  //签名交易
  String tronSignTransfer(
      {required String privateKey,
      required String from,
      required String to,
      required String amount,
      required String timestamp,
      required String expiration,
      required JTronBlockHeader blockHeader});

  //签名交易
  String tronSignTransferToken(
      {required String privateKey,
        required String from,
        required String to,
        required String contract,
        required String amount,
        required String timestamp,
        required String expiration,
        required JTronBlockHeader blockHeader});
}

@FlutterApi()
abstract class WalletCoreFlutterApi {
  ///用于测试
  void flutterApiTest(String test);
}
