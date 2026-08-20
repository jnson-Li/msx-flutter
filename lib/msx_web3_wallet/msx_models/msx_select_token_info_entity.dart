import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';

class MSXSelectTokenInfo{
  String chain ;
  String userId ;
  int account ;
  String address;
  ChainInfo? chainInfo;
  Web3NewHomeDataAssets tokenModel;

  MSXSelectTokenInfo({required this.chain, required this.userId,
  required this.address,required this.chainInfo,
    required this.account, required this.tokenModel});

}