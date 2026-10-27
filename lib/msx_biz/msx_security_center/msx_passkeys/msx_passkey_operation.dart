import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';

/// 一次性 challenge 和系统凭证只在本次操作内保存，不进入页面缓存或日志。
class MSXPasskeyChallenge {
  const MSXPasskeyChallenge(this.requestId, this.options);
  final String? requestId;
  final String? options;
}

class MSXPasskeyOperation {
  MSXPasskeyOperation(
      {this.timeout = const Duration(minutes: 2), void Function(String)? write})
      : _write = write ?? ((line) {});
  final void Function(String) _write;
  static int _sequence = 0;
  final Duration timeout;
  bool busy = false;
  bool _disposed = false;

  void dispose() => _disposed = true;

  // begin、原生认证和 finish 串行执行。取消与销毁不发 finish，重试必须重新 begin。
  Future<T?> run<T>({
    required Future<MSXPasskeyChallenge> Function() begin,
    required Future<String> Function(String) native,
    required Future<T?> Function(String requestId, String credential) finish,
    required bool registration,
    void Function(bool loading)? onLoading,
  }) async {
    if (_disposed || busy) {
      _write('[Auth passkey] ${jsonEncode({
            'stage': 'ignored',
            'disposed': _disposed,
            'busy': busy
          })}');
      return null;
    }
    final operationId = ++_sequence;
    final watch = Stopwatch()..start();
    var waitingAt = 'begin';
    // 只输出阶段与类型，禁止记录 options、challenge、requestId、credential 或异常全文。
    void trace(String stage, [Map<String, Object?> fields = const {}]) =>
        _write('[Auth passkey] ${jsonEncode({
              'operationId': operationId,
              'operation': registration ? 'register' : 'authenticate',
              'stage': stage,
              'elapsedMs': watch.elapsedMilliseconds,
              ...fields
            })}');
    busy = true;
    try {
      onLoading?.call(true);
      trace('begin.request');
      final challenge = await begin().timeout(timeout);
      trace('begin.response', {
        'hasRequestId': challenge.requestId?.isNotEmpty == true,
        'optionsLength': challenge.options?.length ?? 0
      });
      waitingAt = 'options.validate';
      if (_disposed) return null;
      if (challenge.requestId?.trim().isNotEmpty != true) {
        throw const FormatException('Missing passkey request ID');
      }
      final options = jsonDecode(challenge.options ?? '');
      if (options is! Map ||
          options['challenge'] is! String ||
          (options['challenge'] as String).isEmpty) {
        throw const FormatException('Invalid passkey options');
      }
      final rp = registration && options['rp'] is Map
          ? options['rp']['id']
          : options['rpId'];
      if (rp is! String || rp.isEmpty || rp.contains('/') || rp.contains(':')) {
        throw const FormatException('Invalid relying party');
      }
      trace('options.valid');
      onLoading?.call(false);
      waitingAt = 'native';
      trace('native.request');
      final credential = await native(challenge.options!).timeout(timeout);
      trace('native.response', {'credentialLength': credential.length});
      waitingAt = 'credential.validate';
      if (_disposed) {
        trace('disposed');
        return null;
      }
      final decoded = jsonDecode(credential);
      if (decoded is! Map ||
          decoded['id'] is! String ||
          (decoded['id'] as String).isEmpty ||
          decoded['response'] is! Map) {
        throw const FormatException('Invalid passkey result');
      }
      final response = decoded['response'] as Map;
      for (final field in registration
          ? ['clientDataJSON', 'attestationObject']
          : ['clientDataJSON', 'authenticatorData', 'signature']) {
        if (response[field] is! String || (response[field] as String).isEmpty) {
          throw const FormatException('Incomplete passkey result');
        }
      }
      onLoading?.call(true);
      waitingAt = 'finish';
      trace('finish.request');
      final result =
          await finish(challenge.requestId!, credential).timeout(timeout);
      trace('finish.response', {'resultPresent': result != null});
      if (_disposed) {
        trace('disposed');
        return null;
      }
      if (result == null || result is String && result.trim().isEmpty) {
        throw const FormatException('Missing passkey completion result');
      }
      trace('completed');
      return result;
    } on PlatformException catch (error) {
      if (error.code.contains('PASSKEY_CANCELLED') ||
          (error.message?.contains('PASSKEY_CANCELLED') ?? false)) {
        trace('cancelled', {'waitingAt': waitingAt});
        return null;
      }
      trace('error',
          {'waitingAt': waitingAt, 'errorType': error.runtimeType.toString()});
      rethrow;
    } catch (error) {
      trace(error is TimeoutException ? 'timeout' : 'error',
          {'waitingAt': waitingAt, 'errorType': error.runtimeType.toString()});
      rethrow;
    } finally {
      trace('released', {'disposed': _disposed});
      busy = false;
      if (!_disposed) onLoading?.call(false);
    }
  }
}
