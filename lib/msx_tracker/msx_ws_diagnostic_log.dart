/// 每个连接/管理器独立持有，仅合并短时间内重复的状态诊断。
/// 不创建 Timer；下次记录或释放时输出汇总，异常和业务消息不参与合并。
class MSXWsDiagnosticLog {
  MSXWsDiagnosticLog({
    required this.write,
    DateTime Function()? now,
    this.window = const Duration(seconds: 10),
  }) : _now = now ?? DateTime.now;

  final void Function(Map<String, dynamic>) write;
  final DateTime Function() _now;
  final Duration window;
  _WsLogWindow? _window;
  bool _closed = false;

  void record(Map<String, dynamic> data) {
    if (_closed) return;
    String? category;
    if (data['action'] == 'app_paused' || data['action'] == 'app_resumed') {
      category = 'lifecycle';
    } else if (data['action'] == 'connection_changed') {
      category = 'manager_connection';
    } else if (data['action'] == null &&
        (data['state'] == 'connecting' || data['state'] == 'connected')) {
      category = 'socket_connection';
    }
    if (category == null) {
      final previous = _window;
      if (previous != null) _summarize(previous);
      _window = null;
      write(data);
      return;
    }
    // 按结构化状态比较，队列长度等波动指标不使同一状态反复写盘。
    final signature = [
      category,
      data['action'],
      data['state'],
      data['status'],
      data['is_connected'],
      data['channels_count'],
      data['manager'],
      data['type'],
      data['is_user'],
    ].join('|');
    final time = _now();
    final previous = _window;
    if (previous != null &&
        previous.signature == signature &&
        !time.isBefore(previous.started) &&
        time.difference(previous.started) < window) {
      previous.suppressed++;
      previous.last = time;
      previous.observeQueueSize(data['queue_size']);
      return;
    }
    if (previous != null) _summarize(previous);
    _window = _WsLogWindow(signature, time, data['action'] ?? data['state'], {
      for (final key in ['manager', 'type', 'is_user'])
        if (data.containsKey(key)) key: data[key],
    });
    _window!.observeQueueSize(data['queue_size']);
    write(data);
  }

  void _summarize(_WsLogWindow entry) {
    if (entry.suppressed == 0) return;
    write({
      ...entry.context,
      'action': 'diagnostic_suppressed',
      'source_action': entry.action,
      'suppressed_count': entry.suppressed,
      'first_at': entry.started.toIso8601String(),
      'last_at': entry.last.toIso8601String(),
      if (entry.maxQueueSize != null) 'max_queue_size': entry.maxQueueSize,
    });
  }

  /// 释放前输出剩余计数；重复释放安全，释放后的回调不再新增日志。
  void close() {
    if (_closed) return;
    _closed = true;
    final entry = _window;
    if (entry != null) _summarize(entry);
    _window = null;
  }
}

class _WsLogWindow {
  _WsLogWindow(this.signature, this.started, this.action, this.context)
      : last = started;
  final String signature;
  final DateTime started;
  final Object? action;
  final Map<String, dynamic> context;
  DateTime last;
  int suppressed = 0;
  int? maxQueueSize;

  // 合并波动指标时保留峰值，避免队列拥塞证据随重复状态一起丢失。
  void observeQueueSize(Object? size) {
    if (size is int && (maxQueueSize == null || size > maxQueueSize!)) {
      maxQueueSize = size;
    }
  }
}
