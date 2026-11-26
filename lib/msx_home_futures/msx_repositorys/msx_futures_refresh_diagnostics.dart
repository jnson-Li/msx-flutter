import 'package:msx/msx_common/logger.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_updated_time.dart';
import 'package:flutter/foundation.dart';

/// 合约刷新诊断：当前全局关闭，不向控制台输出任何刷新诊断。
/// 如需恢复，可将 enabled 改回带 kDebugMode 默认值的 bool.fromEnvironment。
class MSXFuturesRefreshDiagnostics {
  static const bool enabled = false;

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

  /// 缺失/非法时间是协议诊断错误；只输出持仓白名单，不输出整包或非法时间原文。
  static void reportInvalidPositionUpdatedTime(
    Map fields, {
    required String socketType,
    String? wsTrace,
    void Function(String)? writeError,
  }) {
    if (!enabled) return;
    if (parseFuturesPositionUpdatedTime(fields['updatedTime']) != null) return;
    final details = <String, Object?>{
      'wsTrace': wsTrace,
      'socketType': socketType,
      ...positionIdentityMetadata(fields),
      ...positionUpdatedTimeMetadata(fields),
    };
    const event = 'position.websocket.invalid-updated-time';
    final payload =
        details.entries.map((entry) => '${entry.key}=${entry.value}').join(' ');
    if (writeError != null) {
      writeError('[FuturesRefresh][ERROR] $event $payload');
    } else {
      logger.e('[FuturesRefresh][ERROR] $event $payload');
    }
    // 显式开启诊断的 Release 测试包也可检索错误，避免 logger 构建过滤器屏蔽。
    log(event, {'level': 'error', ...details});
  }

  /// 入口只采集持仓身份和数值白名单；非法字段不输出原文，零数量不与缺失混淆。
  static Map<String, Object?> positionIdentityMetadata(Map fields) {
    final symbol = fields['symbol'];
    final side = fields['positionSide'];
    final rawSize = fields['positionSize'];
    final size = rawSize is String || rawSize is num
        ? Decimal.tryParse(rawSize.toString())
        : null;
    return {
      'symbol': symbol is String &&
              RegExp(r'^[a-zA-Z0-9_./-]{1,64}$').hasMatch(symbol)
          ? symbol
          : null,
      'positionSide': side == 'LONG' || side == 'SHORT' ? side : null,
      'positionSize': size?.toString(),
      'isZeroPosition': size == null ? null : size == Decimal.zero,
      'welfareAccount':
          fields['welfareAccount'] is bool ? fields['welfareAccount'] : null,
    };
  }

  /// 记录字段是否存在和解析状态；非法原文可能含秘密，禁止直接输出。
  static Map<String, Object?> positionUpdatedTimeMetadata(Map fields) => {
        'hasUpdatedTime': fields.containsKey('updatedTime'),
        'updatedTimeType': fields['updatedTime'].runtimeType.toString(),
        'updatedTimeValid':
            parseFuturesPositionUpdatedTime(fields['updatedTime']) != null,
        'updatedTime': parseFuturesPositionUpdatedTime(fields['updatedTime']),
      };

  /// 仅采集候选时序字段的数字值，不输出整包、用户标识或任意字符串。
  /// updatedTime 由持仓模型解析并参与比较，其余候选字段只诊断，不推断语义。
  static Map<String, Object?> positionEnvelopeMetadata(
      Map<String, dynamic> envelope) {
    final result = <String, Object?>{};
    for (final source
        in {'envelope': envelope, 'data': envelope['data']}.entries) {
      final fields = source.value;
      if (fields is! Map) continue;
      for (final key in [
        'timestamp',
        'ts',
        'time',
        'eventTime',
        'updateTime',
        'updatedTime',
        't',
        'et',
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
