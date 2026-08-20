import 'package:get/get_rx/src/rx_types/rx_types.dart';
class MSXDealHistoryType {
  final String name;
  final int type;
  final RxBool isSelect;

   MSXDealHistoryType( {
    required this.name,
    required this.type,
    bool isSelect = false,
  }) : isSelect = isSelect.obs;

}