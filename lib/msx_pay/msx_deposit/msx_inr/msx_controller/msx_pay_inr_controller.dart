import 'package:msx/msx_apis/msx_pay/msx_pay_inr_repository.dart';
import 'package:msx/msx_common/msx_base/msx_base_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_deposit/msx_inr/msx_model/msx_pay_inr_order_model.dart';

class MSXPayInrController extends MSXBaseController {
  MSXPayInrController({MSXPayInrRepository? repository})
      : _repository = repository ?? MSXPayInrRepository();

  final MSXPayInrRepository _repository;
  final quote = Rxn<MSXPayInrQuote>();
  final isLoadConfirmOrder = true.obs;

  final canConfirmOrder = false.obs;

  Future<void> loadQuote(
    String? channelCode,
    String? fiat,
    String? fiatAmount,
    String? crypto,
  ) async {
    try {
      quote.value = await _repository.quote(channelCode, fiat, fiatAmount, crypto);
    } finally {
      isLoadConfirmOrder.value = false;
      canConfirmOrder.value = quote.value != null;
    }
  }

  Future<void> createOrder(
    BuildContext context,
    String? channelCode,
    String? fiat,
    String? fiatAmount,
    String? crypto,
  ) async {
    MSXLoading.show();
    final String? paymentUrl;
    try {
      paymentUrl = await _repository.createOrder(channelCode, fiat, fiatAmount, crypto);
    } finally {
      MSXLoading.dismiss();
    }
    if (!context.mounted || paymentUrl == null || paymentUrl.isEmpty) return;
    context.popHybrid();
    pushToWebView(url: paymentUrl);
  }
}
