import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_pay/msx_deposit/msx_inr/msx_model/msx_pay_inr_order_model.dart';

class MSXPayInrRepository {
  static const _orderPath = '/ex/otc/api/app/1_0_0/fiat/order';

  Future<MSXPayInrQuote?> quote(
    String? channelCode,
    String? fiat,
    String? fiatAmount,
    String? crypto,
  ) async {
    final result = await MSXRequest().post(path: '$_orderPath/quote', data: {
      'channelCode': channelCode,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'crypto': crypto,
    });
    return result == null ? null : MSXPayInrQuote.fromJson(result);
  }

  Future<String?> createOrder(
    String? channelCode,
    String? fiat,
    String? fiatAmount,
    String? crypto,
  ) async {
    final result = await MSXRequest().post(path: '$_orderPath/create', data: {
      'channelCode': channelCode,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'crypto': crypto,
      'cardId': null,
    });
    return result?['paymentUrl'] as String?;
  }
}
