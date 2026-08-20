import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

abstract class MSXSpotUserListener {
  /// 余额变动
  void didReceiveBalanceChange(MSXSpotBalance balance);

  /// 委托变动
  void didReceiveTriggerChange(String symbol, String triggerId, String state);

  /// 订单变动
  void didReceiveOrderChange(MSXSpotOrderInfo order);

  /// 跟单订单变动
  void didReceiveCopyTradeOrderChange(MSXCopyTradeStatus direction,
      MSXSpotCopyTradeOrder order);

  /// 订单成交
  void didReceiveTradeChange(String symbol, String tradeId, String orderId);
}

class MSXSpotUserRepository with SpotPrivateListener {
  MSXSpotUserRepository({this.delegate});

  final MSXSpotUserListener? delegate;

  /// 开始订阅
  void startUserFollow() {
    var listenKey = MSXUserInfoManager()
        .getUserInfo()
        ?.token;
    if (listenKey != null) {
      SpotPrivateWsManager().addChannel(
          SpotPrivateTopic(SpotPrivateEvent.balance),
          listenKey: listenKey);
      SpotPrivateWsManager().addChannel(
          SpotPrivateTopic(SpotPrivateEvent.trigger),
          listenKey: listenKey);
      SpotPrivateWsManager().addChannel(
          SpotPrivateTopic(SpotPrivateEvent.order),
          listenKey: listenKey);
      SpotPrivateWsManager().addChannel(
          SpotPrivateTopic(SpotPrivateEvent.trade),
          listenKey: listenKey);
      SpotPrivateWsManager().addListener(this);
    }
  }

  /// 停止订阅
  void stopUserFollow() {
    var listenKey = MSXUserInfoManager()
        .getUserInfo()
        ?.token;
    if (listenKey != null) {
      SpotPrivateWsManager().removeChannel(
          SpotPrivateTopic(SpotPrivateEvent.balance),
          listenKey: listenKey);
      SpotPrivateWsManager().removeChannel(
          SpotPrivateTopic(SpotPrivateEvent.trigger),
          listenKey: listenKey);
      SpotPrivateWsManager().removeChannel(
          SpotPrivateTopic(SpotPrivateEvent.order),
          listenKey: listenKey);
      SpotPrivateWsManager().removeChannel(
          SpotPrivateTopic(SpotPrivateEvent.trade),
          listenKey: listenKey);
      SpotPrivateWsManager().removeListener(this);
    }
  }

  // MARK: - SpotPrivateListener

  /// 余额变动
  @override
  void didReceiveBalanceChange(SpotPrivateWsManager manager,
      MSXSpotBalance balance) {
    delegate?.didReceiveBalanceChange(balance);
  }

  /// 委托变动
  @override
  void didReceiveTriggerChange(SpotPrivateWsManager manager, String symbol,
      String triggerId, String state) {
    delegate?.didReceiveTriggerChange(symbol, triggerId, state);
  }

  /// 订单变动
  @override
  void didReceiveOrderChange(SpotPrivateWsManager manager,
      MSXSpotOrderInfo order) {
    delegate?.didReceiveOrderChange(order);
  }

  @override
  void didReceiveCopyTradeOrderChange(SpotPrivateWsManager manager,
      MSXCopyTradeStatus direction, MSXSpotCopyTradeOrder order) {
    delegate?.didReceiveCopyTradeOrderChange(direction, order);
  }

  // @override
  // void didReceiveOrderChange(SpotPrivateWsManager manager, String? symbol, String? orderId, String? state, String? executedQty, String? avgPrice) {
  //   delegate?.didReceiveOrderChange(
  //       symbol, orderId, state, executedQty, avgPrice);
  // }

  /// 订单成交
  @override
  void didReceiveTradeChange(SpotPrivateWsManager manager, String symbol,
      String tradeId, String orderId) {
    delegate?.didReceiveTradeChange(symbol, tradeId, orderId);
  }
}
