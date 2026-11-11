import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

class MSXSpotFundsHistoryRepository {
  MSXSpotFundsHistoryRepository({MSXRequest? request}) : _request = request;

  // 成交列表请求可注入客户端，用于校验币币与 RWA 的接口路径。
  final MSXRequest? _request;

  String get _balance => "/ex/spot/balance";

  String get _wallet => "/ex/spot/wallet";


  /// 充值历史
  String get _depositHistory => "$_wallet/deposit/history";

  /// 提现历史
  String get _withdrawHistory => "$_wallet/withdraw/history";

  /// 划转历史
  String get _transferHistory => "$_balance/fund/transfer-record";

  /// 兑换JC
  String get _exchangeXT => "/ex/fund-trans/fund/convert/list";

  /// 账单列表接口路径（NFT、分发记录）
  String get _bills => "$_balance/balance/bills";

  /// 理财
  String get _financeList => "$_balance/finance/bills";

  /// 获取用户ieo资产记录
  String get _financeIeoList => '$_balance/finance/ieo/bills';

  /// 借贷
  String get _lendList => "$_balance/finance/loan/bills";

  Future<MSXDepositHistoryModel?> getDepositHistoryList(
    int? page,
    String? currency,
    String? status,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "page": page,
      "size": "20",
      "currency": currency,
      "status": status,
      "type": "",
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime
    };
    final result =
        await MSXRequest().get(path: _depositHistory, queryParameters: parameters);
    return result == null ? null : MSXDepositHistoryModel.fromJson(result);
  }

  Future<MSXDepositHistoryModel?> getWithdrawHistoryList(
    int? page,
    String? currency,
    String? status,
    String? type,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "page": page,
      "size": "20",
      "currency": currency,
      //币种审核状态
      "multiStatus": status,
      //内部 外部
      "type": type,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime
    };
    final result = await MSXRequest()
        .get(path: _withdrawHistory, queryParameters: parameters);
    return result == null ? null : MSXDepositHistoryModel.fromJson(result);
  }

  Future<MSXTransferHistoryModel?> getTransferHistoryList(
    String? fromId,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "symbol": "",
      "limit": "",
      "fromId": fromId,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime,
      "baseBizType": "",
      "direction": "NEXT"
    };
    final result = await MSXRequest()
        .get(path: _transferHistory, queryParameters: parameters);
    return result == null ? null : MSXTransferHistoryModel.fromJson(result);
  }

  Future<MSXExchangeJCHistoryModel?> getExchangeJCHistoryList(
    int? pageIndex,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "pageIndex": pageIndex,
      "pageSize": "20",
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime
    };
    final result =
        await MSXRequest().get(path: _exchangeXT, queryParameters: parameters);
    return result == null ? null : MSXExchangeJCHistoryModel.fromJson(result);
  }

  Future<MSXBillsHistoryModel?> getDistributeHistoryList(
    String? currency,
    String? fromId,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "currency": currency,
      "limit": "20",
      "fromId": fromId,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime,
      "direction": "NEXT",
      "types": "SYSTEM_ADD, SYSTEM_SUB, SYSTEM_FROZEN_REDUCE, TRANSFER_OUT, TRANSFER_IN"
    };
    final result =
        await MSXRequest().get(path: _bills, queryParameters: parameters);
    return result == null ? null : MSXBillsHistoryModel.fromJson(result);
  }

  /// 事件合约分发
  Future<MSXBillsHistoryModel?> getEventHistoryList(
    String? currency,
    String? fromId,
    int? startTime,
    int? endTime,
  ) async {
    Map<String, dynamic> parameters = {
      "currency": currency,
      "limit": "20",
      "fromId": fromId,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime,
      "direction": "NEXT",
      "types": "EVENT_CONTRACT_OPEN"
    };
    final result =
        await MSXRequest().get(path: _bills, queryParameters: parameters);
    return result == null ? null : MSXBillsHistoryModel.fromJson(result);
  }

  Future<MSXFinanceHistoryModel?> getFinanceList(
      String? currency,
      String? category,
      String? financeOrderType,
      String? financeProductType,
      int? startTime,
      int? endTime,
      String? fromId) async {
    Map<String, dynamic> parameters = {
      "currency": currency,
      "category": category,
      "financeOrderType": financeOrderType,
      "financeProductType": financeProductType,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime,
      "fromId": fromId,
      "limit": "20",
      "direction": "NEXT"
    };
    final result = await MSXRequest().get(path: _financeList, queryParameters: parameters);
    return result == null ? null : MSXFinanceHistoryModel.fromJson(result);
  }

  /// 获取用户 IEO 资产记录
  /// [currency] 币种
  /// [currencyId] 币种ID
  /// [direction] 查询方向 NEXT, PREV
  /// [endTime] 到达时间
  /// [fromId] 起始page
  /// [limit] 每页条数
  /// [startTime] 起始时间
  /// [type] 类型 AIR_DROP_ADD-空投获得 DISCOUNT_ADD-认购获得 DISCOUNT_SUB-认购支付 EXCEED_SUB超募支付
  Future<MSXFinanceHistoryModel?> getFinanceIeoList({
    String? currency,
    int? currencyId,
    String? direction = 'NEXT',
    int? endTime,
    String? fromId,
    int? limit = 10,
    int? startTime,
    String? type,
  }) async {
    var parameters = {
      'currency': currency,
      'currencyId': currencyId,
      'direction': direction,
      'endTime': endTime,
      'fromId': fromId,
      'limit': limit,
      'startTime': startTime,
      'type': type,
    };
    parameters.removeWhere((key, value) => value == null);
    final resultJson =
        await MSXRequest().get(path: _financeIeoList, queryParameters: parameters);
    return resultJson == null ? null : MSXFinanceHistoryModel.fromJson(resultJson);
  }

  Future<MSXLendHistoryModel?> getLendList(String? currencyId, String? billType,
      int? startTime, int? endTime, String? fromId) async {
    Map<String, dynamic> parameters = {
      "currencyId": currencyId,
      "billType": billType,
      "startTime": startTime == 0 ? "" : startTime,
      "endTime": endTime == 0 ? "" : endTime,
      "fromId": fromId,
      "limit": "20",
      "direction": "NEXT"
    };
    final result =
        await MSXRequest().get(path: _lendList, queryParameters: parameters);
    return result == null ? null : MSXLendHistoryModel.fromJson(result);
  }

  /// 现货成交历史列表。币币与 RWA 的 bizType 都是 SPOT，只能由 product 选择接口路径。
  Future<MSXSpotFundsHistoryTradeResp?> getSpotFundsTradeList(String? symbol,
      String? fromId, int? startTime, int? endTime, String? orderSide,
      {MSXSpotProduct product = MSXSpotProduct.spot}) async {
    var params = {
      "symbol": symbol,
      'bizType': "SPOT",
      "limit": "20",
      "fromId": fromId,
      "startTime": startTime,
      "endTime": endTime,
      "orderSide": orderSide,
      "orderId": ""
    };
    final result = await (_request ?? MSXRequest()).get(
        path: MSXSpotApiPaths(product).order('trade'), queryParameters: params);
    return result == null ? null : MSXSpotFundsHistoryTradeResp.fromJson(result);
  }
}
