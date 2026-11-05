import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_detail_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_card_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_limit_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_receive_qr_code_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_setting_password.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';

class MSXPayRepository {
  final _msxPay = '/ex/otc/api/app/1_0_0';

  final _fund = '/mock/146/ex/spot/fund/juPay';

  /// 查询支付限额
  String get _getPaymentSettings => '${_msxPay}/getPaymentSettings';

  /// 获取用户资金账户余额
  String get _balance => '${_msxPay}/balance';

  /// 创建收款码
  String get _createReceive => '${_msxPay}/create/receive';

  ///设置支付密码
  String get _settingPayPassword => '${_msxPay}/pin';

  ///check if the user has set a password
  String get _CheckUserHasPassword => '${_msxPay}/isPin';

  ///
  String get _userFrozenStatus => '${_msxPay}/frozen/status';

  ///
  String get _transferRecord => '${_msxPay}/history';

  String get _historyDetail => '${_msxPay}/history/detail';

  String get _transfer => '${_msxPay}/transfer';

  String get _scanQrPayment => '${_msxPay}/create';

  String get _parseQR => '${_msxPay}/parse';

  String get _setPaymentPriority => '${_msxPay}/setPaymentPriority';

  /// 获取用户资金账户余额
  String get _getAccountBalance => '$_msxPay}/balance';

  ///jupay支持的币种
  String get _getMSXPayCoins => '${_fund}/compat/coins';

  ///fiat 获取卡片列表
  String get _getFiatCards => '${_msxPay}/fiat/card/list';

  ///fiat 删除卡片
  String get _delFiatCard => '${_msxPay}/fiat/card/delete';

  //入金订单列表
  String get _getFiatOrderLists => '${_msxPay}/fiat/order/list';

  //入金订单详情
  String get _getFiatOrderInfo => '${_msxPay}/fiat/order/info';

  //通过交易id 查询入金订单信息
  String get _getFiatOrderByTxId => '${_msxPay}/fiat/order/info/txId';

  ///获取支持的数币与法币
  String get _currency => '${_msxPay}/fiat/config/currency';

  ///根据法币及数币获取渠道列表
  String get _channels => '${_msxPay}/fiat/config/channels';

  ///获取卡片列表
  String get _bankCardList => '${_msxPay}/fiat/card/list';

  ///删除卡片
  String get _deletebankCard => '${_msxPay}/fiat/card/delete';

  ///获取添加卡片页面地址
  String get _getBindBankCardUrl => '${_msxPay}/fiat/card/get-add-url';

  ///获取法币入金订单预估报价
  String get _quoteBuy => '${_msxPay}/fiat/order/quote-buy';

  ///创建订单
  String get _createOrderSavo => '${_msxPay}/fiat/order/create-buy';

  ///payment order list
  String get _paymentOrderList => '${_msxPay}/jupay-order/list';

  ///payment order detail by orderNo
  String get _paymentOrderDetail => '${_msxPay}/jupay-order/detail';

  ///payment order detail by TxId
  String get _paymentOrderDetailByTxId => '${_msxPay}/jupay-order/detailByTxId';

  ///资金流水新接口
  String get _accountFundHistory => '${_msxPay}/accountFundHistory';

  String get _accountFundDetail => '${_msxPay}/accountFundHistory/detail';
}

extension MSXPayRequest on MSXPayRepository {
  Future<MSXPayPaymentLimitModel?> getPaymentSettings() async {
    final result = await MSXRequest().get(path: _getPaymentSettings);
    return result != null ? MSXPayPaymentLimitModel.fromJson(result) : null;
  }

  Future<MSXPayAssetOverviewModel?> balance() async {
    try {
      final result = await MSXRequest().get(path: _balance);
      return result != null ? MSXPayAssetOverviewModel.fromJson(result) : null;
    } catch (e) {
      return null;
    }
  }

