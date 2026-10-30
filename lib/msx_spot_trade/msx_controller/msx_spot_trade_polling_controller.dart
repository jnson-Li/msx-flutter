import 'dart:async';

/// 只为当前可见且已登录的交易页轮询；离页后在途请求不能重新挂起定时器。
class MSXSpotTradePollingController {
  MSXSpotTradePollingController({
    required this.shouldPoll,
    required this.refreshOrders,
    required this.refreshAssets,
  });

  final bool Function() shouldPoll;
  final void Function() refreshOrders;
  final void Function() refreshAssets;
  Timer? _orderTimer;
  Timer? _assetTimer;
  bool _active = false;
  bool _disposed = false;

  bool get canPoll => !_disposed && _active && shouldPoll();

  // 激活只建立一份资产轮询。首次数据刷新由页面立即执行，不必等待首个周期；
  // 每次触发前重新检查权限和可见性，防止生命周期通知延后时继续请求私有数据。
  void start() {
    if (_disposed || !shouldPoll()) return;
    _active = true;
    _assetTimer ??= Timer.periodic(const Duration(seconds: 10), (_) {
      if (!canPoll) {
        stop();
        return;
      }
      refreshAssets();
    });
  }

  /// 委托请求结束后再等待 5 秒；stop 后的旧响应不能重新激活轮询。
  void scheduleOrders() {
    cancelOrders();
    if (!canPoll) return;
    _orderTimer = Timer(const Duration(seconds: 5), () {
      _orderTimer = null;
      if (!canPoll) {
        stop();
        return;
      }
      refreshOrders();
    });
  }

  void cancelOrders() {
    _orderTimer?.cancel();
    _orderTimer = null;
  }

  void stop() {
    _active = false;
    cancelOrders();
    _assetTimer?.cancel();
    _assetTimer = null;
  }

  void dispose() {
    stop();
    _disposed = true;
  }
}
