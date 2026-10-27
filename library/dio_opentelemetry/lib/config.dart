import 'package:opentelemetry/sdk.dart'
    show CollectorExporter, BatchSpanProcessor, TracerProviderBase, Resource;
import 'package:opentelemetry/api.dart'
    show
        registerGlobalTracerProvider,
        registerGlobalTextMapPropagator,
        W3CTraceContextPropagator,
        Attribute;

/// OpenTelemetry environment configuration
enum OpenTelemetryEnvironment {
  dev,
  test,
  pre,
  prod,
}

/// OpenTelemetry configuration class
class OpenTelemetryConfig {
  /// Collector endpoints for different environments
  /// 客户端上报已在 main.dart / MSXRequest 中关闭
  static const Map<OpenTelemetryEnvironment, String> _collectorEndpoints = {
    OpenTelemetryEnvironment.dev:
        'https://collector-client-dev.judata.online/otlp-http/v1/traces',
    OpenTelemetryEnvironment.test:
        'https://collector-client-test.judata.online/otlp-http/ex/traces',
    OpenTelemetryEnvironment.pre:
        'https://collector-client-pre.judata.online/otlp-http/v1/traces',
    OpenTelemetryEnvironment.prod:
        'https://collector-client-prod.judata.online/otlp-http/v1/traces',
  };

  /// Configure OpenTelemetry with the specified environment
  static void configure({
    OpenTelemetryEnvironment environment = OpenTelemetryEnvironment.dev,
    String? serviceName = 'flutter-app',
    String? namespace = 'flutter-app',
    String? serviceVersion = '1.0.0',
    String? deviceName = '',
    String? authToken = '',
  }) {
    final endpoint = _collectorEndpoints[environment]!;

    final tracerProvider = TracerProviderBase(
      processors: [
        BatchSpanProcessor(
          CollectorExporter(Uri.parse(endpoint),
              headers: {'Authorization': 'Bearer ' + authToken!}),
        ),
      ],
      resource: Resource([
        Attribute.fromString('service.name', serviceName ?? 'flutter-app'),
        Attribute.fromString('service.namespace', namespace ?? 'flutter'),
        Attribute.fromString('service.version', serviceVersion ?? '1.0.0'),
        Attribute.fromString('service.environment', environment.name),
        Attribute.fromString("device.name", deviceName ?? ''),
      ]),
    );

    registerGlobalTracerProvider(tracerProvider);
    registerGlobalTextMapPropagator(W3CTraceContextPropagator());
  }

  /// Get collector endpoint for environment
  static String getEndpoint(OpenTelemetryEnvironment environment) {
    return _collectorEndpoints[environment]!;
  }

  /// Get all available environments
  static List<OpenTelemetryEnvironment> getAvailableEnvironments() {
    return OpenTelemetryEnvironment.values;
  }
}
