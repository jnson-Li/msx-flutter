import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

/// 余额链路专用诊断，不改变公共日志规则，也不输出原始余额或用户标识。
class MSXFuturesBalanceDiagnostics {
  static const fields = [
    'availableBalanceBase',
    'availableBalance',
    'walletBalance',
    'isolatedMargin',
    'crossedMargin',
    'openOrderMarginFrozen',
  ];

  // 每次进程生成独立密钥且永不输出，避免金额范围较小时被离线枚举反推。
  // tag 只用于同一进程内对照 WS/HTTP，不表示服务端版本或时间先后。
  static final _hmac = Hmac(
    sha256,
    List<int>.generate(32, (_) => Random.secure().nextInt(256)),
  );

  static String _tag(Object value) =>
      _hmac.convert(utf8.encode(jsonEncode(value))).toString().substring(0, 24);

  static String? _coin(Object? value) =>
      value is String && RegExp(r'^[a-zA-Z0-9_.-]{1,32}$').hasMatch(value)
          ? value.toLowerCase()
          : null;

  static Decimal? _amount(Object? value) => value is String || value is int
      ? Decimal.tryParse(value.toString())
      : null;

  /// 字段存在性和精确十进制状态独立记录；非法原文不进入日志或摘要。
  static Map<String, Object?> metadata(Map fieldsMap, {Map? previous}) {
    final coin = _coin(fieldsMap['coin']);
    final comparable =
        coin != null && previous != null && coin == _coin(previous['coin']);
    final result = <String, Object?>{
      'coin': coin,
      'comparable': comparable,
    };
    final snapshot = <Object?>[coin];
    for (final field in fields) {
      final raw = fieldsMap[field];
      final amount = _amount(raw);
      final status = !fieldsMap.containsKey(field)
          ? 'missing'
          : raw == null
              ? 'null'
              : raw == ''
                  ? 'empty'
                  : amount == null
                      ? 'invalid'
                      : 'valid';
      result['${field}Status'] = status;
      snapshot.add([field, status, amount?.toString()]);
      if (amount != null) {
        result['${field}Tag'] = _tag([field, amount.toString()]);
      }
      if (comparable) {
        final oldAmount = _amount(previous[field]);
        result['${field}Changed'] =
            amount == null || oldAmount == null ? null : amount != oldAmount;
        result['${field}Direction'] = amount == null || oldAmount == null
            ? null
            : amount < oldAmount
                ? 'down'
                : amount > oldAmount
                    ? 'up'
                    : 'same';
      }
    }
    result['snapshotTag'] = _tag(snapshot);
    result.addAll(
        accountingMetadata(fieldsMap, previous: comparable ? previous : null));
    return result;
  }

  /// 只核对十进制恒等式，不把待确认的后端字段口径当作结算正确性结论。
  /// 不记录余额/差额原文；含委托冻结和不含委托冻结的两种关系分别展示。
  static Map<String, Object?> accountingMetadata(Map values, {Map? previous}) {
    const keys = [
      'availableBalanceBase',
      'walletBalance',
      'isolatedMargin',
      'crossedMargin',
      'openOrderMarginFrozen'
    ];
    List<Decimal>? parse(Map source) {
      final parsed = keys.map((key) => _amount(source[key])).toList();
      return parsed.any((value) => value == null)
          ? null
          : parsed.cast<Decimal>();
    }

    final current = parse(values);
    if (current == null) return {'accountingInputsValid': false};
    final base = current[0];
    final netPositions = current[1] - current[2] - current[3];
    final result = <String, Object?>{
      'accountingInputsValid': true,
      'crossMarginPositive': current[3] > Decimal.zero,
      'baseEqualsWalletLessPositions': base == netPositions,
      'baseEqualsWalletLessPositionsAndOrders':
          base == netPositions - current[4],
      'baseEqualsWalletBeforeCrossDeduction': base == current[1] - current[2],
    };
    if (previous != null &&
        _coin(values['coin']) != null &&
        _coin(values['coin']) == _coin(previous['coin'])) {
      final old = parse(previous);
      if (old != null) {
        final netChange = (current[1] - old[1]) -
            (current[2] - old[2]) -
            (current[3] - old[3]);
        result['deltaBaseEqualsDeltaWalletLessPositions'] =
            base - old[0] == netChange;
        result['deltaBaseEqualsDeltaWalletLessPositionsAndOrders'] =
            base - old[0] == netChange - (current[4] - old[4]);
      }
    }
    return result;
  }

