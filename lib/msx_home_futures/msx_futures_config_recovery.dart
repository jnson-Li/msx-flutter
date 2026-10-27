import 'dart:async';

/// 首次加载、弱网恢复和下拉重试共用一次配置恢复，配置有效后才启动行情。
class MSXFuturesConfigRecovery {
  Future<void>? _pending;

  Future<void> run({
    required bool Function() isActive,
    required bool Function() hasUsableConfig,
    required Future<void> Function() loadConfig,
    required FutureOr<void> Function() onReady,
  }) {
    if (!isActive()) return Future.value();
    final pending = _pending;
    if (pending != null) return pending;
    // 先保存共享 Future 再执行加载；重复网络事件和下拉操作都等待同一结果。
    // 失败或离页后释放在途状态，下次用户重试仍可重新加载。
    final request = Future<void>.microtask(() async {
      if (!isActive()) return;
      await loadConfig();
      if (isActive() && hasUsableConfig()) await onReady();
    }).whenComplete(() => _pending = null);
    _pending = request;
    return request;
  }
}
