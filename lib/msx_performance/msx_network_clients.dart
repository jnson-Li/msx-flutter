import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

import 'msx_network_performance.dart';
import 'msx_page_performance.dart';

/// 与现有鉴权、代理及错误拦截器独立；自定义 adapter 可继续替换。
Dio msxCreateMonitoredDio(
    [BaseOptions? options, MSXNetworkPerformance? performance]) {
  final dio = Dio(options);
  dio.interceptors.add(
      MSXNetworkInterceptor(performance ?? MSXNetworkPerformance.instance));
  return dio;
}

class MSXNetworkInterceptor extends Interceptor {
  MSXNetworkInterceptor(this.performance);
  final MSXNetworkPerformance performance;
  final _spans = Expando<MSXNetworkSpan>();

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final span = await performance.begin(options.uri, options.method, 'dio');
    if (span != null) _spans[options] = span;
    handler.next(options);
  }

  static String? _firstHeader(Response<dynamic>? response, String key) {
    final values = response?.headers.map[key];
    return values == null || values.isEmpty ? null : values.first;
  }

  // 普通响应已由 Dio 收完正文；stream 响应等待消费结束/取消再结束计时。
  void _complete(RequestOptions options, Response<dynamic>? response) {
    final span = _spans[options];
    _spans[options] = null;
    if (span == null) return;
    span.status = response?.statusCode;
    span.contentType = _firstHeader(response, Headers.contentTypeHeader);
    final body = response?.data;
    if (body is ResponseBody) {
      body.stream = span.observe(body.stream);
    } else {
      // 不序列化/复制业务数据估算大小；未知长度保持未知。
      final length = int.tryParse(
          _firstHeader(response, Headers.contentLengthHeader) ?? '');
      if (length != null && length >= 0) span.bytes = length;
      span.finish();
    }
  }

  @override
  void onResponse(
      Response<dynamic> response, ResponseInterceptorHandler handler) {
    try {
      _complete(response.requestOptions, response);
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // 非 2xx/取消等错误必须立即结束；不能等待调用方消费错误响应的流。
    final span = _spans[err.requestOptions];
    _spans[err.requestOptions] = null;
    if (span != null) {
      span.status = err.response?.statusCode;
      span.finish(
          outcome: err.type == DioExceptionType.cancel ? 'cancelled' : 'error');
    }
    handler.next(err);
  }
}

/// 直接 HTTP 同样共享采样预算；不覆盖 Zone client，保留现有测试和代理注入。
class MSXPerformanceHttpClient extends http.BaseClient {
  MSXPerformanceHttpClient(this.inner, {MSXNetworkPerformance? performance})
      : performance = performance ?? MSXNetworkPerformance.instance;
  final http.Client inner;
  final MSXNetworkPerformance performance;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final span = await performance.begin(request.url, request.method, 'http');
    try {
      final response = await inner.send(request);
      if (span == null) return response;
      span.status = response.statusCode;
      span.contentType = response.headers['content-type'];
      return http.StreamedResponse(
          span.observe(response.stream), response.statusCode,
          contentLength: response.contentLength,
          request: response.request,
          headers: response.headers,
          isRedirect: response.isRedirect,
          persistentConnection: response.persistentConnection,
          reasonPhrase: response.reasonPhrase);
    } catch (_) {
      span?.finish(outcome: 'error');
      rethrow;
    }
  }

  @override
  void close() => inner.close();
}

Future<http.Response> msxMonitoredHttpGet(Uri uri) async {
  final client = MSXPerformanceHttpClient(http.Client());
  try {
    return await client.get(uri);
  } finally {
    client.close();
  }
}
