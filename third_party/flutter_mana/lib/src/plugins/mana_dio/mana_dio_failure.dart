import 'dart:convert';

import 'package:dio/dio.dart';

import 'curl_utils.dart';

/// 内部检查器的无响应诊断快照，采集时固定文本，避免请求后续变化影响排查。
class ManaDioFailure {
  const ManaDioFailure({
    required this.method,
    required this.endpoint,
    required this.type,
    required this.errorClass,
    required this.startedAt,
    required this.failedAt,
    this.curl = '',
    this.requestDetails = '',
    this.errorDetails = '',
  });

  final String curl;
  final String requestDetails;
  final String errorDetails;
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

  // 内部工具完整保留 URL、请求头、请求体与错误文本；仅生成文本，不改变原异常。
  factory ManaDioFailure.fromException(DioException error) {
    final request = error.requestOptions;
    final start = request.extra['manaDioRequestStartTime'];
    String endpoint;
    String curl;
    try {
      endpoint = request.uri.toString();
      curl = manaCurlRepresentation(request);
    } catch (failure) {
      // URI 或不可序列化请求体不能阻断原请求错误传播，详情保留具体生成失败原因。
      endpoint = request.path;
      curl = 'cURL unavailable: $failure';
    }
    return ManaDioFailure(
      method: request.method.toUpperCase(),
      endpoint: endpoint,
      curl: curl,
      requestDetails: 'URL: $endpoint\nMethod: ${request.method}\n'
          'Headers:\n${_format(request.headers)}\n'
          'Body:\n${_format(request.data)}',
      errorDetails: '${error.toString()}\n${error.stackTrace}',
      type: error.type,
      errorClass: error.error?.runtimeType.toString(),
      startedAt: start is DateTime ? start : null,
      failedAt: DateTime.now(),
    );
  }

  static String _format(Object? value) {
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      // FormData、Stream 等非 JSON 请求体仍提供其文本表示。
      return value.toString();
    }
  }
}
