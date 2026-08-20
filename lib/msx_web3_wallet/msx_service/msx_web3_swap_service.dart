import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_abi/msx_erc20.contract.dart';
import 'package:on_chain/ethereum/src/models/transaction_receipt.dart';
import 'package:tuple/tuple.dart';
import 'package:wallet_core/crypto/web3_crypto.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:web3dart/crypto.dart' as EthSigUtil;
import 'package:web3dart/web3dart.dart' hide TransactionReceipt;

class MSXWeb3SwapService {
  MSXWeb3SwapService._();

  static MSXWeb3SwapService ins = MSXWeb3SwapService._();

  factory MSXWeb3SwapService() => ins;

  MSXWeb3WalletRepository _repository = MSXWeb3WalletRepository();

  //获取当前钱包
  WalletEntity? getCurrentWalletWallet() {
    final selectWallet = MSXWeb3AccountService.ins.selectWallet;
    return selectWallet;
  }

  ChainInfo? getChainInfo(int chainId) {
    return MSXChainService.ins.findChainInfoById(chainId: chainId);
  }

  //授权
  Future<Tuple2<String?, String?>> approve(
      {required BuildContext context,
      required int chainId,
      required String tokenContractAddress,
      required String spender,
      required String value,
      required String gasLimit,
      required String gasPrice,
      required String nonce,
      String? priKey}) async {
    try {
      final spendAddress = EthereumAddress.fromHex(spender);
      final _approveData =
          MSXErc20.approveToData(spendAddress, BigInt.parse(value));
      var privateKey = priKey;
      if (privateKey == null) {
        final psw = await MSXWeb3AccountService.ins.getPwd(context);
        privateKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw);
      }
      final tx = await WalletCoreApi().ethSignTransaction(
        privateKey: privateKey,
        chainId: chainId.toString(),
        toAddress: tokenContractAddress,
        data: _approveData,
        gasLimit: gasLimit,
        gasPrice: gasPrice,
        value: tokenContractAddress.toLowerCase() == mainToken ? value : '0',
        nonce: nonce,
      );
      final chainInfo = getChainInfo(chainId);
      if (chainInfo == null) {
        return Tuple2(null, null);
      }
      var resultTx = '0x' + tx;
      var result = await MSXOnChainEvm()
          .sendSignedTransaction(chainInfo.chain, resultTx)
          .timeout(Duration(seconds: 20));
      var txHash = result;
      return Tuple2(txHash, privateKey);
    } catch (e) {
      rethrow;
    }
  }

  Future<TransactionReceipt?> getGetTransactionReceipt({
    required int chainId,
    required String txHash,
    Duration interval = const Duration(seconds: 2),
    int maxAttempts = 15, // 最多尝试次数
    Duration? timeout,
  }) async {
    final chainInfo = getChainInfo(chainId);
    if (chainInfo == null) {
      return null;
    }
    int attempts = 0;
    final DateTime startTime = DateTime.now();
    while (attempts < maxAttempts) {
      // 检查超时
      if (timeout != null && DateTime.now().difference(startTime) > timeout) {
        throw TimeoutException(
            'Transaction confirmation timeout after $timeout');
      }

      try {
        final receipt = await MSXOnChainEvm()
            .getGetTransactionReceipt(chainInfo.chain, txHash);
        if (receipt != null) {
          return receipt;
        }
        await Future.delayed(interval);
        attempts++;
        if (attempts % 10 == 0) {
        }
      } catch (e) {
        await Future.delayed(interval);
        attempts++;
      }
    }
    return null;
  }

  static String calculateTxHash(String signedTx) {
    // 移除 "0x" 前缀
    final rawTx = signedTx.startsWith('0x') ? signedTx.substring(2) : signedTx;

    // 计算 Keccak-256 哈希
    final hashUint8 = EthSigUtil.keccak256(hexToBytes(rawTx));
    final hash = bytesToHex(hashUint8);
    return '0x$hash';
  }

  // 兑换
  Future<String?> realSwap(
      {required BuildContext context,
      required int chainId,
      required String tokenContractAddress,
      required String value,
      required String gasLimit,
      required String gasPrice,
      required String nonce,
      required String callData,
      String? priKey,
      String? maxPriorityFeePerGas,
      Future<bool> Function(String txhash)? preCommitFunc}) async {
    try {
      var privateKey = priKey;
      if (privateKey == null) {
        final psw = await MSXWeb3AccountService.ins.getPwd(context);
        privateKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw);
      }
      final data = hexToBytes(callData);
      final tx = await WalletCoreApi().ethSignTransaction(
        privateKey: privateKey,
        chainId: chainId.toString(),
        toAddress: tokenContractAddress,
        data: data,
        gasLimit: gasLimit,
        gasPrice: gasPrice,
        maxPriorityFeePerGas: maxPriorityFeePerGas,
        value: value,
        nonce: nonce,
      );
      final chainInfo = getChainInfo(chainId);
      if (chainInfo == null) {
        return null;
      }

      var resultTx = '0x' + tx;

      final preTxHash = calculateTxHash(resultTx);
      final finishedCommit = await preCommitFunc!.call(preTxHash);
      if (finishedCommit) {
        var result = await MSXOnChainEvm()
            .sendSignedTransaction(chainInfo.chain, resultTx)
            .timeout(Duration(seconds: 30));
        var txHash = result;
        return txHash;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  static displayBalanceFormat(
      {required int chainId,
      required dynamic number,
      required SwapTokenModel token}) {
    /** 
     * 资产余额展示:BNB链和ETH链最大8位，USDT、USDC最大4位，少的截取0
     */
    var maxDecimals = 8;
    if (token.symbol?.toUpperCase() == 'USDT' ||
        token.symbol?.toUpperCase() == 'USDC') {
      maxDecimals = 4;
    }
    final mbtMaxDecimals = 2;
    final str =
        MSXNumberUtils.formatFullNumber(number, maxDecimalDigits: maxDecimals, nullPlaceholder: '0');
    final str2 = MSXNumberUtils.formatBigNumberToMbt(str,
        maxDecimals: maxDecimals, mbtMaxDecimals: mbtMaxDecimals);
    if (str2.contains('M') || str2.contains('B') || str2.contains('T')) {
      return str2;
    }
    return MSXNumberUtils.formatFullNumberWithSeparator(str2,
        maxDecimalDigits: maxDecimals);
  }
}
