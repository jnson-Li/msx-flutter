/// 切换环境后保持当前进程停用；仅完整进程重启才能恢复业务连接。
/// 已创建的连接注册关闭回调，新建连接也会立即被关闭，不通过创建所有单例来清理。
class MSXEnvironmentSwitchGate {
  static bool blocked = false;
  static final Set<void Function()> _closers = {};

  static void register(void Function() close) {
    if (blocked) {
      close();
    } else {
      _closers.add(close);
    }
  }

  static void unregister(void Function() close) => _closers.remove(close);

  static void suspend() {
    blocked = true;
    var failures = 0;
    for (final close in _closers.toList()) {
      try {
        close();
      } catch (_) {
        // 继续停止其他连接，但必须将未完成的清理报告给切换流程。
        failures++;
      }
    }
    _closers.clear();
    if (failures > 0) throw StateError('Environment transport cleanup failed');
  }
}