  Future<MSXPayReceiveQrCodeModel?> createPaymentQrCode({
    required String currency,
    String? amount,
    int? expireMinutes,
    int? qrCodeType,
    int? paymentMethodId,
    String? remark,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final result = await MSXRequest().post(
        path: _createReceive,
        data: {
          'currency': currency,
          if (amount != null) 'amount': amount.replaceAll(",", ""),
          if (expireMinutes != null) 'expireMinutes': expireMinutes,
          if (qrCodeType != null) 'qrCodeType': qrCodeType,
          if (paymentMethodId != null) 'paymentMethodId': paymentMethodId,
          if (remark != null) 'remark': remark,
        },
        apiErrorHandler: (e) {
          return apiErrorHandler == null ? false : apiErrorHandler.call(e);
        });
    return result != null ? MSXPayReceiveQrCodeModel.fromJson(result) : null;
  }

  Future<MSXSettingPassword?> requestSettingPayPassword(String pin, String faResultId) async {
    final result = await MSXRequest().post(path: _settingPayPassword, data: {
      'pin': pin,
      'faResultId': faResultId,
    });
    return result != null ? MSXSettingPassword.fromJson(result) : null;
  }

  Future<bool?> checkUserHasPassword() async {
    dynamic result;
    try {
      result = await MSXRequest().post(
        path: _CheckUserHasPassword,
        data: {},
      );
    } catch (e) {
      result = null;
    }
    if (result == null) return null;
    final hasPaymentPin = result['hasPaymentPin'] == '1';
    return hasPaymentPin;
  }

  Future<bool?> checkUserFrozenStatus() async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        path: _userFrozenStatus,
      );
    } catch (e) {
      result = {'isFrozen': false}; // 或 null，看你业务需求
    }
    return result != null ? result['isFrozen'] == true : null;
  }

  Future<MSXPayTransactionModel?> fetchHistoryDetail(String txId) async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"txId": txId},
        path: _historyDetail,
      );
    } catch (e) {
      // 接口出错，返回 null
      result = null;
    }

    return result != null ? MSXPayTransactionModel.fromJson(result) : null;
  }

  Future<MSXPayTransactionModel?> fetchAccountFundDetail(int? id, String? txId) async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {
          if (id != null) 'id': id,
          if (txId != null) 'txId': txId,
        },
        path: _accountFundDetail,
      );
    } catch (e) {
      // 接口出错，返回 null
      result = null;
    }

    return result != null ? MSXPayTransactionModel.fromJson(result) : null;
  }

  Future<List<MSXPayTransactionModel>> fetchTransferRecord({
    int? txType, // 可选 1-扫码付款 2-扫码收款 3-转账 4-充值 5-理财申购 6-理财赎回
    String? currency,
    int? status, // 1-处理中 2-成功 3-失败
    int? startTime, // 格式：20230601123456
    int? endTime,
    int page = 1,
    int pageSize = 20,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      if (txType != null) 'txType': txType,
      if (currency != null) 'currency': currency,
      if (status != null) 'status': status,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      'pageIndex': page,
      'pageSize': pageSize,
    };

    final result = await MSXRequest().post(
      path: _transferRecord,
      data: data,
      apiErrorHandler: (e) => apiErrorHandler?.call(e) ?? false,
    );

    try {
      if (result != null && result['items'] is List) {
        return (result['items'] as List).map((e) => MSXPayTransactionModel.fromJson(e)).toList();
      }
    } catch (e) {
      return [];
    }

    return [];
  }

  Future<List<MSXPayTransactionModel>> fetchAccountFundHistory({
    int? txType, // 可选 1-扫码付款 2-扫码收款 3-转账 4-充值 5-理财申购 6-理财赎回
    List<int>? subTxTypes,
    String? currency,
    int? status, // 1-处理中 2-成功 3-失败
    int? startTime, // 格式：20230601123456
    int? endTime,
    int page = 1,
    int pageSize = 20,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      if (txType != null) 'txType': txType,
      if (subTxTypes != null) 'subTxTypes': subTxTypes,
      if (currency != null) 'currency': currency,
      if (status != null) 'status': status,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      'pageIndex': page,
      'pageSize': pageSize,
    };

    final result = await MSXRequest().post(
      path: _accountFundHistory,
      data: data,
      apiErrorHandler: (e) => apiErrorHandler?.call(e) ?? false,
    );

    try {
      if (result != null && result['items'] is List) {
        return (result['items'] as List).map((e) => MSXPayTransactionModel.fromJson(e)).toList();
      }
    } catch (e) {
      return [];
    }

    return [];
  }

  Future<MSXPayTransactionModel?> createTransferOrder({
    required int toUserId,
    required String currency,
    required String amount,
    required String paymentPin,
    required int recipientType,
    String? remark,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      'toUserId': toUserId,
      'currency': currency,
      'amount': amount.replaceAll(",", ""),
      'paymentPin': paymentPin,
      'recipientType': recipientType,
      if (remark != null) 'remark': remark,
    };

    final result = await MSXRequest().post(
      path: _transfer, // 你实际接口路径
      data: data,
      apiErrorHandler: (e) {
        return apiErrorHandler == null ? false : apiErrorHandler.call(e);
      },
    );

    if (result == null) return null;
    return MSXPayTransactionModel.fromJson(result);
  }

  Future<bool?> setPaymentPriority({
    required List<String> priorityList,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      'priorityList': priorityList,
    };

    final result = await MSXRequest().post(
      path: _setPaymentPriority,
      data: data,
      apiErrorHandler: (e) {
        return apiErrorHandler == null ? false : apiErrorHandler.call(e);
      },
    );
    // Luka.Y-RD 2025-0830 : 接口没异常就是成功
    return true;
  }

  Future<MSXPayTransactionModel?> createScanPayOrder({
    required String qrcodeId,
    required String currency,
    required String amount,
    required String paymentPin,
    String? remark,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      'qrcodeId': qrcodeId,
      'currency': currency,
      'amount': amount.replaceAll(",", ""),
      'paymentPin': paymentPin,
      if (remark != null) 'remark': remark,
    };

    final result = await MSXRequest().post(
      path: _scanQrPayment, // 你实际接口路径
      data: data,
      apiErrorHandler: (e) {
        return apiErrorHandler == null ? false : apiErrorHandler.call(e);
      },
    );

    if (result == null) return null;
    return MSXPayTransactionModel.fromJson(result);
  }

  Future<MSXPayQrResultModel?> parseQR({
    required String qrCodeId,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      'qrCodeId': qrCodeId,
    };

    final result = await MSXRequest().post(
      path: _parseQR, // 你实际接口路径
      data: data,
      apiErrorHandler: (e) {
        return apiErrorHandler == null ? false : apiErrorHandler.call(e);
      },
    );

    if (result == null) return null;
    return MSXPayQrResultModel.fromJson(result);
  }

  Future<MSXFundAssets?> requestAccountBalance() async {
    final result = await MSXRequest().get(path: _balance);
    return result != null ? MSXFundAssets.fromJson(result) : null;
  }

  /// ========== SAVO MSXAPI ============
  Future<List<MSXPayCardModel>?> getFiatCards(String? channelId, String? currency) async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"channelId": channelId, 'currency': currency},
        path: _getFiatCards,
      );
    } catch (e) {
      // 接口出错，返回 null
      result = null;
    }
    if (result != null && result is List) {
      return result.map((e) => MSXPayCardModel.fromJson(e)).toList();
    }
    return null;
  }

  Future<bool> delFiatCards(int? id) async {
    dynamic result;
    try {
      result = await MSXRequest().post(
        data: {"id": id},
        path: _delFiatCard,
      );
    } catch (e) {
      result = null;
    }
    if (result != null && result is Map) {
      try {
        return result['success'];
      } catch (e) {
        return false;
      }
    }
    return false;
  }

  Future<MSXPayOrderModel?> getFiatOrderInfo(String orderId,
      {bool? usePostMethod, String? txId}) async {
    if (usePostMethod == true) {
      return getFiatOrderInfoByPost(txId ?? "");
    }
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"orderId": orderId},
        path: _getFiatOrderInfo,
      );
    } catch (e) {
      result = null;
    }
    if (result != null) {
      try {
        return MSXPayOrderModel.fromJson(result);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<MSXPayOrderModel?> getFiatOrderInfoByPost(String txId) async {
    dynamic result;
    try {
      result = await MSXRequest().post(
        data: {"txId": txId},
        path: _getFiatOrderInfo,
      );
    } catch (e) {
      result = null;
    }
    if (result != null) {
      try {
        return MSXPayOrderModel.fromJson(result);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<MSXPayOrderModel?> getFiatOrderInfoByTxId(String txId,
      {bool? usePostMethod}) async {
    if (usePostMethod == true) {
      return getFiatOrderInfoByPost(txId);
    }
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"txId": txId},
        path: _getFiatOrderByTxId,
      );
    } catch (e) {
      result = null;
    }
    if (result != null) {
      try {
        return MSXPayOrderModel.fromJson(result);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// buy or sell order list
  Future<List<MSXPayOrderModel>> fetchOrderRecordList({
    int? startTime, // 1-处理中 2-成功 3-失败
    int? endTime, // 格式：20230601123456
    String? status,
    String? tradeType,
    int page = 1,
    int pageSize = 20,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      if (status != null) 'status': status,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      if (tradeType != null) 'tradeType': tradeType,
      'page': page,
      'size': pageSize,
    };
    final result = await MSXRequest().post(
      path: _getFiatOrderLists,
      data: data,
      apiErrorHandler: (e) => apiErrorHandler?.call(e) ?? false,
    );

    if (result != null && result is List) {
      return result.map((e) => MSXPayOrderModel.fromJson(e)).toList();
    }
    return [];
  }

  //payment order list
  //// 交易类型:1付款,2收款
  // private Integer txType;
  //
  // //订单状态: PENDING-待处理, SUCCESS-成功, FAIL-失败, PROCESSING-处理中
  // private String state;
  Future<List<MSXPayPaymentOrderModel>> fetchPaymentOrderRecordList({
    int? startTime,
    int? endTime, // 格式：20230601123456
    String? status,
    int? txType,
    int page = 1,
    int pageSize = 20,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final data = {
      if (txType != null) 'txType': txType,
      if (status != null) 'state': status,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      'pageIndex': page,
      'indexSize': pageSize,
    };
    final result = await MSXRequest().get(
      path: _paymentOrderList,
      queryParameters: data,
      apiErrorHandler: (e) => apiErrorHandler?.call(e) ?? false,
    );

    final items = result?['items'];
    if (items is List) {
      return items.map((e) => MSXPayPaymentOrderModel.fromJson(e)).toList();
    } else {
    }
    return [];
  }

  Future<MSXPayPaymentOrderDetailModel?> getPaymentOrderInfo(String orderNo) async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"orderNo": orderNo},
        path: _paymentOrderDetail,
      );
    } catch (e) {
      result = null;
    }
    if (result != null) {
      try {
        return MSXPayPaymentOrderDetailModel.fromJson(result);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<MSXPayPaymentOrderDetailModel?> getPaymentOrderInfoByTxId(String txId) async {
    dynamic result;
    try {
      result = await MSXRequest().get(
        queryParameters: {"txId": txId},
        path: _paymentOrderDetailByTxId,
      );
    } catch (e) {
      result = null;
    }
    if (result != null) {
      try {
        return MSXPayPaymentOrderDetailModel.fromJson(result);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<List<MSXSavoCrypto>?> currency(String type, {String? tradeType}) async {
    final result = await MSXRequest().get(
      queryParameters: {"type": type, "tradeType": tradeType},
      path: _currency,
    );
    var list = (result as List).map((e) => MSXSavoCrypto.fromJson(e)).toList();
    if (type == '1') {
      var spotList = MSXCurrencyConfigRepository().getAllCurrencyConfig();
      for (int i = 0; i < list.length; i++) {
        MSXSavoCrypto crypto = list[i];
        String currency = crypto.currency?.toString().toLowerCase() ?? "";
        MSXCurrencyConfig? item =
            spotList?.firstWhereOrNull((element) => element.currency?.toString() == currency);
        crypto.iconUrl = item?.logo;
      }
    }
    return list;
  }

  Future<List<MSXSavoChannels>?> channels(String fiat, String crypto, {String? tradeType}) async {
    final result = await MSXRequest().get(
      queryParameters: {"fiat": fiat, "crypto": crypto, "tradeType": tradeType},
      path: _channels,
    );
    return (result as List).map((e) => MSXSavoChannels.fromJson(e)).toList();
  }

  Future<MSXSavoBindBankCard?> getBindCardUrl(int channelId, String? returnUrl) async {
    final result = await MSXRequest().post(
      path: _getBindBankCardUrl,
      data: {"channelId": channelId, "returnUrl": returnUrl},
    );
    return result != null ? MSXSavoBindBankCard.fromJson(result) : null;
  }

  Future<MSXSavoPayLimit?> quoteBuy(
      int? cardID, int? channelId, String? fiat, String? fiatAmount, String? crypto) async {
    final result = await MSXRequest().post(
      data: {
        "cardId": cardID,
        "channelId": channelId,
        "fiat": fiat,
        'fiatAmount': fiatAmount,
        'crypto': crypto
      },
      path: _quoteBuy,
    );
    return result != null ? MSXSavoPayLimit.fromJson(result) : null;
  }

  Future<List<MSXSavoBankCard>?> bankCardList(int? channelId) async {
    final result = await MSXRequest().get(
      queryParameters: {
        "channelId": channelId,
      },
      path: _bankCardList,
    );
    return (result as List).map((e) => MSXSavoBankCard.fromJson(e)).toList();
  }

  Future<bool?> delBankCard(int? id) async {
    final result = await MSXRequest().post(
      data: {"id": id},
      path: _deletebankCard,
    );
    return result != null ? result['success'] : null;
  }

  Future<MSXSavoCreateOrder?> createSavoOrder(String? fiatAmount, String? fiat, String? crypto,
      int? channelId, int? cardId, String? returnUrl) async {
    final result = await MSXRequest().post(
      data: {
        "fiatAmount": fiatAmount,
        "fiat": fiat,
        "crypto": crypto,
        "channelId": channelId,
        "cardId": cardId,
        "returnUrl": returnUrl
      },
      path: _createOrderSavo,
    );
    return result != null ? MSXSavoCreateOrder.fromJson(result) : null;
  }
}
