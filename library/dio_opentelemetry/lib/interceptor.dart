import 'package:dio/dio.dart';
import 'package:opentelemetry/api.dart'
    show
        globalTracerProvider,
        globalTextMapPropagator,
        StatusCode,
        Span,
        Attribute,
        Context,
        contextWithSpan,
        TextMapSetter;

/// HTTP headers的TextMapSetter实现，用于注入trace context
class _HeaderSetter implements TextMapSetter<Map<String, dynamic>> {
  @override
  void set(Map<String, dynamic> carrier, String key, String value) {
    carrier[key] = value;
  }
}

/// OpenTelemetry Dio拦截器，用于追踪HTTP请求
class OpenTelemetryDioInterceptor extends Interceptor {
  static const String _instrumentationName = '@opentelemetry/dio-interceptor';

  late final tracer = globalTracerProvider.getTracer(_instrumentationName);

  // TextMapSetter实例，用于注入header
  static final _headerSetter = _HeaderSetter();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // 创建span
    final span = tracer.startSpan(
      '${options.method.toUpperCase()} ${options.uri.path.toString()}',
    );

    // 使用W3C Trace Context Propagator注入trace context到请求headers中
    final context = contextWithSpan(Context.current, span);
    globalTextMapPropagator.inject(context, options.headers, _headerSetter);

    // 添加请求相关的属性
    span.setAttributes([
      Attribute.fromString('http.method', options.method),
      Attribute.fromString('http.url', options.uri.toString()),
      Attribute.fromString('http.scheme', options.uri.scheme),
      Attribute.fromString('http.host', options.uri.host),
      Attribute.fromString('http.target', options.uri.path),
      Attribute.fromString(
        'user_agent.original',
        options.headers['user-agent'] ?? 'dio',
      ),
    ]);

    // 如果有查询参数，记录下来
    if (options.queryParameters.isNotEmpty) {
      span.setAttributes([
        Attribute.fromString(
          'http.query_params',
          options.queryParameters.toString(),
        ),
      ]);
    }

    // 将span存储在extra中，以便在后续的拦截器方法中使用
    options.extra['_otel_span'] = span;

    // 添加事件
    span.addEvent('request.start');

    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final span = response.requestOptions.extra['_otel_span'] as Span?;

    if (span != null) {
      try {
        // 记录响应信息
        final statusCode = response.statusCode ?? 0;
        span.setAttributes([
          Attribute.fromInt('http.status_code', statusCode),
          Attribute.fromInt(
            'http.response.size',
            response.data?.toString().length ?? 0,
          ),
        ]);

        // 根据状态码设置span状态
        if (statusCode >= 400) {
          span.setStatus(StatusCode.error, 'HTTP $statusCode');
        } else {
          span.setStatus(StatusCode.ok);
        }

        // 添加响应事件
        span.addEvent(
          'response.received',
          attributes: [Attribute.fromInt('response.status_code', statusCode)],
        );
      } finally {
        span.end();
      }
    }

    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final span = err.requestOptions.extra['_otel_span'] as Span?;

    if (span != null) {
      try {
        // 记录错误信息
        span.setStatus(StatusCode.error, err.message ?? 'Unknown error');

        span.setAttributes([
          Attribute.fromString('error.type', err.type.name),
          Attribute.fromString('error.message', err.message ?? 'Unknown error'),
        ]);

        // 如果有响应，记录状态码
        if (err.response != null) {
          span.setAttributes([
            Attribute.fromInt(
              'http.status_code',
              err.response!.statusCode ?? 0,
            ),
          ]);
        }

        // 记录异常
        span.recordException(err, stackTrace: err.stackTrace);

        // 添加错误事件
        span.addEvent(
          'error.occurred',
          attributes: [
            Attribute.fromString('error.type', err.type.name),
            Attribute.fromString(
              'error.message',
              err.message ?? 'Unknown error',
            ),
          ],
        );
      } finally {
        span.end();
      }
    }

    super.onError(err, handler);
  }
}
