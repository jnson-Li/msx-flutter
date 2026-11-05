import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_model/msx_cexpay_remittance_model.dart';

class MSXPayRemittanceRespository {
  final _msxPay = '/ex/otc/api/app/1_0_0';

  final _fund = '/mock/146/ex/spot/fund/juPay';

  /// 新增收款信息
  String get _addBankCard => '${_msxPay}/fiat/recipient/add';

  ///修改收款信息
  String get _updateBankCard => '${_msxPay}/fiat/recipient/update';

  ///收款列表
  String get _bankCardList => '${_msxPay}/fiat/recipient/list';

  ///获取出金报价
  String get _quoteSell => '${_msxPay}/fiat/order/quote-sell';

  ///创建法币出金订单
  String get _createSell=> '${_msxPay}/fiat/order/create-sell';

  String get _orderDetailById=> '${_msxPay}/fiat/order/info';

  String get _orderDetailByTxId=> '${_msxPay}/fiat/order/info/txId';
  ///获取可绑定的支付方式
  String get _paymentTypeList => '${_msxPay}/fiat/recipient/payment-type-list';
  ///检查是否可创建订单
  String get _checkOrder => '${_msxPay}/fiat/check-create-order';


  Future<bool?> addBankCard(MSXRemittanceModel remittanceModel,ApiErrorHandler? apiErrorHandler) async {
    final result = await MSXRequest().post(path: _addBankCard, data: {
      'lastName': remittanceModel.lastName,
      'firstName':remittanceModel.firstName,
      'accountNumber':remittanceModel.cardNum,
      'city':remittanceModel.city,
      'address':remittanceModel.address,
      'countryCode':remittanceModel.countryCode,
      'bankCode':remittanceModel.bankCode,
       'channelId':remittanceModel.channelId,
      'type':remittanceModel.type,
      'cardBrand':remittanceModel.cardBrand,
      'fiat':remittanceModel.fiat,
      'birthDay':remittanceModel.birthDay,
      'certificateNum':remittanceModel.certificateNum,
    },apiErrorHandler: apiErrorHandler);
    return result != null ? result : null;
  }

  Future<bool?> updateBankCard(MSXRemittanceModel remittanceModel) async {
    final result = await MSXRequest().put(path: _updateBankCard, data: {
      'id':remittanceModel.id,
      'lastName': remittanceModel.lastName,
      'firstName':remittanceModel.firstName,
      'accountNumber':remittanceModel.cardNum,
      'city':remittanceModel.city,
      'address':remittanceModel.address,
      'countryCode':remittanceModel.countryCode,
      'bankCode':remittanceModel.bankCode,
      'channelId':remittanceModel.channelId,
      'type':remittanceModel.type,
      'cardBrand':remittanceModel.cardBrand,
      'fiat':remittanceModel.fiat,
      'birthDay':remittanceModel.birthDay,
      'certificateNum':remittanceModel.certificateNum,
    });
    return result != null ? result : null;
  }
  Future<List<MSXPaymentType>?> getPaymentTypeList(int channelId,String country,String fiat) async {
    final result = await MSXRequest().get(path: _paymentTypeList, queryParameters: {
      'channelId':channelId,
      'country':country,
      'fiat':fiat
    });
    try {
      if (result != null && result is List) {
        return result
            .map((e) => MSXPaymentType.fromJson(e))
            .toList();
      }
    } catch (e) {
      return [];
    }

    return [];
  }

  Future<List<MSXRemittanceModel>?> getBankCards(int? channelId, String? type,String fiat) async {
    final result = await MSXRequest().get(path: _bankCardList, queryParameters: {
      'channelId':channelId,
      'type':type,
      'fiat':fiat,
    });
    try {
      if (result != null && result is List) {
        return result
            .map((e) => MSXRemittanceModel.fromJson(e))
            .toList();
      }
    } catch (e) {
      return [];
    }

    return [];
  }


  Future<MSXQuoteSell?> getQuoteSell(int? channelId, String? fiat,String? crypto,String? cryptoAmount,int? cardId) async {
    final result = await MSXRequest().post(path: _quoteSell, data: {
      'channelId':channelId,
      'fiat':fiat,
      'crypto':crypto,
      'cryptoAmount':cryptoAmount,
      'cardId':cardId
    });
    return result != null ? MSXQuoteSell.fromJson(result) : null;

  }


  Future<MSXCreateSell?> createOrder(int? channelId, String? fiat,String? crypto,String? cryptoAmount,int? cardId,String? faResultId) async {
    final result = await MSXRequest().post(path: _createSell, data: {
      'channelId':channelId,
      'fiat':fiat,
      'crypto':crypto,
      'cryptoAmount':cryptoAmount,
      'cardId':cardId,
      'faResultId':faResultId,

    });
    return result != null ? MSXCreateSell.fromJson(result) : null;

  }

  Future<MSXRemittanceOrderDetail?> getOrderDetailById(String? orderId) async {
    final result = await MSXRequest().get(path: _orderDetailById, queryParameters: {
      'orderId':orderId,
    });
    return result != null ? MSXRemittanceOrderDetail.fromJson(result) : null;

  }

  Future<MSXRemittanceOrderDetail?> getOrderDetailByTxId(String? txId) async {
    final result = await MSXRequest().get(path: _orderDetailByTxId, queryParameters: {
      'txId':txId,
    });
    return result != null ? MSXRemittanceOrderDetail.fromJson(result) : null;
  }
  Future<String?> checkOrder(String? tradeType,int? channelId)async {
    final result = await MSXRequest().get(path: _checkOrder, queryParameters: {
      'tradeType':tradeType,
      'channelId':channelId,

    });
    return result != null ? result : null;
  }
}
