import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_request/msx_base_rpc_request.dart';
import 'package:wallet_core/onchain/tron/onchain_tron.dart';
import 'package:on_chain/on_chain.dart';

class MSXOnChainTron extends OnChainTronBase {
  MSXOnChainTron._() {
    createTronWeb3(rpcList: gTronChainInfo.rpcList);
  }

  static MSXOnChainTron ins = MSXOnChainTron._();

  factory MSXOnChainTron() => ins;

  @override
  void createTronWeb3({required List<String> rpcList}) {
    final httpRpc =
        TronRPCHttpService(rpcList.first, client: MSXRpcRequest());
    rpc = TronProvider(httpRpc);
  }

  @override
  bool setTronConfig(String fullnode) {
    final httpRpc = TronRPCHttpService(fullnode, client: MSXRpcRequest());
    rpc = TronProvider(httpRpc);
    return true;
  }
}
