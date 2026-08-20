import 'dart:convert';
import 'package:blockchain_utils/service/models/params.dart';
import 'package:on_chain/on_chain.dart';
import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:tuple/tuple.dart';
import 'dart:typed_data';
import '../request/base_rpc_request.dart';
import 'abi/trc20.abi.dart';

abstract class OnChainTronBase {

  late TronProvider rpc;

  void createTronWeb3({required List<String> rpcList}) {
    final httpRpc = TronRPCHttpService(rpcList.first);
    rpc = TronProvider(httpRpc);
  }

  bool setTronConfig(String fullnode) {
    final httpRpc = TronRPCHttpService(fullnode);
    rpc = TronProvider(httpRpc);
    return true;
  }

  Future<String> sendSignedTransaction(String signedTx) {
    return rpc
        .request(TronRequestBroadcastHex(transaction: signedTx))
        .then((res) {
      return res.txid;
    });
  }

  Future<BlockHeader> getBlockHeader() {
    return rpc.request(TronRequestGetNowBlock()).then((res) {
      return res.blockHeader;
    });
  }

  //只能取到decimal
  // Future<Map<String, dynamic>> getContractInfo(String contractAddress) {
  //   //这里用evm方式调用合约
  //   final contract = ContractABI.fromJson(trc20ABI);
  //   _RPCHttpService tronProvider = this.rpc.rpc as _RPCHttpService;
  //   final rpc =
  //       EthereumProvider(EVMRPCHttpService("${tronProvider.url}/jsonrpc"));
  //   return Future.wait([
  //     rpc.request(EthereumRequestCall.fromMethod(
  //         contractAddress: TronAddress(contractAddress).toAddress(false),
  //         function: contract.functionFromName("symbol"),
  //         params: [])),
  //     rpc.request(EthereumRequestCall.fromMethod(
  //         contractAddress: TronAddress(contractAddress).toAddress(false),
  //         function: contract.functionFromName("decimals"),
  //         params: [])),
  //     rpc.request(EthereumRequestCall.fromMethod(
  //         contractAddress: TronAddress(contractAddress).toAddress(false),
  //         function: contract.functionFromName("name"),
  //         params: []))
  //   ]).then((res) {
  //     var res1 = res[2] as List;
  //     var name = res1.first;
  //     var res2 = res[0] as List;
  //     var symbol = res2.first;
  //     var res3 = res[1] as List;
  //     var decimals = res3.first;
  //     return {
  //       "contractAddress": contractAddress,
  //       "name": name,
  //       "symbol": symbol,
  //       "decimals": decimals.toString(),
  //     };
  //   });
  // }
  //
  // Future<BigInt> getTokenBalance(String walletAddress, String tokenAddress) {
  //   //这里用evm方式调用合约
  //   final contract = ContractABI.fromJson(trc20ABI);
  //   _RPCHttpService tronProvider = this.rpc.rpc as _RPCHttpService;
  //   final rpc =
  //   EthereumProvider(EVMRPCHttpService("${tronProvider.url}/jsonrpc"));
  //     return rpc.request(EthereumRequestCall.fromMethod(
  //         contractAddress: TronAddress(tokenAddress).toAddress(false),
  //         function: contract.functionFromName("balanceOf"),
  //         params: [TronAddress(walletAddress)])).then((res) {
  //       var res1 = res as List;
  //       var balance = res1.first as BigInt;
  //       return balance;
  //     });
  // }

  Future<BigInt> getTokenBalanceV2(String walletAddress, String tokenAddress) {
    //这里用evm方式调用合约
    final contract = ContractABI.fromJson(trc20ABI);
    return rpc.request(TronRequestTriggerConstantContract.fromMethod(
        contractAddress: TronAddress(tokenAddress),
        function: contract.functionFromName("balanceOf"),
        params: [TronAddress(walletAddress)], ownerAddress: TronAddress(walletAddress))).then((res) {
      var res1 = res.outputResult as List;
      var balance = res1.first as BigInt;
      return balance;
    });
  }

  Future<Map<String, dynamic>> getContractInfoV2(String walletAddress, String contractAddress) {
    final contract = ContractABI.fromJson(trc20ABI);
    return Future.wait([
      rpc.request(TronRequestTriggerConstantContract.fromMethod(
          contractAddress: TronAddress(contractAddress),
          function: contract.functionFromName("symbol"),
          params: [], ownerAddress: TronAddress(walletAddress))),
      rpc.request(TronRequestTriggerConstantContract.fromMethod(
          contractAddress: TronAddress(contractAddress),
          function: contract.functionFromName("decimals"),
          params: [], ownerAddress: TronAddress(walletAddress))),
      rpc.request(TronRequestTriggerConstantContract.fromMethod(
          contractAddress: TronAddress(contractAddress),
          function: contract.functionFromName("name"),
          params: [], ownerAddress: TronAddress(walletAddress)))
    ]).then((res) {
      var res1 = res[2].outputResult as List;
      var name = res1.first;
      var res2 = res[0].outputResult as List;
      var symbol = res2.first;
      var res3 = res[1].outputResult as List;
      var decimals = res3.first;
      return {
        "contractAddress": contractAddress,
        "name": name,
        "symbol": symbol,
        "decimals": decimals.toString(),
      };
    });
  }

