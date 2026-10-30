import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'mana_dio_failure.dart';

class ManaDioCollector implements Interceptor {
  static final ManaDioCollector _instance = ManaDioCollector._internal();

  factory ManaDioCollector() => _instance;

  ManaDioCollector._internal();

  static const int _maxResponses = 1000;
  static const int _maxFailures = 1000;

  final ValueNotifier<List<Response>> responses = ValueNotifier(<Response>[]);

  final ValueNotifier<List<ManaDioFailure>> failures =
      ValueNotifier(<ManaDioFailure>[]);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['manaDioRequestStartTime'] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    addResponse(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // 有 HTTP 响应的失败仍沿用原列表；无响应失败只存脱敏元数据，绝不伪造响应。
    // 包含连接/DNS/TLS/超时/取消，错误对象继续原样交给调用方，不新增重试。
    if (err.response != null) {
      addResponse(err.response!);
    } else {
      final updated = List<ManaDioFailure>.from(failures.value)
        ..add(ManaDioFailure.fromException(err));
      if (updated.length > _maxFailures) {
        updated.removeAt(0);
      }
      failures.value = List.unmodifiable(updated);
    }
    handler.next(err);
  }

  void addResponse(Response response) {
    response.extra['manaDioRequestEndTime'] = DateTime.now();
    final updated = List<Response>.from(responses.value)..add(response);
    if (updated.length > _maxResponses) {
      updated.removeAt(0);
    }
    responses.value = updated;
  }

  void clear() {
    // 工具栏清空同时清理两类记录；两者各自最多保留最近 1000 条。
    responses.value = <Response>[];
    failures.value = <ManaDioFailure>[];
  }
}
