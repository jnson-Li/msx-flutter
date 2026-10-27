import 'dart:async';

/// 深度重同步请求调度：同一时刻只等待一个有效请求，连续刷新合并为一次补偿。
/// 缓存被丢弃后立即使旧响应失效，但等当前请求结束或超时后再发下一次，
/// 避免高频 WS 溢出制造并发请求。timeout 只结束本地等待，不取消底层 HTTP；
/// 即使底层请求稍后返回，也不会再次进入 onData。
class MSXDepthSnapshotLoader<T> {
  MSXDepthSnapshotLoader({
    required this.load,
    required this.onData,
    required this.onError,
    this.timeout = const Duration(seconds: 10),
    this.retryDelay = const Duration(seconds: 1),
  });

  final Future<T?> Function() load;
  final void Function(T) onData;
  final void Function(Object) onError;
  final Duration timeout;
  final Duration retryDelay;
  bool _active = false;
  bool _running = false;
  bool _pending = false;
  int _generation = 0;
  Timer? _retryTimer;

  void start() {
    stop();
    _active = true;
    _pending = true;
    _request();
  }

  /// 固定延迟合并请求，而非不断重置防抖时间，保证持续推送时仍能发起补偿。
  void refresh() {
    if (!_active) return;
    _generation++;
    _pending = true;
    _schedule();
  }

  void stop() {
    _active = false;
    _generation++;
    _pending = false;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _schedule() {
    if (!_active || _running || _retryTimer != null) return;
    _retryTimer = Timer(retryDelay, () {
      _retryTimer = null;
      _request();
    });
  }

  Future<void> _request() async {
    if (!_active || _running) return;
    final generation = _generation;
    _running = true;
    _pending = false;
    try {
      final data = await load().timeout(timeout);
      if (!_active || generation != _generation) return;
      if (data == null) {
        _pending = true;
      } else {
        onData(data);
      }
    } catch (error) {
      // 只报告当前订阅的失败，不输出响应内容或其他敏感信息。
      if (_active && generation == _generation) {
        _pending = true;
        onError(error);
      }
    } finally {
      _running = false;
      if (_active && _pending) _schedule();
    }
  }
}
