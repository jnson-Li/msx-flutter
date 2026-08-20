import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:get/get.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_receive_qr_code_model.dart';

class MSXPayQrController extends GetxController {
  final networkRepository = MSXPayRepository();
  var receivePaymentQRCode = ''.obs;
  var isReceivePaymentQRCodeError = false.obs;
  RxString receiveAmount = ''.obs;
  MSXPayAssetItemModel? defaultQrReceviedAsset;

  bool isNeedRefreshQR = false;

  onInit() async {
    super.onInit();
    try {
      MSXPayHomeController payHomeController = Get.find<MSXPayHomeController>();
      defaultQrReceviedAsset = payHomeController.defaultQrReceivedAsset;
    } catch (e) {}
    if (defaultQrReceviedAsset == null) {
      defaultQrReceviedAsset = MSXPayAssetItemModel(currency: 'USDT');
      defaultQrReceviedAsset?.currencyConfig =
          MSXCurrencyConfigRepository().getCurrencyConfig(currency: 'USDT');
    }

    refreshReceivePaymentQR(
        receiveCurrency: defaultQrReceviedAsset?.currency ?? 'USDT');
  }

  Future<bool> refreshReceivePaymentQR(
      {String? receiveAmount = null, String receiveCurrency = 'USDT'}) async {
    isReceivePaymentQRCodeError.value = false;
    receivePaymentQRCode.value = '';
    MSXPayReceiveQrCodeModel? result =
        await networkRepository.createPaymentQrCode(
      currency: receiveCurrency,
      amount: receiveAmount.isNotNullOrEmpty ? receiveAmount : null,
      apiErrorHandler: (error) {
        receivePaymentQRCode.value = 'error';
        isReceivePaymentQRCodeError.value = true;
        return false;
      },
    );
    // isReceivePaymentQRCodeError.value = true;
    // receivePaymentQRCode.value = 'error';

    if (result == null || result.qrcodeId!.isEmpty) {
      //tip 获取失败
      return false;
    } else {
      receivePaymentQRCode.value = result.qrcodeId ?? '';
      return true;
    }
  }
}
