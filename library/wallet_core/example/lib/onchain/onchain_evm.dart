import 'package:wallet_core/onchain/evm/onchain_evm.dart';

class OnChainEvm extends OnChainEvmBase {
  OnChainEvm._() {
    for (var chain in chainConfig.keys) {
      List<String> rpcList = chainConfig[chain]!;
      createEvmWeb3(chain: chain, rpcList: rpcList);
    }
  }

  static OnChainEvm ins = OnChainEvm._();

  factory OnChainEvm() => ins;

  Map<String, List<String>> get chainConfig => {
    "ETH": ["https://eth.drpc.org"],
    "BSC": ["https://bsc.drpc.org"],
    "JU": ["https://rpc.juchain.org"],
  };
}
