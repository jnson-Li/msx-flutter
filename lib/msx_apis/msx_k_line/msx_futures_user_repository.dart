import 'dart:async';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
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
    _rwaAccountSubscription?.cancel();
    _rwaLoginSubscription?.cancel();
    _instances.remove(this);
  }

  final MSXKlineMarketType type;
  final MSXFuturesUserListener? delegate;
  final MSXFuturesCopyTradeListener? copyTradeDelegate;
  /// 可选恢复通知，兼容使用 implements 的历史页面及 K 线监听者。
  final void Function()? onUserConnectionRestored;
  /// 私有成交补查入口，保持其他用户数据监听者的接口不变。
  final void Function(MSXFuturesTradeOrder)? onUserTrade;

  /// 是否已启动订阅（用于连接恢复时自动重新订阅）
  bool _isSubscribed = false;
  String? _subscribedToken;
  String? _rwaListenKey;
  bool _disposed = false;
  int _rwaGeneration = 0;
  int? _rwaRequestGeneration;
  int _rwaRetryCount = 0;
  Timer? _rwaRetryTimer;
  StreamSubscription<MSXUserInfoUpdateEvent>? _rwaAccountSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _rwaLoginSubscription;

  /// 开始订阅
  void startUserFollow() {
    if (_disposed) return;
    if (type == MSXKlineMarketType.rwaFutures) {
      _startRwaUserFollow();
      return;
    }
    if (MSXUserInfoManager().isLogin()) {
      final wsManager = type.wsManager(isUser: true);
      final currentToken = MSXUserInfoManager().getUserInfo()?.token ?? '';
      if (_subscribedToken != null && _subscribedToken != currentToken) {
        wsManager.removeUserChannel(_subscribedToken!);
      }
      _isSubscribed = true;
      _subscribedToken = currentToken;
      wsManager.removeListener(this);
      wsManager.addListener(this);
      wsManager.addUserChannel(currentToken);
    }
  }

  /// 停止订阅
  void stopUserFollow() {
    _isSubscribed = false;
    _rwaAccountSubscription?.cancel();
    _rwaAccountSubscription = null;
    _rwaLoginSubscription?.cancel();
    _rwaLoginSubscription = null;
    _rwaGeneration++;
    _rwaRetryTimer?.cancel();
    _rwaRetryTimer = null;
    _rwaRetryCount = 0;
    final wsManager = type.wsManager(isUser: true);
    final subscribedToken = type == MSXKlineMarketType.rwaFutures
        ? _rwaListenKey : _subscribedToken;
    if (subscribedToken != null) {
      wsManager.removeUserChannel(subscribedToken);
    }
    _subscribedToken = null;
    _rwaListenKey = null;
    wsManager.removeListener(this);
  }

  bool get _isActiveForCurrentAccount {
    return _wantsCurrentAccount &&
        (type != MSXKlineMarketType.rwaFutures || _rwaListenKey != null);
  }

  bool get _wantsCurrentAccount {
    return !_disposed && _isSubscribed &&
        _subscribedToken != null &&
        MSXUserInfoManager().isLogin() &&
        _subscribedToken == MSXUserInfoManager().getUserInfo()?.token;
  }

  /// RWA 使用服务端签发的专属 key，登录 Token 仅用于 HTTP 鉴权及会话比较。
  void _startRwaUserFollow() {
    final user = MSXUserInfoManager();
    final token = user.isLogin() ? user.getUserInfo()?.token : null;
    if (token == null || token.isEmpty) {
      stopUserFollow();
      return;
    }
    if (!_isSubscribed || _subscribedToken != token) {
      stopUserFollow();
      _isSubscribed = true;
      _subscribedToken = token;
      final manager = type.wsManager(isUser: true);
      manager.bindRwaUserSession(token);
      manager.addListener(this);
      _listenToRwaSession();
    }
    if (_rwaListenKey == null && _rwaRetryTimer == null) _ensureRwaListenKey();
  }

  /// 只在私有订阅有效期间监听会话；K 线等入口隐藏时 stop 即释放，不等待 dispose。
  void _listenToRwaSession() {
    _rwaAccountSubscription ??= eventBus.on<MSXUserInfoUpdateEvent>().listen((_) {
      if (_isSubscribed) startUserFollow();
    });
    _rwaLoginSubscription ??= eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) stopUserFollow();
    });
  }

  /// 同一会话合并 key 请求；页面退订、切账号或较新请求使旧返回失效。
  Future<void> _ensureRwaListenKey() async {
    if (!_wantsCurrentAccount || _rwaListenKey != null) return;
    final generation = _rwaGeneration;
    if (_rwaRequestGeneration == generation) return;
    _rwaRequestGeneration = generation;
    bool current() => _wantsCurrentAccount && generation == _rwaGeneration;
    try {
      final result = await MSXRequest().get(
        path: '/ex/future-u/user/rwa/user/listen-key',
        apiErrorHandler: (_) => true,
      ).timeout(const Duration(seconds: 15));
      if (!current()) return;
      if (result is! String || result.trim().isEmpty || result.contains('@')) {
        throw const FormatException('Invalid RWA user stream key');
      }
      final key = result.trim();
      _rwaListenKey = key;
      _rwaRetryCount = 0;
      type.wsManager(isUser: true).addUserChannel(key);
      onUserConnectionRestored?.call();
    } catch (error) {
      if (!current()) return;
      // 不输出返回体或异常原文，其中可能含订阅凭据。
      MSXFuturesRefreshDiagnostics.log('rwa.user-stream.key-error', {
        'errorType': error.runtimeType,
      });
      _scheduleRwaRetry();
    } finally {
      if (_rwaRequestGeneration == generation) _rwaRequestGeneration = null;
    }
  }

  /// 网络故障或 key 过期时退避重试；取消订阅和 dispose 都会取消定时器。
  void _scheduleRwaRetry() {
    if (!_wantsCurrentAccount || _rwaRetryTimer != null) return;
    const delays = [2, 4, 8, 16, 30];
    final delay = delays[_rwaRetryCount.clamp(0, delays.length - 1)];
    _rwaRetryCount++;
    final generation = _rwaGeneration;
    _rwaRetryTimer = Timer(Duration(seconds: delay), () {
      _rwaRetryTimer = null;
      if (_wantsCurrentAccount && generation == _rwaGeneration) _ensureRwaListenKey();
    });
  }

  @override
  void didInvalidateFuturesUserListenKey(FuturesWsManager manager) {
    if (type != MSXKlineMarketType.rwaFutures || !_wantsCurrentAccount) return;
    final key = _rwaListenKey;
    _rwaListenKey = null;
    _rwaGeneration++;
    if (key != null) manager.removeUserChannel(key);
    _scheduleRwaRetry();
  }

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

  /// 用户跟单子账户余额
  @override
  void didReceiveFuturesUserFollowBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {
    if (!_isActiveForCurrentAccount) return;
    copyTradeDelegate?.didReceiveFuturesUserFollowBalanceData(data);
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

  // 用户当前带单
  @override
  void didReceiveFuturesUserLeaderOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    if (!_isActiveForCurrentAccount) return;
    copyTradeDelegate?.didReceiveFuturesUserLeaderOrderData(data);
  }

  @override
  void didReceiveFuturesUserLeaderOrderSummaryData(
      FuturesWsManager manager, List<MSXFuturesLeaderOrderModel> list) {
    if (!_isActiveForCurrentAccount) return;
    copyTradeDelegate?.didReceiveFuturesUserLeaderOrderSummaryData(list);
  }

  // 用户当前跟单
  @override
  void didReceiveFuturesUserFollowOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    if (!_isActiveForCurrentAccount) return;
    copyTradeDelegate?.didReceiveFuturesUserFollowOrderData(data);
  }

  @override
  void didReceiveFuturesUserFollowOrderSummaryData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {
    if (!_isActiveForCurrentAccount) return;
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
    if (!_isActiveForCurrentAccount) return;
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
    if (type == MSXKlineMarketType.rwaFutures) {
      if (isConnected && _wantsCurrentAccount) {
        // Manager 自动重放有效主题，不能再次增加引用计数。
        if (_rwaListenKey == null) {
          _startRwaUserFollow();
        } else {
          onUserConnectionRestored?.call();
        }
      }
      return;
    }
    // 当连接恢复且之前已经启动过订阅时，自动重新订阅
    if (isConnected && _isSubscribed) {
      // 重新注册监听器并重新订阅频道
      startUserFollow();
    }
  }
}
