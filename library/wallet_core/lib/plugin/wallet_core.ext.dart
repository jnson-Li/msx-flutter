import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:eth_sig_util/eth_sig_util.dart';
import 'package:eth_sig_util/util/keccak.dart';
import 'package:eth_sig_util/util/utils.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:bip39/bip39.dart' as bip39;
import 'package:bs58/bs58.dart';

import '../crypto/web3_crypto.dart';

extension WalletCoreApiExt on WalletCoreApi {
  String recoverSignature(
      {required String signature, required Uint8List message}) {
    return EthSigUtil.recoverPersonalSignature(
        signature: signature, message: message);
  }

  Future<JTxResult> ethSignTransactionWithHash(
      {required String privateKey,
      required String chainId,
      required String toAddress,
      required String gasLimit,
      required String nonce,
      String? gasPrice,
      String? maxPriorityFeePerGas,
      String? maxFeePerGas,
      String? value,
      Uint8List? data}) async {
    String encodedTx = await ethSignTransaction(
        privateKey: privateKey,
        chainId: chainId,
        toAddress: toAddress,
        gasLimit: gasLimit,
        nonce: nonce,
        gasPrice: gasPrice,
        maxPriorityFeePerGas: maxPriorityFeePerGas,
        maxFeePerGas:maxFeePerGas,
        value:value,
        data:data
    );
    String txHash = calculateTxHash(encodedTx);
    return JTxResult(txHash: txHash, encodedTx: encodedTx);

  }

  static String calculateTxHash(String signedTx) {
    // 计算 Keccak-256 哈希
    final hashUint8 = keccak256(hexToBytes(signedTx));
    final hash = bytesToHex(hashUint8);
    return hash;
  }

  /// 检查助记词
  bool validateMnemonic(String mnemonic) {
    return bip39.validateMnemonic(mnemonic);
  }

  /// 检查Solana地址
  bool validSolanaAddress(String address) {
    try {
      // 解码 Base58
      final bytes = base58.decode(address);
      // Solana 地址长度必须为 32 字节
      return bytes.length == 32;
    } catch (e) {
      return false;
    }
  }

  /// 检查Solana私钥
  bool validSolanaPrivateKey(String privateKey) {
    try {
      // 解码 Base58
      final bytes = base58.decode(privateKey);
      // Solana 私钥长度必须为 64 字节（32 字节公钥 + 32 字节私钥）
      return bytes.length == 64;
    } catch (e) {
      return false;
    }
  }

  /// 检查Tron地址
  bool validTronAddress(String address) {
    // Tron 地址长度应为 34 字符，并以 'T' 开头
    if (address.length != 34 || address[0] != 'T') {
      return false;
    }
    try {
      // 解码 Base58
      var bytes = base58.decode(address);
      // Tron 地址的有效字节长度
      if (bytes.length != 25) {
        return false;
      }
      if (bytes[0] != 0x41) {
        return false;
      }
      var checkSum = bytes.sublist(21);
      bytes = bytes.sublist(0, 21);

      final hash0 = sha256.convert(bytes).bytes;
      final hash1 = sha256.convert(hash0).bytes;
      final checkSum1 = hash1.sublist(0, 4);
      if (checkSum[0] == checkSum1[0] &&
          checkSum[1] == checkSum1[1] &&
          checkSum[2] == checkSum1[2] &&
          checkSum[3] == checkSum1[3]) {
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
