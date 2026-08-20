import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';

class MSXDappTypeSelect {
  final RxBool isSelect;
  final DappTypeModelData dappModel;

  MSXDappTypeSelect({
    required this.dappModel,
    bool isSelect = false,
  }) : isSelect = isSelect.obs;
}
