import 'dart:async';

import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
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

class MSXFuturesUserRepository with FuturesListener {
  MSXFuturesUserRepository({
    required this.type,
    this.delegate,
    this.onUserConnectionRestored,
    this.onUserTrade,
  }) {
    _instances.add(this);
  }

  static final Set<MSXFuturesUserRepository> _instances = {};

  /// 账号切换时，用每个订阅创建时保存的 token 统一退订旧用户频道。
  static void stopAllUserFollows() {
    for (final repository in _instances.toList()) {
      repository.stopUserFollow();
    }
  }

  void dispose() {
    stopUserFollow();
    _disposed = true;
    _instances.remove(this);
  }

  final MSXKlineMarketType type;
  final MSXFuturesUserListener? delegate;
  /// 可选恢复通知，兼容使用 implements 的历史页面及 K 线监听者。
  final void Function()? onUserConnectionRestored;
  /// 私有成交补查入口，保持其他用户数据监听者的接口不变。
  final void Function(MSXFuturesTradeOrder)? onUserTrade;

  String? _subscribedToken;
  bool _disposed = false;
  StreamSubscription<MSXUserInfoUpdateEvent>? _accountSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  /// 统一账户的普通和 RWA 监听者复用 /user 及同一个登录 Token 订阅。
  void startUserFollow() {
    if (_disposed) return;
    final user = MSXUserInfoManager();
    final token = user.isLogin() ? user.getUserInfo()?.token : null;
    if (token == null || token.isEmpty) {
      stopUserFollow();
      return;
    }
    if (_subscribedToken == token) return;

    stopUserFollow();
    final manager = type.wsManager(isUser: true);
    manager.bindUserSession(token);
    _subscribedToken = token;
    manager.addListener(this);
    manager.addUserChannel(token);
    _accountSubscription = eventBus.on<MSXUserInfoUpdateEvent>().listen((_) {
      if (_subscribedToken != null) startUserFollow();
    });
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) stopUserFollow();
    });
  }

  void stopUserFollow() {
    final token = _subscribedToken;
    _subscribedToken = null;
    _accountSubscription?.cancel();
    _accountSubscription = null;
    _loginSubscription?.cancel();
    _loginSubscription = null;
    if (token == null) return;

    final manager = type.wsManager(isUser: true);
    manager.removeListener(this);
    manager.removeUserChannel(token);
  }

  bool get _isActiveForCurrentAccount =>
      !_disposed && _subscribedToken != null && MSXUserInfoManager().isLogin() &&
      _subscribedToken == MSXUserInfoManager().getUserInfo()?.token;

  // MARK: - FuturesListener

  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(FuturesWsManager manager, MSXFuturesOrder data) {
    if (!_isActiveForCurrentAccount) return;
    delegate?.didReceiveFuturesUserEntrustData(data);
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(FuturesWsManager manager, MSXFuturesProfitOrder data) {
    if (!_isActiveForCurrentAccount) return;
    delegate?.didReceiveFuturesUserProfitData(data);
  }

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
    final active = _isActiveForCurrentAccount;
    MSXFuturesRefreshDiagnostics.log('balance.websocket.repository', {
      'wsTrace': data.diagnosticWsTraceId, 'market': type.name,
      'activeSession': active, 'hasDelegate': delegate != null,
      'action': active && delegate != null ? 'forward' : 'ignore',
    });
    if (!active) return;
    delegate?.didReceiveFuturesUserBalanceData(data);
  }

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(FuturesWsManager manager, MSXFuturesPosition data) {
    if (!_isActiveForCurrentAccount) return;
    delegate?.didReceiveFuturesUserPositionData(data);
  }

  /// 成交和余额使用同一会话校验，旧账号的成交不刷新新账号。
  @override
  void didReceiveFuturesUserTradeData(FuturesWsManager manager, MSXFuturesTradeOrder data) {
    if (!_isActiveForCurrentAccount) return;
    onUserTrade?.call(data);
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(FuturesWsManager manager, MSXFuturesOrder data) {
    if (!_isActiveForCurrentAccount) return;
    delegate?.didReceiveFuturesUserOrderData(data);
  }

  /// 触发价格
  @override
  void didReceiveFuturesUserTrackEntrustData(FuturesWsManager manager, MSXFuturesOrderModel data) {
    if (!_isActiveForCurrentAccount) return;
    delegate?.didReceiveFuturesUserTrackEntrustData(data);
  }

  /// 杠杆模式
  @override
  void didReceiveFuturesUserProfileData(
      FuturesWsManager manager, MSXJCLeverageMode data) {
  }

  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {
    // Manager 重放有效频道，Repository 只通知页面补拉快照。
    if (isConnected && _isActiveForCurrentAccount) onUserConnectionRestored?.call();
  }
}
