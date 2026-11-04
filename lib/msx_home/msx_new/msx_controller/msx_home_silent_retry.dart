import 'dart:async';

/// 首页榜单的静默重试。
///
/// 首次安装时，系统联网授权、线路配置等还没就绪，首批请求会立刻失败。
/// 这类失败不该马上展示「加载失败」，而是继续保持骨架屏，按退避间隔在后台重试；
/// 超过次数仍失败才交给界面展示失败态和手动重试入口。
class MSXHomeSilentRetry {
  MSXHomeSilentRetry({
    this.delays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 8),
    ],
  });

  /// 每次静默重试前的等待时间，长度即最多静默重试的次数。
  final List<Duration> delays;

  final Map<String, int> _attempts = {};
  final Map<String, Timer> _timers = {};
  final Map<String, void Function()> _pending = {};
  bool _disposed = false;

  /// 登记一次失败。返回 true 表示已安排静默重试，调用方保持骨架屏；
  /// 返回 false 表示次数用完，调用方应展示失败态。
  bool onFailure(String key, void Function() retry) {
    if (_disposed) {
      // 已销毁的页面不再展示任何状态，也不再重试。
      return true;
    }
    final attempt = _attempts[key] ?? 0;
    if (attempt >= delays.length) {
      return false;
    }
    _attempts[key] = attempt + 1;
    _timers[key]?.cancel();
    _pending[key] = retry;
    _timers[key] = Timer(delays[attempt], () {
      _timers.remove(key);
      _pending.remove(key);
      if (!_disposed) {
        retry();
      }
    });
    return true;
  }

  /// 该项请求成功，清掉计数和未执行的重试。
  void onSuccess(String key) {
    _attempts.remove(key);
    _timers.remove(key)?.cancel();
    _pending.remove(key);
  }

  /// 网络恢复或页面重新可见时调用：立刻执行所有等待中的重试，并把计数清零。
  void retryPendingNow() {
    final callbacks = _pending.values.toList();
    _cancelTimers();
    _attempts.clear();
    for (final retry in callbacks) {
      retry();
    }
  }

  /// 页面重新开始加载时清零，让新一轮请求重新享有完整的静默重试次数。
  void reset() {
    _cancelTimers();
    _attempts.clear();
  }

  void dispose() {
    _disposed = true;
    _cancelTimers();
    _attempts.clear();
  }

  void _cancelTimers() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _pending.clear();
  }
}
