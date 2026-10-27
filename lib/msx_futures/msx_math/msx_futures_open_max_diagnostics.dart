import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';

/// Debug 构建中限频记录可开量排查数据，避免行情刷新时持续刷日志。
class MSXFuturesOpenMaxDiagnostics {
  /// 排查可开量时手动改为 true；关闭时这组诊断日志完全不输出。
  static const bool enabled = false;

  static final Map<String, DateTime> _lastLogAt = {};

  static void log({required String key, required String message}) {
    if (!enabled || !kDebugMode) return;

    final now = DateTime.now();
    final lastLogAt = _lastLogAt[key];
    if (lastLogAt != null && now.difference(lastLogAt).inSeconds < 5) return;

    _lastLogAt[key] = now;
    logger.w('[FuturesOpenMax][$key] $message');
  }
}
