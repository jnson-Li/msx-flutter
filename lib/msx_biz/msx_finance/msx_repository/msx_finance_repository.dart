import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXFinanceRepository {

  String get _oneClick => '/ex/spot/order/finance/one-click';

  ///  分页查询理财订单列表
  ///  每页 30
  ///  page 从 1 开始
  Future<MSXOrderListResp?> getOrders({
    required String productType,
    required int page,
    String? financeOrderType,
    String? currencyId,
    int? startTime,
    int? endTime,
  }) async {
    var params = {
      "page": page,
      "limit": 30,
      "direction": "NEXT",
    };
    if (productType == "HASH_RATE") {
      params["category"] = productType;
    } else {
      params["productType"] = productType;
    }
    if (financeOrderType != null) {
      params["financeOrderType"] = financeOrderType;
    }
    if (currencyId != null) {
      params["currencyId"] = currencyId;
    }
    if (startTime != null) {
      params["startTime"] = startTime;
    }
    if (endTime != null) {
      params["endTime"] = endTime;
    }
    final resultJson = await MSXRequest()
        .get(path: "/ex/spot/balance/finance/order", queryParameters: params);
    return resultJson == null ? null : MSXOrderListResp.fromJson(resultJson);
  }

  ///  获取用户持仓 币种维度
  Future<List<MSXFinancialPositionCurrencyResp>> getPositionCurrency() async {
    final resultJson = await MSXRequest().get(path: "/ex/spot/balance/finance/position-currency");
    if (resultJson == null) {
      return [];
    } else {
      return (resultJson as List).map((e) => MSXFinancialPositionCurrencyResp.fromJson(e)).toList();
    }
  }

  ///  获取用户持仓 产品维度
  Future<List<MSXFinancialPositionProductResp>> getPositionProduct() async {
    final resultJson = await MSXRequest().get(path: "/ex/spot/balance/finance/position-product");
    if (resultJson == null) {
      return [];
    } else {
      return (resultJson as List).map((e) => MSXFinancialPositionProductResp.fromJson(e)).toList();
    }
  }

  ///  获取用户持仓明细
  Future changePositionAutoSubscribe(String productId,
      {required bool enable}) async {
    final resultJson = await MSXRequest().post(
        path: "/ex/spot/order/finance/auto-subscribe",
        data: {"productId": productId, "enabled": enable});
    return resultJson;
  }

  ///  获取用户持仓明细
  Future<MSXPositionDetailResp?> getPositionDetail(String positionId) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/spot/balance/finance/position-detail",
        queryParameters: {"positionId": positionId});
    return resultJson == null ? null : MSXPositionDetailResp.fromJson(resultJson);
  }

  ///  赎回 理财
  Future positionOrderRedeem(
      String positionId, String productId, num amount, String currency) async {
    final resultJson =
        await MSXRequest().post(path: "/ex/spot/order/finance/order", data: {
      "positionId": positionId,
      "bizId": DateTime.now().millisecondsSinceEpoch,
      "productId": productId,
      "type": "REDEEM",
      "amount": amount,
      "currency": currency
    });
    return resultJson;
  }

  ///一键理财开关
  Future<bool> getOneClick() async {
    final resultJson =
        await MSXRequest().get(path: _oneClick);
    return resultJson is bool ? resultJson : false;
  }

  /// 一键理财
  Future<bool> setOneClick(bool enabled) async {
    final resultJson = await MSXRequest().post(
        path: _oneClick, data: {'enabled': enabled});
    return resultJson is bool ? resultJson : false;
  }
}
