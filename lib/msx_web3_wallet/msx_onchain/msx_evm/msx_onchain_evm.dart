import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_request/msx_base_rpc_request.dart';
import 'package:wallet_core/onchain/evm/onchain_evm.dart';
import 'package:on_chain/on_chain.dart';

class MSXOnChainEvm extends OnChainEvmBase {
  MSXOnChainEvm._() {
    createEvmWeb3(chain: gEthChainInfo.chain, rpcList: gEthChainInfo.rpcList);
    createEvmWeb3(chain: gBnbChainInfo.chain, rpcList: gBnbChainInfo.rpcList);
    createEvmWeb3(chain: gMSXChainInfo.chain, rpcList: gMSXChainInfo.rpcList);
    createEvmWeb3(chain: gMSXTestNetChainInfo.chain, rpcList: gMSXTestNetChainInfo.rpcList);
  }

  static MSXOnChainEvm ins = MSXOnChainEvm._();

  factory MSXOnChainEvm() => ins;

  @override
  void createEvmWeb3({required String chain, required List<String> rpcList}) {
    final httpRpc = EVMRPCHttpService(rpcList.first, client: MSXRpcRequest());
    final rpc = EthereumProvider(httpRpc);
    rpcMap[chain] = rpc;
  }

  @override
  bool setEvmConfig(String chain, String fullnode) {
    final httpRpc = EVMRPCHttpService(fullnode, client: MSXRpcRequest());
    final rpc = EthereumProvider(httpRpc);
    rpcMap[chain] = rpc;
    return true;
  }
}
