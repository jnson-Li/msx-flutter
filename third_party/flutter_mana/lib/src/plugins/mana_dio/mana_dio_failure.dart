import 'package:dio/dio.dart';

/// 无 HTTP 响应的诊断快照：不持有原始请求、异常、请求体或鉴权信息。
class ManaDioFailure {
  const ManaDioFailure({
    required this.method,
    required this.endpoint,
    required this.type,
    required this.errorClass,
    required this.startedAt,
    required this.failedAt,
  });

  final String method;
  final String endpoint;
  final DioExceptionType type;
  final String? errorClass;
  final DateTime? startedAt;
  final DateTime failedAt;

  Duration? get duration {
    final start = startedAt;
    if (start == null) return null;
    final elapsed = failedAt.difference(start);
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  // 异常到达时立即复制安全字段；后续请求对象变化不会污染诊断快照。
  factory ManaDioFailure.fromException(DioException error) {
    final request = error.requestOptions;
    final start = request.extra['manaDioRequestStartTime'];
    final method = request.method.toUpperCase();
    return ManaDioFailure(
      method: const {'GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'HEAD', 'OPTIONS'}
              .contains(method)
          ? method
          : 'OTHER',
      endpoint: _safeEndpoint(request),
      type: error.type,
      // 仅保留类型，不保存 message/toString/stackTrace；这些可能带 URL、凭证或私有报文。
      errorClass: error.error?.runtimeType.toString(),
      startedAt: start is DateTime ? start : null,
      failedAt: DateTime.now(),
    );
  }

  static String _safeEndpoint(RequestOptions request) {
    // query、fragment、userinfo 一律剔除；路径中身份字段、地址、数字 ID、长凭证也脱敏。
    // URI 本身不合法时返回安全占位，不让诊断异常替换原业务异常。
    try {
      final uri = request.uri;
      var redactNext = false;
      final segments = <String>[];
      for (final segment in uri.pathSegments) {
        final sensitive = redactNext ||
            !RegExp(r'^[a-zA-Z][a-zA-Z0-9_.-]{0,47}$').hasMatch(segment) ||
            RegExp(r'^[A-Za-z0-9_-]{32,}$').hasMatch(segment) ||
            RegExp(r'^[a-fA-F0-9]{16,}$').hasMatch(segment) ||
            RegExp(r'^0x[a-fA-F0-9]+$').hasMatch(segment) ||
            RegExp(r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$')
                .hasMatch(segment);
        segments.add(sensitive ? '[redacted]' : segment);
        redactNext = const {
          'token',
          'accesstoken',
          'refreshtoken',
          'password',
          'passwd',
          'secret',
          'privatekey',
          'mnemonic',
          'signature',
          'jwt',
          'email',
          'userid',
          'uid',
          'address',
          'walletaddress',
          'listenkey',
          'apikey',
          'authorization',
          'key',
          'code',
          'phone',
          'mobile',
        }.contains(segment.toLowerCase().replaceAll(RegExp(r'[_-]'), ''));
      }
      final origin = uri.hasAuthority
          ? Uri(
                  scheme: uri.scheme,
                  host: uri.host,
                  port: uri.hasPort ? uri.port : null)
              .toString()
          : '';
      return '$origin/${segments.join('/')}';
    } on FormatException {
      return '[unavailable]';
    }
  }
}
