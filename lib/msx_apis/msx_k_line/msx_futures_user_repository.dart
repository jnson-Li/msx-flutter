import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_leader_order_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

mixin MSXFuturesUserListener {
  /// 用户计划委托
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data);

  /// 用户止盈止损
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data);

  /// 用户余额
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data);

  /// 用户仓位
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data);

  /// 用户订单
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data);

  /// 触发价格
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data);
}

mixin MSXFuturesCopyTradeListener {
  // 用户当前带单
  void didReceiveFuturesUserLeaderOrderData(MSXFuturesLeaderOrderModel data);

  void didReceiveFuturesUserLeaderOrderSummaryData(List<MSXFuturesLeaderOrderModel> list);

  // 用户当前跟单
  void didReceiveFuturesUserFollowOrderData(MSXFuturesLeaderOrderModel data);
  // 跟单用户仓位(汇总)
  void didReceiveFuturesUserFollowOrderSummaryData(MSXFuturesLeaderOrderModel data) {}

  /// 跟单子账户余额
  void didReceiveFuturesUserFollowBalanceData(MSXFuturesBalance data);
}

class MSXFuturesUserRepository with FuturesListener {
  MSXFuturesUserRepository({
    required this.type,
    this.delegate,
    this.copyTradeDelegate,
  });

  final MSXKlineMarketType type;
  final MSXFuturesUserListener? delegate;
  final MSXFuturesCopyTradeListener? copyTradeDelegate;

  /// 是否已启动订阅（用于连接恢复时自动重新订阅）
  bool _isSubscribed = false;

  /// 开始订阅
  void startUserFollow() {
    if (MSXUserInfoManager().isLogin()) {
      _isSubscribed = true;
      final wsManager = type.wsManager(isUser: true);
      wsManager.removeListener(this);
      wsManager.addListener(this);
      wsManager.addUserChannel(MSXUserInfoManager().getUserInfo()?.token ?? '');
    }
  }

  /// 停止订阅
  void stopUserFollow() {
    _isSubscribed = false;
    type
        .wsManager(isUser: true)
        .removeUserChannel(MSXUserInfoManager().getUserInfo()?.token ?? '');
    type.wsManager(isUser: true).removeListener(this);
  }

  // MARK: - FuturesListener

  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(FuturesWsManager manager, MSXFuturesOrder data) {
    delegate?.didReceiveFuturesUserEntrustData(data);
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(FuturesWsManager manager, MSXFuturesProfitOrder data) {
    delegate?.didReceiveFuturesUserProfitData(data);
  }

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
    delegate?.didReceiveFuturesUserBalanceData(data);
  }

  /// 用户跟单子账户余额
  @override
  void didReceiveFuturesUserFollowBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
    copyTradeDelegate?.didReceiveFuturesUserFollowBalanceData(data);
  }

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(FuturesWsManager manager, MSXFuturesPosition data) {
    delegate?.didReceiveFuturesUserPositionData(data);
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(FuturesWsManager manager, MSXFuturesOrder data) {
    delegate?.didReceiveFuturesUserOrderData(data);
  }

  // 用户当前带单
  @override
  void didReceiveFuturesUserLeaderOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    copyTradeDelegate?.didReceiveFuturesUserLeaderOrderData(data);
  }

  @override
  void didReceiveFuturesUserLeaderOrderSummaryData(
      FuturesWsManager manager, List<MSXFuturesLeaderOrderModel> list) {
    copyTradeDelegate?.didReceiveFuturesUserLeaderOrderSummaryData(list);
  }

  // 用户当前跟单
  @override
  void didReceiveFuturesUserFollowOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    copyTradeDelegate?.didReceiveFuturesUserFollowOrderData(data);
  }

  @override
  void didReceiveFuturesUserFollowOrderSummaryData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    copyTradeDelegate?.didReceiveFuturesUserFollowOrderSummaryData(data);
  }

  /// 跟单用户仓位(汇总)
  // @override
  // void didReceiveFuturesUserFollowPositionData(
  //     FuturesWsManager manager, MSXFuturesPositionModel data) {
  //   copyTradeDelegate?.didReceiveFuturesUserFollowPositionData(data);
  // }

  /// 触发价格
  @override
  void didReceiveFuturesUserTrackEntrustData(FuturesWsManager manager, MSXFuturesOrderModel data) {
    delegate?.didReceiveFuturesUserTrackEntrustData(data);
  }

  /// 杠杆模式
  @override
  void didReceiveFuturesUserProfileData(
      FuturesWsManager manager, MSXJCLeverageMode data) {
  }

  /// WebSocket 连接状态变化回调（连接恢复时自动重新订阅）
  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {
    // 当连接恢复且之前已经启动过订阅时，自动重新订阅
    if (isConnected && _isSubscribed) {
      // 重新注册监听器并重新订阅频道
      startUserFollow();
    }
  }
}
