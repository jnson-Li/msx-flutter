import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_check_status.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';

/// 事件合约
class MSXEventTradeRepository {
  final String _jcAppEvent = '/ex/spot/order/event-contract';
  final String _jcAccountEvent = '/ex/spot/account/event-contract';

  String get _orderListOpen => '$_jcAppEvent/order/open';

  String get _orderListHistory => '$_jcAppEvent/order/history';

  String get _orderDetail => '$_jcAppEvent/order/detail';

  String get _createOrder => '$_jcAppEvent/order';

  String get _preCheck => '$_jcAppEvent/risk/precheck';

  String get _realtime => '$_jcAppEvent/risk/realtime';

  String get _rateAll => '$_jcAppEvent/payment-rate/all';

  String get _rate => '$_jcAppEvent/payment-rate/by-symbol-id';

  String get _orderStats => '$_jcAppEvent/order/stats';


  /// 检查事件合约状态
  // ignore: unused_element
  String get _checkEventStatus => '$_jcAccountEvent/status';

  /// 开通
  String get _openEventTrade => '$_jcAccountEvent/open';

  /// 检查事件合约状态
  Future<MSXEventCheckStatusModel?> checkEventStatus() async {
    // 状态接口暂不可用时保留未知状态，避免调用方误判为未开通并弹出开通提示。
    // final resultJson = await MSXRequest().get(path: _checkEventStatus);
    // return MSXEventCheckStatusModel.fromJson(resultJson);
    return null;
  }

  /// 开通事件合约
  Future<bool> openEventTrade() async {
    try {
      final result = await MSXRequest().post(
        path: _openEventTrade,
        data: {
          'agree' : true,
          'agreementVersion' : '1.0.0'
        }
      );
      return result == true;
    } catch (e) {
    }
    return false;
  }

  //当前订单
  Future<MSXEventTradeOrderModel?> getOpenOrderList({
    int? fromId,
    String? symbol,
  }) async {
    String path = _orderListOpen;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {
      'symbol': symbol,
      'fromId': fromId,
      'direction': 'NEXT',
      'limit': 20
    });
    return resultJson == null
        ? null
        : MSXEventTradeOrderModel.fromJson(resultJson);
  }

  //订单历史
  Future<MSXEventTradeOrderModel?> getHistoryOrderList({String? fromId}) async {
    String path = _orderListHistory;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {
      'fromId': fromId,
      'direction': 'NEXT',
      'limit': 10,
    });
    return resultJson == null
        ? null
        : MSXEventTradeOrderModel.fromJson(resultJson);
  }

  //事件合约下单
  Future<MSXEventTradeCreateOrderModel?> createOrder(
      Map<String, dynamic> params) async {
    String path = _createOrder;
    final resultJson = await MSXRequest().post(path: path, data: params);
    return resultJson == null
        ? null
        : MSXEventTradeCreateOrderModel.fromJson(resultJson);
  }

  //风控检查
  Future<MSXEventTradePreCheckModel?> preCheck(
      {String? symbol, int? durationSeconds, num? amount}) async {
    String path = _preCheck;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {
      'symbol': symbol,
      'durationSeconds': durationSeconds,
      'amount': amount
    });
    return resultJson == null
        ? null
        : MSXEventTradePreCheckModel.fromJson(resultJson);
  }

  //订单详情
  Future<MSXEventTradeOrderData?> getOrderDetail({
    int? orderId,
  }) async {
    String path = _orderDetail;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {
      'orderId': orderId,
    });
    return resultJson == null
        ? null
        : MSXEventTradeOrderData.fromJson(resultJson);
  }

  //当日实时统计与阈值快照
  Future<MSXEventTradeRealtimeModel?> getRealtime() async {
    String path = _realtime;
    final resultJson = await MSXRequest().get(path: path);
    return resultJson == null
        ? null
        : MSXEventTradeRealtimeModel.fromJson(resultJson);
  }

  // 获取所有币对支付配置
  Future<List<MSXEventTradeRateModel?>> getAllRate() async {
    String path = _rateAll;
    final resultJson = await MSXRequest().get(path: path);
    if (resultJson is List) {
      return resultJson.map((e) => MSXEventTradeRateModel.fromJson(e)).toList();
    }
    return [];
  }

  /// 获取单个币对支付配置
  Future<MSXEventTradeRateModel?> getRate({required int symbolId}) async {
    String path = _rate;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {'symbolId':symbolId});
    return resultJson == null
        ? null
        : MSXEventTradeRateModel.fromJson(resultJson);
  }

  /// 订单统计查询（总盈亏、下单数量、胜率等）
  /// @timeRange today｜yesterday｜month｜all
  Future<MSXEventTradeStatsModel?> getOrderStats({String timeRange ='all'}) async {
    String path = _orderStats;
    final resultJson = await MSXRequest().get(path: path, queryParameters: {'timeRange':timeRange});
    return resultJson == null
        ? null
        : MSXEventTradeStatsModel.fromJson(resultJson);
  }

}
