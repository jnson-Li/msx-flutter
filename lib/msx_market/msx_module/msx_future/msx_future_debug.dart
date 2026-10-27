/// Future 模块统一调试开关与日志工具
library future_debug;

/// 总开关：置为 true 开启 future 模块日志
class MSXFutureDebug {
  static bool enable = false;

  /// UI 相关日志（构建、滚动、Tab 切换等）
  static bool ui = false;

  /// WebSocket 相关日志
  static bool ws = false;

  /// BTCUSDT ticker 诊断日志，默认关闭，仅用于本地 Debug 排查。
  static bool btcTicker = false;

  /// MSXAPI/数据处理相关日志
  static bool api = false;
}

/// 通用日志
void futureLog(Object? message, {String tag = 'Future'}) {
  if (MSXFutureDebug.enable) {
    if (tag == "FutureUI" && !MSXFutureDebug.ui) {
      return;
    }
  }
}

/// WS 日志
void futureWsLog(Object? message, {String tag = 'FutureWS'}) {
  if (MSXFutureDebug.enable && MSXFutureDebug.ws) {
  }
}

/// MSXAPI 日志
void futureApiLog(Object? message, {String tag = 'FutureAPI'}) {
  if (MSXFutureDebug.enable && MSXFutureDebug.api) {
  }
}

/// 错误日志
void futureError(
  Object? message, {
  Object? error,
  StackTrace? stackTrace,
  String tag = 'FutureError',
}) {
  if (MSXFutureDebug.enable) {
    if (error != null) {
    }
    if (stackTrace != null) {
    }
  }
}
