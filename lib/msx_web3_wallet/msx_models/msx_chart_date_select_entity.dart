import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_date_enum.dart';

class MSXChartDateSelectEntity {
  final MSXDateType dateType;
  final RxBool isSelect;
  final String dateTxt;

  MSXChartDateSelectEntity({
    required this.dateType,
    required this.dateTxt,
    bool isSelect = false,
  }) : isSelect = isSelect.obs;
}
