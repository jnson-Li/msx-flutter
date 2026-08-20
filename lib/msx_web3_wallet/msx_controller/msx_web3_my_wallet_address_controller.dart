import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';

class MSXWeb3MyWalletAddressController extends MSXBaseController{

  final RxList<ChainInfo> chainList = <ChainInfo>[].obs;

  @override
  void onInit() {
    super.onInit();
    getAllChainList();
  }

  void getAllChainList() {
    chainList.value =  MSXChainService.ins.chainInfoList;
  }

  String getAddress(MSXChainType type, WalletEntity data) {
    return MSXWeb3AccountService.ins.getAddressByType(type, data);
  }
}