  /// 过滤前仅记录固定事件种类和 key 校验状态，绝不输出凭据后缀或错误原文。
  static Map<String, Object?> privateEnvelopeMetadata(
    Map envelope, {
    required bool rwa,
    required Iterable<String> activeKeys,
  }) {
    final raw = envelope['event'];
    final separator = raw is String ? raw.indexOf('@') : -1;
    final event = raw is String
        ? (separator < 0 ? raw : raw.substring(0, separator))
        : null;
    const known = {
      'balance',
      'trade',
      'order',
      'position',
      'entrust',
      'profit',
      'track_entrust',
      'notify',
      'user_profile',
      'news'
    };
    final keyMatches = separator < 0
        ? null
        : activeKeys.contains((raw as String).substring(separator + 1));
    final code = envelope['code'];
    return {
      'eventKind': known.contains(event)
          ? event
          : raw == null && envelope.containsKey('code')
              ? 'ack'
              : 'unknown',
      'exactEventName': raw is String && separator < 0 && known.contains(raw),
      'hasKeySuffix': separator >= 0,
      'activeKeyCount': rwa ? activeKeys.length : null,
      'keyMatches': rwa ? keyMatches : null,
      'dataType': envelope['data'].runtimeType.toString(),
      'hasRequestId': envelope['id'] != null,
      'ackCode': const {0, 1, 2}.contains(code) ? code : null,
      'rwaFilterReason': !rwa
          ? null
          : code == 2 && activeKeys.isNotEmpty
              ? 'invalid-listen-key'
              : raw is! String
                  ? 'event-missing'
                  : activeKeys.isEmpty
                      ? 'no-active-key'
                      : keyMatches == false
                          ? 'key-mismatch'
                          : event == 'news'
                              ? 'control-event'
                              : !known.contains(event)
                                  ? 'unsupported-event'
                                  : envelope['data'] is! Map
                                      ? 'invalid-data'
                                      : 'pass',
    };
  }

  static void log(
    String event, {
    required Map fieldsMap,
    Map? previous,
    Map<String, Object?> context = const {},
  }) {
    if (!MSXFuturesRefreshDiagnostics.enabled) return;
    final details = metadata(fieldsMap, previous: previous);
    final status = <String, Object?>{};
    final tags = <String, Object?>{};
    final accounting = <String, Object?>{};
    // iOS/Flutter 可能截断长行；按状态、摘要、精确对账拆分并重复关联上下文。
    // 真实金额始终不进入输出，不能为减少日志长度改用浮点或舍入后的值。
    for (final entry in details.entries) {
      final key = entry.key;
      if (key.endsWith('Direction') ||
          key.startsWith('baseEquals') ||
          key.startsWith('deltaBase') ||
          key == 'crossMarginPositive' ||
          key == 'accountingInputsValid') {
        accounting[key] = entry.value;
      } else if (key.endsWith('Tag') && key != 'snapshotTag') {
        tags[key] = entry.value;
      } else {
        status[key] = entry.value;
      }
    }
    MSXFuturesRefreshDiagnostics.log(event, {...context, ...status});
    final link = {
      'coin': details['coin'],
      'snapshotTag': details['snapshotTag']
    };
    MSXFuturesRefreshDiagnostics.log(
        '$event.tags', {...context, ...link, ...tags});
    MSXFuturesRefreshDiagnostics.log(
        '$event.accounting', {...context, ...link, ...accounting});
  }
}
