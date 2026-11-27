import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry/sentry.dart';

import '../msx_env_config.dart';

class MSXSentryNetworkMetrics {
  static const _requests = 'msx.api.requests';
  static const _duration = 'msx.api.duration';
  static const _hiddenPath = ':path-hidden';
  static final _staticSegment = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,47}$');
  static final _parameterSegment = RegExp(r'^:[A-Za-z][A-Za-z0-9_-]{0,31}$');
  static final _opaqueSegment = RegExp(r'^(?:[0-9]+|(?:0x)?[0-9A-Fa-f-]{16,})$');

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

  /// 固定的应用相对路径可直接分类。调用方必须为动态参数和外部地址声明模板。
  static String routeFor(String path, {String? routeTemplate}) {
    if (routeTemplate != null) {
      if (!routeTemplate.startsWith('/') || routeTemplate.startsWith('//')) {
        return 'other';
      }
      final segments = routeTemplate.split('/').skip(1);
      return segments.every((part) => part.isEmpty ||
              _isStaticSegment(part) ||
              _parameterSegment.stringMatch(part) == part)
          ? routeTemplate
          : 'other';
    }

    final uri = Uri.tryParse(path);
    if (uri == null ||
        uri.hasAuthority ||
        uri.hasScheme ||
        !uri.path.startsWith('/')) {
      return 'other';
    }
    return uri.path
        .split('/')
        .map((part) => part.isEmpty || _isStaticSegment(part) ? part : _hiddenPath)
        .join('/');
  }

  static bool _isStaticSegment(String value) =>
      _staticSegment.stringMatch(value) == value &&
      !_opaqueSegment.hasMatch(value);

  static Uri? httpsEndpoint(Uri uri, {required String route}) {
    if (uri.scheme != 'https' || uri.host.isEmpty) return null;
    return Uri(
      scheme: 'https',
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: route == 'other' ? '/$_hiddenPath' : route,
    );
  }

  static void record({
    required MSXEnv environment,
    required String method,
    required String route,
    required String outcome,
    required Duration elapsed,
    int? status,
    String? businessCode,
    String? responseCode,
    Uri? endpoint,
  }) {
    try {
      final attributes = {
        'app.env': SentryAttribute.string(environment.name),
        'os.name': SentryAttribute.string(defaultTargetPlatform.name),
        'http.request.method': SentryAttribute.string(method),
        'http.route': SentryAttribute.string(route),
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
