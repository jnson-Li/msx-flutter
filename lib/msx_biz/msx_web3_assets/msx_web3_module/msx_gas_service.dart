import 'package:tuple/tuple.dart';
import 'package:web3dart/web3dart.dart';

import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_abi/msx_erc20.contract.dart';

typedef EstimateGasFn = Future<Tuple2<BigInt, BigInt>> Function({
  required String sender,
  required String toAddress,
  BigInt? value,
  String? data,
});

class MSXGasService {
  final ChainInfo chainInfo;
  final EstimateGasFn estimateGasFn;

  MSXGasService(this.chainInfo, {required this.estimateGasFn});

  Future<BigInt> fetchSolFee({
    required String toWallet,
    required String contractAddress,
    required bool isMainCoin,
  }) async {
    var gasFee = BigInt.from(5000);

    if (!isMainCoin) {
      var recipientTokenAddress = await MSXOnChainSolana()
          .getTokenAccountByOwner(toWallet, contractAddress);
      if (recipientTokenAddress == null) {
        gasFee += await MSXOnChainSolana().getRentExemptionForToken();
      }
    }
    return gasFee;
  }

  Future<Tuple2<BigInt, BigInt>> fetchEvmGasLimit({
    required String sender,
    required String to,
    required String value,
    String? contractAddress,
    required bool isMainCoin,
    required int decimal,
  }) {
    if (isMainCoin) {
      // 把调用委托给注入的 estimateGasFn
      return estimateGasFn(
        sender: sender,
        toAddress: to,
        value: BigInt.parse(value),
      );
    } else {
      final data = bytesToHex(
        MSXErc20.transferToData(
          EthereumAddress.fromHex(to),
          BigInt.parse(value),
        ),
        include0x: true,
      );
      return estimateGasFn(
        sender: sender,
        toAddress: contractAddress!,
        data: data,
      );
    }
  }

  /// 统一入口：根据 chainInfo 自动分发
  Future<dynamic> fetchGas({
    required String sender,
    required String to,
    required String value,
    String? contractAddress,
    required bool isMainCoin,
    required int decimal,
  }) async {
    if (chainInfo.isEvm) {
      return fetchEvmGasLimit(
        sender: sender,
        to: to,
        value: value,
        contractAddress: contractAddress,
        isMainCoin: isMainCoin,
        decimal: decimal,
      );
    } else if (chainInfo.chainType == MSXChainType.sol) {
      return fetchSolFee(
        toWallet: to,
        contractAddress: contractAddress ?? "",
        isMainCoin: isMainCoin,
      );
    }
    throw UnimplementedError("Gas fetch not implemented for ${chainInfo.chainType}");
  }
}
