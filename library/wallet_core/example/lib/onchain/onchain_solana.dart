
import 'package:wallet_core/onchain/solana/onchain_solana.dart';

class OnChainSolana extends OnChainSolanaBase {
  OnChainSolana._() {
    createSolWeb3(rpcList: rpcList);
  }

  static OnChainSolana ins = OnChainSolana._();

  factory OnChainSolana() => ins;

  List<String> get rpcList => ["https://api.mainnet-beta.solana.com"];

}
