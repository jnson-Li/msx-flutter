import 'package:msx/msx_pay/msx_krw/msx_controller/msx_pay_krw_controller.dart';

class MSXPayInrController extends MSXPayKrwController {
  @override
  void canNextByConfirmOrder() {
    if (msxPayKrwModel.value != null) {
      isCanNextConirmOrder.value = true;
      update();
    }
  }
}
