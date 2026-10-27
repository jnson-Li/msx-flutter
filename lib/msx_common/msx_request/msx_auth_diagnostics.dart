import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/logger.dart';

/// 邮箱掩码展示，验证码、密码、凭证仅记录类型/长度；公开业务枚举与错误码原样输出。
Object? msxAuthLogValue(Object? value,
    {bool response = false, String key = ''}) {
  if (value == null || value is bool) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(
        k.toString(),
        msxAuthLogValue(v,
            response: response && ['code', 'msgInfo', 'error'].contains(k),
            key: k.toString())));
  }
  if (value is List) {
    return value.map((v) => msxAuthLogValue(v, response: response)).toList();
  }
  final text = value.toString();
  if (['email', 'userName', 'receiveAddress'].contains(key) &&
      RegExp(r'^[A-Za-z0-9._%+*\-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$').hasMatch(text)) {
    final parts = text.split('@');
    // 后端可能已部分脱敏；二次脱敏仍只保留首字母，星号前缀不再扩展。
    final prefix = parts.first.length > 1 && !parts.first.startsWith('*')
        ? String.fromCharCode(parts.first.runes.first) : '';
    return '$prefix***@${parts.last}';
  }
  final enumeration = const [
    'faBizType',
    'faType',
    'codeType',
    'msgType',
    'validateItemType',
    'priority',
    'isAnswer'
  ].contains(key);
  if ((enumeration || (response && key == 'code')) &&
      RegExp(r'^(?:[0-9]{1,6}|[A-Z][A-Z0-9_]{0,79})$').hasMatch(text)) {
    return value;
  }
  return {
    'redacted': true,
    'type': value.runtimeType.toString(),
    'length': text.length
  };
}

/// 只观察认证相关接口，原请求、响应、异常都原样交还 Dio；不重试、不改变认证结果。
class MSXAuthDiagnostics extends Interceptor {
  MSXAuthDiagnostics({void Function(String)? write})
      : _write = write ?? ((line) => logger.i(line));
  final void Function(String) _write;
  int _sequence = 0;
  static const _id = 'msxAuthDiagnosticId';
  static const _started = 'msxAuthDiagnosticStartedAt';
  static const _paths = [
    '/user/fa/getFaCheckItem',
    '/msg/doSendCode',
    '/user/fa/checkSendCode',
    '/user/fa/getFaResultV2',
    '/user/fa/getFaResult',
    '/authorize/passwd/publicKey',
    '/user/fa/item/resetPasswd',
    '/user/passkey',
    '/user/passkey/registration-begin',
    '/user/passkey/registration-finish',
    '/authorize/passkey/pre-check',
    '/authorize/passkey/authenticate-begin',
    '/authorize/passkey/authenticate-finish'
  ];

  bool _matches(RequestOptions options) =>
      _paths.any(options.uri.path.endsWith);

  void _emit(
      String stage, RequestOptions options, Map<String, Object?> fields) {
    // reqid 是已发送给网关的追踪号，区别于本地序号；只接受标准 UUID 形状，避免误打凭证。
    final headers = options.headers.map((k, v) => MapEntry(k.toLowerCase(), v));
    final trace = headers['reqid']?.toString() ?? '';
    final now = DateTime.now().toUtc();
    final started = options.extra[_started];
    final label = options.uri.path.contains('/passkey') ? 'Auth passkey HTTP' : 'Auth recovery';
    _write('[$label] ${jsonEncode({
          'stage': stage,
          'requestId': options.extra[_id],
          'gatewayRequestId': RegExp(r'^(?:[a-fA-F0-9]{32}|[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12})$').hasMatch(trace) ? trace : null,
          'timeUtc': now.toIso8601String(),
          if (started is int) 'elapsedMs': now.millisecondsSinceEpoch - started,
          'method': options.method,
          'host': options.uri.host,
          'path': options.uri.path,
          ...fields
        })}');
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_matches(options)) {
      options.extra[_id] = ++_sequence;
      options.extra[_started] = DateTime.now().toUtc().millisecondsSinceEpoch;
      // URI 中的查询串单独脱敏；Header 只记录文档要求项的存在性，绝不转储认证头。
      final headers =
          options.headers.map((k, v) => MapEntry(k.toLowerCase(), v));
      _emit('request', options, {
        'query': msxAuthLogValue(options.uri.queryParameters),
        'body': msxAuthLogValue(options.data),
        'headersPresent': {
          for (final name in ['tenant-id', 'app-os', 'device', 'lang', 'authorization'])
            name: headers[name]?.toString().isNotEmpty == true
        },
      });
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (_matches(response.requestOptions)) {
      _emit('response', response.requestOptions, {
        'httpStatus': response.statusCode,
        'body': msxAuthLogValue(response.data, response: true)
      });
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_matches(err.requestOptions)) {
      _emit('error', err.requestOptions, {
        'errorType': err.type.name,
        'httpStatus': err.response?.statusCode,
        'body': msxAuthLogValue(err.response?.data, response: true)
      });
    }
    handler.next(err);
  }
}
