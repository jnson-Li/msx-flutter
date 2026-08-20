
import 'package:wallet_core/onchain/tron/onchain_tron.dart';

class OnChainTron extends OnChainTronBase {
  OnChainTron._() {
    createTronWeb3(rpcList: rpcList);
  }

  static OnChainTron ins = OnChainTron._();

  factory OnChainTron() => ins;

  List<String> get rpcList => ["https://api.trongrid.io"];

}
