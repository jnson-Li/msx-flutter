/// OnChain 模块统一调试开关与日志工具
library on_chain_debug;

/// 总开关：置为 true 开启 OnChain 模块日志
class MSXOnChainDebug {
  static bool enable = false;

  /// UI 相关日志（构建、滚动、Tab 切换等）
  static bool ui = false;

  /// WebSocket 相关日志
  static bool ws = false;

  /// MSXAPI/数据处理相关日志
  static bool api = false;
}

/// 通用日志（UI 相关的日志），受 MSXOnChainDebug.ui 控制
void onChainLog(Object? message, {String tag = 'OnChain'}) {
  if (MSXOnChainDebug.enable && MSXOnChainDebug.ui) {
  }
}

/// WS 日志
void logOnChainWebSocket(Object? message, {String tag = 'OnChainWS'}) {
  if (MSXOnChainDebug.enable && MSXOnChainDebug.ws) {
  }
}

/// MSXAPI 日志
void onChainApiLog(Object? message, {String tag = 'OnChainAPI'}) {
  if (MSXOnChainDebug.enable && MSXOnChainDebug.api) {
  }
}

/// 错误日志
void onChainError(Object? message,
    {Object? error, StackTrace? stackTrace, String tag = 'OnChainError'}) {
  if (MSXOnChainDebug.enable) {
    if (error != null) {
    }
    if (stackTrace != null) {
    }
  }
}
