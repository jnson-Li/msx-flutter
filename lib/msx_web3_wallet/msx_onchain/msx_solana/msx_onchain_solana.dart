import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:wallet_core/onchain/solana/onchain_solana.dart';
import 'package:on_chain/on_chain.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_request/msx_base_rpc_request.dart';

class MSXOnChainSolana extends OnChainSolanaBase {
  MSXOnChainSolana._() {
    createSolWeb3(rpcList: gSolanaChainInfo.rpcList);
  }

  static MSXOnChainSolana ins = MSXOnChainSolana._();

  factory MSXOnChainSolana() => ins;

  @override
  void createSolWeb3({required List<String> rpcList}) {
    final httpRpc = SolanaRPCHttpService(rpcList[0], client: MSXRpcRequest());
    rpc = SolanaProvider(httpRpc);
  }

  @override
  bool setSolConfig(String fullnode) {
    final httpRpc = SolanaRPCHttpService(fullnode, client: MSXRpcRequest());
    rpc = SolanaProvider(httpRpc);
    return true;
  }
}
