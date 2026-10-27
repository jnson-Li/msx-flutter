import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 约束 config 响应与底层网络异常进入行为日志时的字段，避免记录整份配置或秘密值。
class MSXLineConfigDiagnostics {
  static const int maxResponsePreviewLength = 2048;
  static const int maxResponseInspectionLength = 8192;
  static const int maxErrorMessageLength = 256;

  static const _sensitiveKeyPattern =
      r'token|secret|password|authorization|signature|private[_-]?key|mnemonic|api[_-]?key|user[_-]?id|wallet[_-]?address';

  static String? responseBodyPreview(String body) {
    if (body.isEmpty) return null;

    final inputTruncated = body.length > maxResponseInspectionLength;
    final inspectedBody =
        inputTruncated ? body.substring(0, maxResponseInspectionLength) : body;
    Object? decoded;
    try {
      decoded = jsonDecode(inspectedBody);
    } on FormatException {
      decoded = _redactText(inspectedBody);
    }
    final safeBody = decoded is String
        ? _redactText(decoded)
        : jsonEncode(_redactValue(decoded));
    if (!inputTruncated && safeBody.length <= maxResponsePreviewLength) {
      return safeBody;
    }
    if (safeBody.length <= maxResponsePreviewLength) {
      return '$safeBody…[truncated]';
    }
    return '${safeBody.substring(0, maxResponsePreviewLength)}…[truncated]';
  }

  static Map<String, dynamic> errorFields(Object error) {
    final message = _errorMessage(error);
    final lowerMessage = message.toLowerCase();
    var category = 'network_error';
    final fields = <String, dynamic>{
      'error_type': error.runtimeType.toString()
    };

    if (error is SocketException) {
      category = _isDnsFailure(lowerMessage) ? 'dns_resolution' : 'socket';
      final errorCode = error.osError?.errorCode;
      if (errorCode != null) fields['os_error_code'] = errorCode;
    } else if (error is CertificateException) {
      category = 'tls_certificate';
      final errorCode = error.osError?.errorCode;
      if (errorCode != null) fields['os_error_code'] = errorCode;
    } else if (error is TlsException) {
      category = _isCertificateFailure(lowerMessage)
          ? 'tls_certificate'
          : 'tls_handshake';
      final errorCode = error.osError?.errorCode;
      if (errorCode != null) fields['os_error_code'] = errorCode;
    } else if (error.runtimeType.toString() == 'ClientException') {
      category = _isDnsFailure(lowerMessage)
          ? 'dns_resolution'
          : _isCertificateFailure(lowerMessage)
              ? 'tls_certificate'
              : lowerMessage.contains('handshake')
                  ? 'tls_handshake'
                  : 'http_client';
    } else if (error is TimeoutException) {
      category = 'timeout';
    } else if (error is FormatException) {
      category = 'response_parse';
    }

    fields['failure_category'] = category;
    if (message.isNotEmpty) {
      final safeMessage = _redactText(message);
      fields['error_message'] = safeMessage.length <= maxErrorMessageLength
          ? safeMessage
          : '${safeMessage.substring(0, maxErrorMessageLength)}…[truncated]';
    }
    return fields;
  }

  static Object? _redactValue(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString():
              RegExp(_sensitiveKeyPattern, caseSensitive: false)
                      .hasMatch(entry.key.toString())
                  ? '[REDACTED]'
                  : _redactValue(entry.value),
      };
    }
    if (value is List) return value.map(_redactValue).toList();
    if (value is String) return _redactText(value);
    return value;
  }

  static String _redactText(String value) {
    final sensitiveAssignment = RegExp(
      '("?($_sensitiveKeyPattern)"?\\s*[:=]\\s*)("[^"\\n]*"|[^,\\s&<>]+)',
      caseSensitive: false,
    );
    return value
        .replaceAllMapped(
            sensitiveAssignment, (match) => '${match[1]}"[REDACTED]"')
        .replaceAll(
          RegExp(r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b'),
          '[REDACTED_JWT]',
        )
        .replaceAll(
          RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b'),
          '[IP]',
        );
  }

  static String _errorMessage(Object error) {
    if (error.runtimeType.toString() == 'ClientException') {
      return error.toString();
    }
    if (error is SocketException) {
      final osMessage = error.osError?.message;
      return osMessage == null
          ? error.message
          : '${error.message} ($osMessage)';
    }
    if (error is TlsException) {
      final osMessage = error.osError?.message;
      return osMessage == null
          ? error.message
          : '${error.message} ($osMessage)';
    }
    if (error is TimeoutException) return error.message ?? '';
    if (error is FormatException) return 'Invalid response format';
    return '';
  }

  static bool _isDnsFailure(String message) =>
      message.contains('failed host lookup') ||
      message.contains('name or service not known') ||
      message.contains('nodename nor servname provided') ||
      message.contains('no address associated with hostname') ||
      message.contains('temporary failure in name resolution');

  static bool _isCertificateFailure(String message) =>
      message.contains('certificate') ||
      message.contains('certificat') ||
      message.contains('unknown ca') ||
      message.contains('unknown authority') ||
      message.contains('self-signed') ||
      message.contains('issuer') ||
      message.contains('trust anchor');
}
