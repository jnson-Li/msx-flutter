import 'package:dio/dio.dart' as dio;
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_card_model.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_info_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';

class MSXPayKrwRepository {
  static const String CHANNEL_CODE = 'ALCHEMY';

  static const String CHANNEL_CODE_CV = 'CV';

  static const String CHANNEL_CODE_ALCHEMY_INDIA="ALCHEMY_INDIA";


  final _msxPay = '/ex/otc/api/app/1_0_0';

  String get _krwAddBankCard => '${_msxPay}/fiat/bank-card/add';

  String get _krwBankInfoList => '${_msxPay}/fiat/bank-dict/list';

  String get _krwBankCardList => '${_msxPay}/fiat/bank-card/list';

  String get _krwDelBankCard => '${_msxPay}/fiat/bank-card/delete';

  String get _krwVerifyCode => '${_msxPay}/fiat/bank-card/verify-code';

  String get _krwOrderDetail => '${_msxPay}/fiat/order/info';

  ///下单校验
  String get _preCheck => '${_msxPay}/fiat/order/pre-check';

  ///汇率查询
  String get _quote => '${_msxPay}/fiat/order/quote';

  ///用户支付
  String get _createOrder => '${_msxPay}/fiat/order/create';

  ///确认支付
  String get _confirmOrder => '${_msxPay}/fiat/order/confirm';

  ///订单取消
  String get _canelOrder => '${_msxPay}/fiat/order/cancel';

  String get _uploadReceipt => '${_msxPay}/fiat/order/upload-receipt';

  ///订单详情
  String get _orderDetail => '${_msxPay}/fiat/order/info';
}

extension MSXPayKrwRequest on MSXPayKrwRepository {
  Future<bool?> addBankCard({
    String channelCode = MSXPayKrwRepository.CHANNEL_CODE,
    required String bankName,
    required String bankCode,
    required String bankAccount,
    required String city,
    required String address,
  }) async {
    try {
      final result = await MSXRequest().post(
        path: _krwAddBankCard,
        data: {
          'channelCode': channelCode,
          'bankName': bankName,
          'bankCode': bankCode,
          'bankAccount': bankAccount,
          'city': city,
          'address': address,
        },
      );

      if (result != null) {
        return result['activeStatus'];
      } else {
        return null;
      }
    } catch (e, s) {
      return null;
    }
  }

  Future<bool> delBankCard({
    required int id,
    String channelCode = MSXPayKrwRepository.CHANNEL_CODE,
  }) async {
    try {
      final result = await MSXRequest().post(
        path: _krwDelBankCard,
        data: {
          'channelCode': channelCode,
          'id': id,
        },
      );
      if (result != null) {
        return result;
      } else {
        return false;
      }
    } catch (e, s) {
      return false;
    }
  }

  Future<bool> verifyCodeBankCard({
    required String bankAccount,
    required String code,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    try {
      final result = await MSXRequest().post(
        path: _krwVerifyCode,
        data: {
          'channelCode': MSXPayKrwRepository.CHANNEL_CODE,
          'bankAccount': bankAccount,
          'verifyCode': code,
        },
        apiErrorHandler: (e) {
          return apiErrorHandler == null ? false : apiErrorHandler.call(e);
        },
      );
      if (result != null) {
        return result;
      } else {
        return false;
      }
    } catch (e, s) {
      return false;
    }
  }

  Future<List<MSXPayKrwBankInfoModel>> fetchBankInfoList({
    String bankName = '',
    String channelCode = MSXPayKrwRepository.CHANNEL_CODE,
  }) async {
    try {
      final result = await MSXRequest().post(
        path: _krwBankInfoList,
        data: {
          'bankName': bankName,
          'channelCode': channelCode,
        },
      );
      if (result != null && result is List) {
        return result.map((e) => MSXPayKrwBankInfoModel.fromJson(e)).toList();
      }
      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<MSXPayKrwBankCardModel>> fetchBankCardList(
      {String channelCode = MSXPayKrwRepository.CHANNEL_CODE}) async {
    final result = await MSXRequest().post(path: _krwBankCardList, data: {
      'channelCode': channelCode,
    });
    try {
      if (result != null && result is List) {
        return result.map((e) => MSXPayKrwBankCardModel.fromJson(e)).toList();
      }
    } catch (e) {
      return [];
    }
    return [];
  }

  Future<MSXPayOrderModel?> fetchKrwOrderInfo(String txId) async {
    try {
      final result = await MSXRequest().post(path: _krwOrderDetail, data: {
        'channelCode': MSXPayKrwRepository.CHANNEL_CODE,
        'txId': txId,
      });
      return result != null ? MSXPayOrderModel.fromJson(result) : null;
    } catch (e) {
      return null;
    }
  }

  Future<bool?> uploadKrwOrderReceipted(String orderId, String receiptUrls, String message,
      {String channelCode = MSXPayKrwRepository.CHANNEL_CODE}) async {
    try {
      final result = await MSXRequest().post(path: _uploadReceipt, data: {
        'channelCode': channelCode,
        'orderId': orderId,
        'receiptUrls': receiptUrls,
        'message': message,
      });
      return result != null ? true : null;
    } catch (e) {
      return null;
    }
  }

  // update file
  Future<String?> upLoadFile({
    required String filePath,
    required String orderId,
    String? filename,
    dio.ProgressCallback? onSendProgress,
  }) async {
    Map<String, dynamic> map = {};
    map['file'] = await dio.MultipartFile.fromFile(filePath, filename: filename);

    final result = await MSXRequest().upload(
      path: '$_msxPay/upload-order-file',
      queryParameters: {'orderId': orderId},
      formData: dio.FormData.fromMap(map),
    );
    try {
      if (result is Map) {
        return result['fileUrl'];
      } else if (result is String) {
        return result;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<String?> preCheck(String channelCode) async {
    final result = await MSXRequest().post(path: _preCheck, data: {
      'channelCode': channelCode,
    });
    return result != null ? result : null;
  }

  Future<MSXPayKrwModel?> quote(
      String? channelCode, String? fiat, String? fiatAmount, String? crypto) async {
    final result = await MSXRequest().post(path: _quote, data: {
      'channelCode': channelCode,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'crypto': crypto,
    });
    return result != null ? MSXPayKrwModel.fromJson(result) : null;
  }

  Future<MSXCreateOrder?> createOrder(
      String? channelCode, String? fiat, String? fiatAmount, String? crypto, int? cardId) async {
    final result = await MSXRequest().post(path: _createOrder, data: {
      'channelCode': channelCode,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'crypto': crypto,
      'cardId': cardId,
    });
    return result != null ? MSXCreateOrder.fromJson(result) : null;
  }

  Future<bool?> confirmOrder(String? txId, String? channelCode) async {
    final result = await MSXRequest().post(path: _confirmOrder, data: {
      'txId': txId,
      'channelCode': channelCode,
    });
    return result != null ? result : null;
  }

  Future<bool?> canelOrder(String? txId, String? channelCode) async {
    final result = await MSXRequest().post(path: _canelOrder, data: {
      'txId': txId,
      'channelCode': channelCode,
    });
    return result != null ? result : null;
  }

  Future<MSXPayOrderModel?> orderDetail(String? txId, String? channelCode) async {
    final result = await MSXRequest().post(path: _orderDetail, data: {
      'txId': txId,
      'channelCode': channelCode,
    });
    return result != null ? MSXPayOrderModel.fromJson(result) : null;
  }
}
