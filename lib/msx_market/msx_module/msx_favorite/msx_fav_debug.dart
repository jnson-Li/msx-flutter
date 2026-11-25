/// Future 模块统一调试开关与日志工具
library fav_debug;

/// 总开关：置为 true 开启 future 模块日志
class MSXFavDebug {
  static bool enable = false;

  /// UI 相关日志（构建、滚动、Tab 切换等）
  static bool ui = true;

  /// WebSocket 相关日志
  static bool ws = true;

  /// MSXAPI/数据处理相关日志
  static bool api = true;
}

/// 通用日志
void favLog(Object? message, {String tag = 'MSXFav'}) {
  if (MSXFavDebug.enable) {
    if (tag == "FavUI" && !MSXFavDebug.ui) {
      return;
    }
  }
}

/// WS 日志
void favWsLog(Object? message, {String tag = 'FavWS'}) {
  if (MSXFavDebug.enable && MSXFavDebug.ws) {
  }
}

/// MSXAPI 日志
void favApiLog(Object? message, {String tag = 'FavAPI'}) {
  if (MSXFavDebug.enable && MSXFavDebug.api) {
  }
}

/// 错误日志
void logFavoriteError(
    Object? message, {
      Object? error,
      StackTrace? stackTrace,
      String tag = 'FavError',
    }) {
  if (MSXFavDebug.enable) {
    if (error != null) {
    }
    if (stackTrace != null) {
    }
  }
}
