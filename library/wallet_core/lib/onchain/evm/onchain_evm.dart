import 'package:flutter/cupertino.dart';
import 'package:on_chain/ethereum/ethereum.dart';
import 'package:blockchain_utils/service/models/params.dart';
import 'package:on_chain/on_chain.dart';

import '../request/base_rpc_request.dart';
import 'abi/erc20.abi.dart';
import 'request/EthereumRequestCustom.dart';

class OnChainEvmBase {
  Map<String, EthereumProvider> rpcMap = {};

  void createEvmWeb3({required String chain, required List<String> rpcList}) {
    final httpRpc = EVMRPCHttpService(rpcList.first);
    final rpc = EthereumProvider(httpRpc);
    rpcMap[chain] = rpc;
  }

  bool setEvmConfig(String chain, String fullnode) {
    final httpRpc = EVMRPCHttpService(fullnode);
    final rpc = EthereumProvider(httpRpc);
    rpcMap[chain] = rpc;
    return true;
  }

  EthereumProvider? _getRpcbyChain(String chain) {
    return rpcMap[chain];
  }

  Future<int> getNonce(String chain, String senderAddress) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(EthereumRequestGetTransactionCount(
          address: senderAddress, tag: BlockTagOrNumber.pending));
    }
    throw FlutterError('unsupported chain');
  }

  Future<BigInt> getGasPrice(String chain) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(EthereumRequestGetGasPrice());
    }
    throw FlutterError('unsupported chain');
  }

  Future<BigInt> estimateGas(String chain, Map<String, dynamic> params) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(EthereumRequestEstimateGas(transaction: params));
    }
    throw FlutterError('unsupported chain');
  }

  Future<String> sendSignedTransaction(String chain, String signedTx) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(
          EthereumRequestSendRawTransaction(transaction: signedTx));
    }
    throw FlutterError('unsupported chain');
  }

  Future<BigInt> getBalance(String chain, String walletAddress) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc
          .request(EthereumRequestGetBalance(address: walletAddress));
    }
    throw FlutterError('unsupported chain');
  }

  Future<BigInt> getTokenBalance(String chain, String walletAddress, String tokenAddress) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      final contract = ContractABI.fromJson(erc20ABI);
      return rpc.request(EthereumRequestCall.fromMethod(
          contractAddress: tokenAddress,
          function: contract.functionFromName("balanceOf"),
          params: [ETHAddress(walletAddress)])).then((res) {
            var res1 = res as List;
            var balance = res1.first as BigInt;
            return balance;
      });
    }
    throw FlutterError('unsupported chain');
  }

  Future<Map<String, dynamic>> getERC20Info(
      String chain, String tokenAddress) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      final contract = ContractABI.fromJson(erc20ABI);
      return Future.wait([
        rpc.request(EthereumRequestCall.fromMethod(
            contractAddress: tokenAddress,
            function: contract.functionFromName("symbol"),
            params: [])),
        rpc.request(EthereumRequestCall.fromMethod(
            contractAddress: tokenAddress,
            function: contract.functionFromName("decimals"),
            params: [])),
        rpc.request(EthereumRequestCall.fromMethod(
            contractAddress: tokenAddress,
            function: contract.functionFromName("name"),
            params: []))
      ]).then((res) {
        var res1 = res[2] as List;
        var name = res1.first;
        var res2 = res[0] as List;
        var symbol = res2.first;
        var res3 = res[1] as List;
        var decimals = res3.first;
        return {
          "contractAddress":tokenAddress,
          "name":name,
          "symbol":symbol,
          "decimals":decimals.toString(),
        };
      });
    }
    throw FlutterError('unsupported chain');
  }

  Future<dynamic> callRPC(String chain,
      {required String method, required List<dynamic> params}) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(
          EthereumRequestCustom(ethMethod: method, params: params));
    }
    throw FlutterError('unsupported chain');
  }

  Future<TransactionReceipt?> getGetTransactionReceipt(String chain,  String txHash) {
    EthereumProvider? rpc = _getRpcbyChain(chain);
    if (rpc != null) {
      return rpc.request(EthereumRequestGetTransactionReceipt(transactionHash: txHash));
    }
    throw FlutterError('unsupported chain');
  }
}

class EVMRPCHttpService with EthereumServiceProvider {
  EVMRPCHttpService(this.url,
      {BaseRpcRequest? client, this.defaultTimeOut = const Duration(seconds: 30)})
      : client = client ?? BaseRpcRequest();
  final String url;
  final BaseRpcRequest client;
  final Duration defaultTimeOut;
  @override
  Future<BaseServiceResponse<T>> doRequest<T>(
      EthereumRequestDetails params,
      {Duration? timeout}) async {
    final response = await client.post(url: params.toUri(url).toString(), headers: params.headers, body: params.jsonBody);
    return params.toResponse(response.data, response.statusCode);
  }
}
