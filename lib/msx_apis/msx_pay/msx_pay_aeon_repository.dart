import 'package:msx/msx_pay/msx_aeon/msx_model/msx_pay_aeon_order_model.dart';
import 'package:msx/msx_pay/msx_aeon/msx_model/msx_pay_aeon_qr_model.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXPayAeonRepository {
  final _MSXPay = '/ex/otc/api/app/1_0_0';

  String get _parseAeonCode => '${_MSXPay}/qr/parseCode/aeon';

  String get _createQrCodeOrder => '${_MSXPay}/qr/createQrCodeOrder';

  String get _aeonPay => '${_MSXPay}/qr/pay';
}

extension MSXPayAeonRequest on MSXPayAeonRepository {
  Future<MSXPayAeonQrModel?> parseAeonCode(String qrCode) async {
    try {
      final result = await MSXRequest().post(path: _parseAeonCode, data: {
        'qrCode': qrCode,
      });
      return result != null ? MSXPayAeonQrModel.fromJson(result) : null;
    } catch (e) {
      return null;
    }
  }

  Future<MSXPayAeonOrderModel?> createQrCodeOrder(
      String amount, String codeId, ApiErrorHandler? apiErrorHandler) async {
    try {
      final result = await MSXRequest().post(
          path: _createQrCodeOrder,
          data: {
            'amount': amount,
            'codeId': codeId,
          },
          apiErrorHandler: apiErrorHandler);
      return result != null ? MSXPayAeonOrderModel.fromJson(result) : null;
    } catch (e) {
      return null;
    }
  }

  Future<MSXPayAeonOrderModel?> aeonPay(String orderNo, String paymentPin,
      ApiErrorHandler? apiErrorHandler) async {
    try {
      final result = await MSXRequest().post(
          path: _aeonPay,
          data: {
            'orderNo': orderNo,
            'paymentPin': paymentPin,
          },
          apiErrorHandler: apiErrorHandler);
      return result != null ? MSXPayAeonOrderModel.fromJson(result) : null;
    } catch (e) {
      return null;
    }
  }
}
