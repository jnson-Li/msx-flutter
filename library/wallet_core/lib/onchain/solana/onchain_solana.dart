import 'package:blockchain_utils/service/models/params.dart';
import 'package:dartx/dartx.dart';
import 'package:on_chain/on_chain.dart';
import '../request/base_rpc_request.dart';

class OnChainSolanaBase {

  late SolanaProvider rpc;

  void createSolWeb3({required List<String> rpcList}) {
    final httpRpc = SolanaRPCHttpService(rpcList[0]);
    rpc = SolanaProvider(httpRpc);
  }

  bool setSolConfig(String fullnode) {
    final httpRpc = SolanaRPCHttpService(fullnode);
    rpc = SolanaProvider(httpRpc);
    return true;
  }

  Future<String> sendSignedTransaction(String signedTx) {
    return rpc.request(
        SolanaRequestSendTransaction(encodedTransaction: signedTx, encoding: SolanaRequestEncoding.base64));
  }

  Future<BigInt> getBalance(String walletAddress) {
    return rpc.request(
        SolanaRequestGetBalance(account: SolAddress(walletAddress)));
  }

  Future<BigInt> getTokenBalance(String walletAddress, String mintAddress) {
    return rpc
        .request(SolanaRequestGetTokenAccountsByOwner(
        account: SolAddress(walletAddress),
        mint: SolAddress(mintAddress),encoding: SolanaRequestEncoding.base64))
        .then((list) {
      var a = list.firstOrNullWhere((e) =>
      e.tokenAccount.owner.address == walletAddress &&
          e.tokenAccount.mint.address == mintAddress);
      return a?.tokenAccount.amount ?? BigInt.zero;
    });
  }

  Future<String?> getTokenAccountByOwner(
      String walletAddress, String mintAddress) {
    return rpc
        .request(SolanaRequestGetTokenAccountsByOwner(
            account: SolAddress(walletAddress),
            mint: SolAddress(mintAddress),encoding: SolanaRequestEncoding.base64))
        .then((list) {
      var a = list.firstOrNullWhere((e) =>
          e.tokenAccount.owner.address == walletAddress &&
          e.tokenAccount.mint.address == mintAddress);
      return a?.pubkey.address;
    });
  }

  //只能取到decimal
  Future<Map<String, dynamic>> getTokenMetadata(String mintAddress) {
    return rpc
        .request(SolanaRequestGetAccountInfo(
            account: SolAddress(mintAddress),
            encoding: SolanaRequestEncoding.jsonParsed))
        .then((res) {
      Map<String, dynamic> data = res?.data;
      var decimals = data["parsed"]["info"]["decimals"];
      var symbol = data["parsed"]["info"]["symbol"] ?? " ";
      return {
        "contractAddress": mintAddress,
        "name": "",
        "symbol": symbol,
        "decimals": decimals.toString(),
      };
    });
  }

  //只能取到decimal
  Future<String> getTokenDecimals(String mintAddress) {
    return rpc
        .request(SolanaRequestGetAccountInfo(
        account: SolAddress(mintAddress),
        encoding: SolanaRequestEncoding.jsonParsed))
        .then<String>((res) {
      Map<String, dynamic> data = res?.data;
      var decimals = data["parsed"]["info"]["decimals"];
      return decimals.toString();
    });
  }

  Future<String> getBlockHash() {
    return rpc.request(const SolanaRequestGetLatestBlockhash()).then((res) {
          return res.blockhash.address;
    });
  }

  Future<BigInt> getRentExemptionForToken() async {
    return rpc.request(
        SolanaRequestGetMinimumBalanceForRentExemption(
            size: SolanaTokenAccountUtils.accountSize));
  }
}

class SolanaRPCHttpService with SolanaServiceProvider {
  SolanaRPCHttpService(this.url,
      {BaseRpcRequest? client, this.defaultTimeOut = const Duration(seconds: 30)})
      : client = client ?? BaseRpcRequest();

  final String url;
  final BaseRpcRequest client;
  final Duration defaultTimeOut;
  @override
  Future<BaseServiceResponse<T>> doRequest<T>(SolanaRequestDetails params,
      {Duration? timeout}) async {
    var body = params.jsonBody;
    final response = await client.post(url: params.toUri(url).toString(), headers: params.headers, body: body);
    return params.toResponse(response.data, response.statusCode);
  }
}
