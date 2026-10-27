import 'dart:convert';

/// 调试助手注册前缓存有限的 config 摘要，注册后补发；输出仅使用白名单字段。
class MSXLineConfigConsole {
  MSXLineConfigConsole({required this.isEnabled, required this.emit});

  final bool Function() isEnabled;
  final void Function(String) emit;
  final List<String> _pending = [];
  bool _ready = false;

  /// 与调试助手使用同一条件：非 Store，构建允许，并且用户开关打开。
  static bool shouldEnable({
    required bool isDebug,
    required bool devToolEnabled,
    required bool isStorePackage,
    required bool devToolOpen,
  }) =>
      !isStorePackage && devToolOpen && (isDebug || devToolEnabled);

  static const _fields = {
    'stage',
    'trigger',
    'request_id',
    'environment',
    'url',
    'outcome',
    'status_code',
    'elapsed_ms',
    'line_count',
    'response_body_bytes',
    'error_type',
    'failure_category',
    'os_error_code',
    'timeout_ms',
    'reason',
    'line_name',
    'app_host',
    'app_base_url',
    'spot_ws_url',
    'chain_ws_url',
    'stocks_ws_url',
    'future_ws_url',
    'h5_base_url',
  };

  void record(Map<String, dynamic> data) {
    if (!isEnabled()) {
      _pending.clear();
      return;
    }
    // 控制台始终排除响应片段、异常原文及其他未允许字段，避免内部包扩大采集范围。
    final summary = {
      for (final entry in data.entries)
        if (_fields.contains(entry.key)) entry.key: entry.value,
    };
    final message = '[config.json] ${jsonEncode(summary)}';
    if (_ready) {
      emit(message);
    } else {
      if (_pending.length >= 20) _pending.removeAt(0);
      _pending.add(message);
    }
  }

  void enable() {
    if (!isEnabled()) {
      _pending.clear();
      return;
    }
    if (_ready) return;
    _ready = true;
    for (final message in _pending) {
      emit(message);
    }
    _pending.clear();
  }
}