  Future<BigInt> getBalance(String walletAddress) {
      return rpc
          .request(TronRequestGetAccount(address: TronAddress(walletAddress))).then((res) {
            return res?.balance ?? BigInt.zero;
      });
  }

  Future<TransactionRaw> buildTransaction(
      {required String from,
      required String to,
      required BigInt amount}) async {
    /// create transfer contract (TRX Transfer)
    final transferContract = TransferContract(
      /// 10 TRX
      amount: amount,
      ownerAddress: TronAddress(from),
      toAddress: TronAddress(to),
    );

    final request =
        await rpc.request(TronRequestCreateTransaction.fromContract(
            transferContract,
            visible: false));
    final rawTr =
        request.rawData.copyWith(feeLimit: BigInt.from(10000000));
    return rawTr;
  }

  Future<Tuple2<TransactionRaw, int?>> buildTokenTransaction(
      {required String from,
      required String to,
      required BigInt amount,
      required String contract}) async {
    final receiverAddress = TronAddress(to);
    final ownerAddress = TronAddress(from);

    final contractAbi = ContractABI.fromJson(trc20ABI);

    final function = contractAbi.functionFromName("transfer");

    final transferparams = [receiverAddress, amount];

    final contractAddress = TronAddress(contract);

    final request = await rpc.request(
      TronRequestTriggerConstantContract(
        ownerAddress: ownerAddress,
        contractAddress: contractAddress,
        data: function.encodeHex(transferparams),
      ),
    );

    final rawTr = request.transaction!.rawData
        .copyWith(feeLimit: BigInt.from(10000000));
    return Tuple2(rawTr, request.energyUsed);
  }

  Future<BigInt> getFeeLimit(
      {required TransactionRaw rawTr,
      required String from,
      required String to,
      int? energyUsed
      }) async {
    /// get chain paramets
    final chainParameters =
        await rpc.request(TronRequestGetChainParameters());
    final bandWidthInSun = chainParameters.getTransactionFee!;
    final energyInSun = chainParameters.getEnergyFee!;

    int bandWidthNeed = 0;
    int energyNeed = energyUsed ?? 0;

    /// fake tr for calculate current fee before signing
    /// we us 1 signature becuse this transaction is not multi-sig
    final fakeTr = Transaction(rawData: rawTr, signature: [Uint8List(65)]);


    /// len of transacation
    final trSize = fakeTr.length + 64;

    /// append to bandwidth need
    bandWidthNeed += trSize;

    /// get account resource to check account bandwidth and enrgy
    final accountResource = await rpc.request(
        TronRequestGetAccountResource(address: TronAddress(from)));

    energyNeed -= accountResource.howManyEnergy.toInt();

    if (accountResource.howManyBandwIth > BigInt.from(bandWidthNeed)) {
      bandWidthNeed = 0;
    }

    if (energyNeed < 0) {
      energyNeed = 0;
    }

    final energyBurn = energyNeed * energyInSun.toInt();

    final bandWidthBurn = bandWidthNeed * bandWidthInSun;

    int totalBurn = energyBurn + bandWidthBurn;

    /// check receivers is active or not
    final receiverAccountInfo =
        await rpc.request(TronRequestGetAccount(address: TronAddress(to)));

    /// account does not active
    if (receiverAccountInfo == null) {
      totalBurn += chainParameters.getCreateNewAccountFeeInSystemContract ?? 0;

      /// new account have extra bandwidth and need to burn
      totalBurn += chainParameters.getCreateAccountFee ?? 0;
    }

    /// for tron native contracts(not smart contract) we dont have energy fee only we calculate bandwidth but
    /// some contacts need extra fee
    /// 1. Issue a TRC10 token: 1,024 TRX
    /// 2. Apply to be an SR candidate: 9,999 TRX
    /// 3. Create a Bancor transaction: 1,024 TRX
    /// 4. Update the account permission: 100 TRX
    /// 5. Activate the account: 1 TRX
    /// 6. Multi-sig transaction: 1 TRX
    /// 7. Transaction note: 1 TRX

    return BigInt.from(totalBurn);
  }
}

class TronRPCHttpService with TronServiceProvider {
  TronRPCHttpService(this.url,
      {BaseRpcRequest? client, this.defaultTimeOut = const Duration(seconds: 30)})
      : client = client ?? BaseRpcRequest();

  final String url;
  final BaseRpcRequest client;
  final Duration defaultTimeOut;
  @override
  Future<BaseServiceResponse<T>> doRequest<T>(TronRequestDetails params,
      {Duration? timeout}) async {
    var jsonBody = params.toBody();
    var body = json.decode(jsonBody);
    final response = await client.post(url: params.toUri(url).toString(), headers: params.headers, body: body);
    return params.toResponse(response.data, response.statusCode);
  }
}
