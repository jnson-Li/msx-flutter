import 'dart:async';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

bool shouldRefreshFuturesDirectory(
  MSXKlineMarketType market, {
  required bool forceRefresh,
}) =>
    forceRefresh || market != MSXKlineMarketType.rwaFutures;

/// 首次加载、弱网恢复和下拉重试共用一次配置恢复，配置有效后才启动行情。
class MSXFuturesConfigRecovery {
  Future<void>? _pending;
  bool _retryRequested = false;

  Future<void> run({
    required bool Function() isActive,
    required bool Function() hasUsableConfig,
    required Future<void> Function() loadConfig,
    required FutureOr<void> Function() onReady,
  }) {
    if (!isActive()) return Future.value();
    final pending = _pending;
    if (pending != null) {
      if (!hasUsableConfig()) _retryRequested = true;
      return pending;
    }
    _retryRequested = false;
    // 恢复网络或下拉发生在旧请求完成前时，记录一次补发意图。
    // 旧请求成功就复用结果；失败或仍无配置才补发，整轮最多两次，避免弱网无限重试。
    // 所有调用等待同一 Future，补发前再次检查生命周期，行情只在配置就绪后启动一次。
    final request = Future<void>.microtask(() async {
      for (var attempt = 0; attempt < 2 && isActive(); attempt++) {
        try {
          await loadConfig();
        } catch (_) {
          if (attempt == 0 && isActive() &&
              _retryRequested && !hasUsableConfig()) {
            _retryRequested = false;
            continue;
          }
          rethrow;
        }
        if (!isActive()) return;
        if (hasUsableConfig()) {
          await onReady();
          return;
        }
        if (!_retryRequested) return;
        _retryRequested = false;
      }
    }).whenComplete(() {
      _pending = null;
      _retryRequested = false;
    });
    _pending = request;
    return request;
  }
}
