import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

enum MSXThirdPayTradeType {
  all(''),
  buy('buy'),
  sell('sell');

  const MSXThirdPayTradeType(this.value);
  final String value;

  static MSXThirdPayTradeType? fromString(dynamic value) =>
      MSXThirdPayTradeType.values
          .firstWhereOrNull((element) => element.value == value);
}

enum MSXThirdPayStatus {
  all(''),
  //待支付
  PENDING('pending'),
  //已完成
  COMPLETED('completed'),
  //失败
  FAILED('failed');



  const MSXThirdPayStatus(this.value);
  final String value;

  static MSXThirdPayStatus? fromString(dynamic value) =>
      MSXThirdPayStatus.values
          .firstWhereOrNull((element) => element.value == value);
}


class MSXPayRepository {
  /// 获取支付渠道配置接口
  static String channelsPath = '/ex/spot/payment/public/channels';

  ///获取报价单
  static String qutoOrderPath = '/ex/spot/payment/quote';

  ///订单限制接口
  static String orderLimitPath = '/ex/spot/payment/public/limit';

  ///buy order接口
  static String orderBuyPath = '/ex/spot/payment/order/buy';

  ///sell order接口
  static String orderSellPath = '/ex/spot/payment/order/sell';

  Future<List<MSXPayFiatModel>> getThirdPayFiatList(MSXThirdPayTradeType type) async {
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/public/fiats',
        queryParameters: {'tradeType': type.value});
    if (requestJson is List) {
      final list = requestJson.map((e) => MSXPayFiatModel.fromJson(e)).toList();

      for (int i = 0; i < list.length; i++) {
        MSXPayFiatModel model = list[i];
        //CNY强制绿色
        if(model.id==1){
          model.colorCode="#00C19A";
        }else {
          model.colorCode = colorCodes[i % 5];
        }
      }
      return list;
    }
    return [];
  }

  /**
   * 第三方买币 法币列表(新)
   */
  Future<List<MSXPayFiatModelSelector>> getThirdPayFiatListSelector() async {
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/selector/fiats');
    if (requestJson is List) {
      final list = requestJson.map((e) => MSXPayFiatModelSelector.fromJson(e)).toList();

      return list;
    }
    return [];
  }

  /**
   * 第三方买币 加密货币列表(新)
   */
  Future<List<MSXPayCryptosModelSelector>> getThirdPayCryptosListSelector() async {
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/selector/cryptos');
    if (requestJson is List) {
      final list = requestJson.map((e) => MSXPayCryptosModelSelector.fromJson(e)).toList();
      return list;
    }
    return [];
  }

  Future<MSXThirdPayOrderDetail> getThirdPayOrderDetail(String orderId) async{
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/orders/${orderId}',);

    return MSXThirdPayOrderDetail.fromJson(requestJson);
  }


  Future<List<MSXPayCryptosModel>> getThirdPayCryptosList(
      MSXThirdPayTradeType type) async {
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/public/cryptos',
        queryParameters: {'tradeType': type.value});
    if (requestJson is List) {
      final list = requestJson.map((e) => MSXPayCryptosModel.fromJson(e)).toList();
      return list;
    }
    return [];
  }

  Future<List<MSXPayMethodsModel>> getThirdPayMethodsList(
      MSXThirdPayTradeType type, String fiat, String crypto) async {
    final requestJson = await MSXRequest().get(
        path: '/ex/spot/payment/public/methods',
        queryParameters: {
          'tradeType': type.value,
          'fiat': fiat,
          'crypto': crypto
        });
    if (requestJson is List) {
      final list = requestJson.map((e) => MSXPayMethodsModel.fromJson(e)).toList();

      return list;
    }
    return [];
  }

  Future<MSXPayLimitModel> getPayLimit(MSXThirdPayTradeType type, String fiatId,
      String cryptoId, String methodId) async {
    final requestJson = await MSXRequest()
        .get(path: '/ex/spot/payment/public/limit', queryParameters: {
      'tradeType': type.value,
      'fiatId': fiatId,
      'cryptoId': cryptoId,
      'methodId': methodId
    });

    return MSXPayLimitModel.fromJson(requestJson);
  }

  Future<List<MSXPayChannelModel>> getBestPlan(Map<String, String> params) async {
    final requestJson = await MSXRequest()
        .get(path: '/ex/spot/payment/best-plan', queryParameters: params);
    if (requestJson is List) {
      return requestJson.map((e) => MSXPayChannelModel.fromJson(e)).toList();
    }

    return [];
  }


  Future<MSXEstimatedQuotation> getEstimatedQuotation(Map<String, String> params) async{
    final requestJson = await MSXRequest()
        .get(path: '/ex/spot/payment/public/pre/quote', queryParameters: params);
    return MSXEstimatedQuotation.fromJson(requestJson);
  }

  Future<List<MSXPayChannelConfigModel>> getChannelConfig(String tradeType) async {
    final requestJson =
        await MSXRequest().get(path: channelsPath, queryParameters: {
      'tradeType': tradeType,
    });
    if (requestJson is List) {
      return requestJson.map((e) => MSXPayChannelConfigModel.fromJson(e)).toList();
    }

    return [];
  }

  Future<MSXPayChannelOrderInfoModel> getOrderInfo(
      Map<String, String> params) async {
    final requestJson =
        await MSXRequest().get(path: qutoOrderPath, queryParameters: params);

    return MSXPayChannelOrderInfoModel.fromJson(requestJson);
  }

  Future<MSXPayOrderLimit> getOrderLimit(
      String fiatId, String cryptoId, String methodId) async {
    final requestJson = await MSXRequest().get(
        path: orderLimitPath,
        queryParameters: {
          'fiatId': fiatId,
          'cryptoId': cryptoId,
          'methodId': methodId
        });
    return MSXPayOrderLimit.fromJson(requestJson);
  }

  Future<dynamic> createOrder(
      Map<String, String> params, MSXThirdPayTradeType tradeType) async {
    String path = orderBuyPath;
    if (tradeType == MSXThirdPayTradeType.sell) {
      path = orderSellPath;
    }
    final requestJson = await MSXRequest().post(path: path, data: params);

    return requestJson;
  }
}
