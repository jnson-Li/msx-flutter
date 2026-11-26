import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry/sentry.dart';

import '../msx_env_config.dart';
import 'msx_sentry_home_performance.dart';
import 'msx_sentry_pages.dart';

class MSXSentryNetworkMetrics {
  static const _requests = 'msx.api.requests';
  static const _duration = 'msx.api.duration';
  static final _knownEndpoints = {
    for (final page in MSXSentryHomePerformance.pagePaths)
      ...MSXSentryPages.readPathsFor(page),
    ...MSXSentryPages.cardQueryPaths,
  };

  static const _attributes = {
    'app.env',
    'os.name',
    'http.request.method',
    'http.route',
    'http.status_code',
    'network.outcome',
    'business.code',
    'business.response_code',
    'http.endpoint',
    'sentry.environment',
    'sentry.release',
    'sentry.sdk.name',
    'sentry.sdk.version',
  };

  static String environmentFor(MSXEnv environment) {
    switch (environment) {
      case MSXEnv.develop:
        return 'development';
      case MSXEnv.test:
        return 'qa';
      case MSXEnv.pre:
        return 'preproduction';
      case MSXEnv.prd:
        return 'production';
    }
  }

  static SentryMetric? beforeSend(SentryMetric metric) {
    if (metric.name != _requests && metric.name != _duration) return null;
    metric.attributes.removeWhere((key, _) => !_attributes.contains(key));
    return metric;
  }

  static Uri? httpsEndpoint(Uri uri) {
    if (uri.scheme != 'https' || uri.host.isEmpty) return null;
    return Uri(
      scheme: 'https',
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: _knownEndpoints.contains(uri.path) ? uri.path : '/:redacted',
    );
  }

  static void record({
    required MSXEnv environment,
    required String method,
    required String url,
    required String outcome,
    required Duration elapsed,
    int? status,
    String? businessCode,
    String? responseCode,
    Uri? endpoint,
  }) {
    try {
      final path = Uri.tryParse(url)?.path;
      final attributes = {
        'app.env': SentryAttribute.string(environment.name),
        'os.name': SentryAttribute.string(defaultTargetPlatform.name),
        'http.request.method': SentryAttribute.string(method),
        'http.route': SentryAttribute.string(
            _knownEndpoints.contains(path) ? path! : 'other'),
        'network.outcome': SentryAttribute.string(outcome),
        if (status != null) 'http.status_code': SentryAttribute.int(status),
        if (businessCode != null)
          'business.code': SentryAttribute.string(businessCode),
        if (responseCode != null)
          'business.response_code': SentryAttribute.string(responseCode),
      };
      Sentry.metrics.count(_requests, 1,
          attributes: endpoint == null
              ? attributes
              : {
                  ...attributes,
                  'http.endpoint': SentryAttribute.string(endpoint.toString()),
                });
      if (outcome != 'cancelled') {
        Sentry.metrics.distribution(
          _duration,
          elapsed.inMicroseconds / Duration.microsecondsPerMillisecond,
          unit: SentryMetricUnit.millisecond,
          attributes: attributes,
        );
      }
    } catch (error) {
      debugPrint('[SentryNetwork] recording failed: ${error.runtimeType}');
    }
  }

  static String dioOutcome(DioException error) {
    switch (error.type) {
      case DioExceptionType.cancel:
        return 'cancelled';
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'timeout';
      case DioExceptionType.badResponse:
        return 'http_error';
      case DioExceptionType.unknown:
        return error.error is FormatException
            ? 'decode_error'
            : 'network_error';
      default:
        return 'network_error';
    }
  }
}
