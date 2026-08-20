import 'package:msx/msx_apis/msx_pay/msx_pay_aeon_repository.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_payment_order_info_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_amount_string_extension.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_aeon/msx_model/msx_pay_aeon_order_model.dart';
import 'package:msx/msx_pay/msx_aeon/msx_model/msx_pay_aeon_qr_model.dart';

class MSXJpAeonController extends GetxController {
  final networkRepository = MSXPayAeonRepository();
  Rx<MSXPayAeonQrModel?> qrModel = Rx<MSXPayAeonQrModel?>(null);
  Rx<MSXPayAeonOrderModel?> orderModel = Rx<MSXPayAeonOrderModel?>(null);
  Rx<MSXPayAssetItemModel?> usdtAsset = Rx<MSXPayAssetItemModel?>(null);
  MSXPayHomeController? payHomeController;

  RxBool enterAmountEnableNextStep = false.obs;
  RxBool isBalanceSufficientForTransfer = true.obs;
  final GlobalKey<MSXPayPasswordState> payPasswordKey =
      GlobalKey<MSXPayPasswordState>();

  Future handleQrCode(
      BuildContext context, String qrValue, String qrAEON) async {
    qrModel.value = null;
    MSXLoading.show();
    // JpAeonQrModel tmp = JpAeonQrModel(qrcodeId: '1231232',bankAccountName: )
    final result = await networkRepository.parseAeonCode(qrValue);
    if (result != null) {
      result.currency = result.currency ?? qrAEON;
      // result.amount = '50';
      qrModel.value = result;
      if (result.amount == null) {
        MSXLoading.dismiss();
        context.push(MSXPayRouterManifest.JuPayAEONEnterAmountPage);
      } else if (result.codeId != null) {
        await createdOrder(context, result.amount!, result.codeId!,
            isShowLoading: true);
      } else {
        MSXLoading.dismiss();
        context.push(MSXPayRouterManifest.JuPayAEONEnterAmountPage);
      }
    } else {
      MSXLoading.dismiss();
    }
  }

  Future createdOrder(BuildContext context, String account, String codeId,
      {bool isShowLoading = false}) async {
    orderModel.value = null;
    if (!isShowLoading) {
      MSXLoading.show();
    }
    // JpAeonQrModel tmp = JpAeonQrModel(qrcodeId: '1231232',bankAccountName: )
    final result =
        await networkRepository.createQrCodeOrder(account, codeId, (error) {
      return _handleCreateOrderError(context, error.message);
    });
    MSXLoading.dismiss();
    if (result != null) {
      orderModel.value = result;
      refreshUSDTAsset();
      context.push(MSXPayRouterManifest.JuPayAEONPayConfirmPage);
    }
  }

  void pay(BuildContext context, String pwd, String orderNo) async {
    // MSXLoading.show();
    // JpAeonQrModel tmp = JpAeonQrModel(qrcodeId: '1231232',bankAccountName: )
    final result = await networkRepository.aeonPay(orderNo, pwd, (error) {
      return _handleInputPwd(error.message, context);
    });
    // MSXLoading.dismiss();
    if (result != null) {
      Navigator.of(context).pop();
      context.push(MSXPayRouterManifest.JuPayOrderPaymentInfoPage,
          extra: MSXPayPaymentOrderInfoArgs(
              orderModel: MSXPayPaymentOrderModel(orderNo: orderNo),
              isBackHome: true));
      // context.popUntil(MSXPayRouterManifest.juPayHome);
    }
  }

  void refreshUSDTAsset() {
    if (payHomeController == null) {
      try {
        payHomeController =
            MSXPayService.homeController ?? Get.find<MSXPayHomeController>();
      } catch (e) {}
    }
    usdtAsset.value = payHomeController?.assetOverviewModel?.assets
        ?.firstWhereOrNull((e) => e.currency?.toUpperCase() == 'USDT');

    isBalanceSufficientForTransfer.value = _isAmountGreater(
        usdtAsset.value?.availableAmount ?? '0',
        orderModel.value?.cryptoAmount ?? '0');
  }

  bool _isAmountGreater(String amountStr1, String amountStr2) {
    final a = double.tryParse(amountStr1.replaceAll(',', '')) ?? 0.0;
    final b = double.tryParse(amountStr2.replaceAll(',', '')) ?? 0.0;
    return a >= b;
  }

  bool _handleCreateOrderError(BuildContext context, String code) {
    ///金额限制
    final paymentAmountLimitError = 'OTC_JU_PAY_041';
    //支付密码错误 closePayDialog
    var infoContent =
        '${context.l10n().jupay_aeon_pay_amount_limit},${context.l10n().jupay_aeon_please_confirm_amount}';
    if (qrModel.value?.minimumAmount != null &&
        qrModel.value?.maximumAmount != null) {
      infoContent =
          '${context.l10n().jupay_aeon_pay_amount_limit} ${qrModel.value?.minimumAmount?.asThousandsSeparator()}~${qrModel.value?.maximumAmount?.asThousandsSeparator()}${qrModel.value?.currency ?? ''},${context.l10n().jupay_aeon_please_confirm_amount}';
    }

    if (code == paymentAmountLimitError) {
      showBasicDialog(
        title: context.l10n().tips,
        content: infoContent,
        positiveText: context.l10n().jc_i_know,
        context: context,
      );

      return true;
    }
    return false;
  }

  ///处理输入密码错误情况
  bool _handleInputPwd(String code, BuildContext context) {
    ///密码错误
    final psdError = 'OTC_JU_PAY_007';

    ///账号冻结
    final accountFreeze = 'OTC_JU_PAY_006';
    //支付密码错误 closePayDialog
    if (code == psdError) {
      payPasswordKey.currentState
          ?.showErrorMsg(context.l10n().jupay_input_pwd_error_hint);
      return true;
    }
    //冻结
    else if (code == accountFreeze) {
      payPasswordKey.currentState?.closePayDialog();
      showBasicDialog(
        title: context.l10n().jupay_account_frozen,
        content: context.l10n().jupay_account_frozen_24h,
        positiveText: context.l10n().jc_i_know,
        context: context,
      );
      return true;
    }
    payPasswordKey.currentState?.closePayDialog();
    return false;
  }

  @override
  void onClose() {
    super.onClose();
  }
}
