/// Spot 模块统一调试开关与日志工具
library spot_debug;

/// 总开关：置为 true 开启 spot 模块日志
class MSXSpotDebug {
  static bool enable = true;

  /// UI 相关日志（构建、滚动、Tab 切换等）
  static bool ui = false;

  /// WebSocket 相关日志
  static bool ws = false;

  /// BTC ticker 诊断日志，默认关闭，仅用于本地 Debug 排查。
  static bool btcTicker = false;

  /// MSXAPI/数据处理相关日志
  static bool api = true;
}

/// 通用日志（UI 相关的日志），受 MSXSpotDebug.ui 控制
void spotLog(Object? message, {String tag = 'Spot'}) {
  if (MSXSpotDebug.enable && MSXSpotDebug.ui) {
  }
}

/// WS 日志
void spotWsLog(Object? message, {String tag = 'SpotWS'}) {
  if (MSXSpotDebug.enable && MSXSpotDebug.ws) {
  }
}

/// MSXAPI 日志
void spotApiLog(Object? message, {String tag = 'SpotAPI'}) {
  if (MSXSpotDebug.enable && MSXSpotDebug.api) {
  }
}

/// 错误日志
void spotError(Object? message,
    {Object? error, StackTrace? stackTrace, String tag = 'SpotError'}) {
  if (MSXSpotDebug.enable) {
    if (error != null) {
    }
    if (stackTrace != null) {
    }
  }
}
