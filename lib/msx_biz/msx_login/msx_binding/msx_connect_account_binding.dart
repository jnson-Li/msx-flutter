import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_connect_account_controller.dart';

class MSXConnectAccountBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MSXConnectAccountController>(() => MSXConnectAccountController());
  }
}