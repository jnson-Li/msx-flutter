import 'package:flutter/foundation.dart';

/// 合约刷新诊断：Debug 默认开启，测试包可通过 dart-define 显式启用。
class MSXFuturesRefreshDiagnostics {
  static const bool enabled = bool.fromEnvironment(
    'MSX_FUTURES_REFRESH_DIAGNOSTICS',
    defaultValue: kDebugMode,
  );

  static int _sequence = 0;

  static String nextTraceId(String name) => '$name-${++_sequence}';

  static void log(String event, [Map<String, Object?> details = const {}]) {
    if (!enabled) return;
    final sequence = ++_sequence;
    final timestamp = DateTime.now().toIso8601String();
    final payload =
        details.entries.map((entry) => '${entry.key}=${entry.value}').join(' ');
    // 显式开启的 Profile/Release 测试包也必须输出，避免被 logger 的构建过滤器屏蔽。
    debugPrint('[FuturesRefresh][$sequence][$timestamp] $event $payload');
  }

  /// 仅采集候选时序字段的数字值，不输出整包、用户标识或任意字符串。
  /// 字段语义需与后端确认；这些值只用于诊断，不作为消息新旧的判定依据。
  static Map<String, Object?> positionEnvelopeMetadata(
      Map<String, dynamic> envelope) {
    final result = <String, Object?>{};
    for (final source in {'envelope': envelope, 'data': envelope['data']}.entries) {
      final fields = source.value;
      if (fields is! Map) continue;
      for (final key in [
        'timestamp',
        'ts',
        'time',
        'eventTime',
        'updateTime',
        'version',
        'sequence',
        'seq',
      ]) {
        final value = fields[key];
        if (value is num && value.isFinite) {
          result['${source.key}.$key'] = value;
        } else if (value is String && RegExp(r'^\d{1,20}$').hasMatch(value)) {
          result['${source.key}.$key'] = value;
        }
      }
    }
    return result;
  }
}
