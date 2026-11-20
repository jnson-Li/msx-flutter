import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_performance/firebase_performance.dart';

import 'msx_firebase_trace_context.dart';
import 'msx_page_performance.dart';

/// 只上传请求元数据和已校验的业务错误码。
abstract class MSXNetworkMetric {
  Future<void> start();
  void attribute(String name, String value);
  void response(int? status, int? bytes, String? contentType);
  Future<void> stop();
}

class _FirebaseNetworkMetric implements MSXNetworkMetric {
  _FirebaseNetworkMetric(String url, String method)
      : metric = FirebasePerformance.instance.newHttpMetric(
            url,
            HttpMethod.values
                .firstWhere((v) => v.name.toUpperCase() == method));
  final HttpMetric metric;
  @override
  Future<void> start() => metric.start();
  @override
  void attribute(String name, String value) => metric.putAttribute(name, value);
  @override
  void response(int? status, int? bytes, String? contentType) {
    metric.httpResponseCode = status;
    metric.responsePayloadSize = bytes;
    metric.responseContentType = contentType;
  }

  @override
  Future<void> stop() => metric.stop();
}

/// 所有通道共享预算，先限流再跨平台调用。仅限制指标，不影响业务请求。
/// 时间采用单调时钟；接口表有界，避免动态路径和长期运行导致内存增长。
class MSXNetworkPerformance {
  MSXNetworkPerformance({
    required this.metricFactory,
    required this.enabled,
    MSXFirebaseTraceContext Function()? contextProvider,
    Duration Function()? now,
    this.endpointInterval = const Duration(seconds: 5),
    this.window = const Duration(minutes: 1),
    this.maxPerWindow = 60,
    this.maxConcurrent = 16,
    this.maxEndpoints = 256,
    this.traceTimeout = const Duration(seconds: 60),
  })  : contextProvider = contextProvider ?? MSXFirebaseTraceContext.current,
        now = now ?? (() => _clock.elapsed);

  static final _clock = Stopwatch()..start();
  static final instance = MSXNetworkPerformance(
    metricFactory: _FirebaseNetworkMetric.new,
    enabled: () => MSXPagePerformance.isCollectionAllowed(
        firebaseInitialized: Firebase.apps.isNotEmpty),
  );
  final MSXNetworkMetric Function(String url, String method) metricFactory;
  final bool Function() enabled;
  final MSXFirebaseTraceContext Function() contextProvider;
  final Duration Function() now;
  final Duration endpointInterval, window, traceTimeout;
  final int maxPerWindow, maxConcurrent, maxEndpoints;
  final _endpoints = <String, Duration>{};
  Duration _windowStart = Duration.zero;
  int _count = 0, _active = 0;

  /// config.json 由既有专用监控负责；Firebase 传输自身不再次采集。
  /// URL 删除凭证和查询参数，动态 ID/地址/长串按段归一化，不更改实际请求。
  static String? safeUrl(Uri uri) {
    if (!['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.path == '/public/app/config.json' ||
        uri.host == 'firebaselogging.googleapis.com' ||
        uri.host == 'firebaseinstallations.googleapis.com') {
      return null;
    }
    final segments = uri.pathSegments.map((s) {
      if (RegExp(r'^\d+$').hasMatch(s) ||
          s.length >= 24 ||
          RegExp(r'^[0-9a-fA-F-]{16,}$').hasMatch(s)) {
        return ':id';
      }
      return s;
    }).toList();
    return Uri(
            scheme: uri.scheme,
            host: uri.host,
            port: uri.hasPort ? uri.port : null,
            pathSegments: segments)
        .toString();
  }

  Future<MSXNetworkSpan?> begin(Uri uri, String method, String source) async {
    MSXNetworkMetric? metric;
    var reserved = false;
    try {
      if (!enabled()) return null;
      final url = safeUrl(uri);
      final verb = method.toUpperCase();
      if (url == null ||
          !const [
            'GET',
            'POST',
            'PUT',
            'DELETE',
            'PATCH',
            'HEAD',
            'OPTIONS',
            'CONNECT',
            'TRACE'
          ].contains(verb)) {
        return null;
      }
      final time = now();
      if (time - _windowStart >= window) {
        _windowStart = time;
        _count = 0;
      }
      final key = '$verb $url';
      final previous = _endpoints[key];
      if (_active >= maxConcurrent ||
          _count >= maxPerWindow ||
          (previous != null && time - previous < endpointInterval)) {
        return null;
      }
      if (_endpoints.length >= maxEndpoints) {
        _endpoints.remove(_endpoints.keys.first);
      }
      _endpoints[key] = time;
      _count++;
      _active++;
      reserved = true;
      final context = contextProvider();
      metric = metricFactory(url, verb);
      metric.attribute('build_mode', context.buildMode.name);
      metric.attribute('app_env', context.appEnv.name);
      metric.attribute('request_source',
          const ['dio', 'http'].contains(source) ? source : 'other');
      await metric.start();
      return MSXNetworkSpan._(metric, () => _active--, traceTimeout);
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
      if (reserved) _active--;
      if (metric != null) unawaited(_safeStop(metric));
      return null;
    }
  }

  static Future<void> _safeStop(MSXNetworkMetric metric) async {
    try {
      await metric.stop();
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
    }
  }
}

/// 完成、流错误、取消、超时只结束一次，结束上报不阻塞业务响应。
/// 超时仅释放统计资源，不改变 HTTP 超时、重试或流的生命周期。
class MSXNetworkSpan {
  MSXNetworkSpan._(this.metric, this.release, Duration timeout) {
    _timer = Timer(timeout, () => finish(outcome: 'timeout'));
  }
  final MSXNetworkMetric metric;
  final void Function() release;
  Timer? _timer;
  bool _finished = false;
  int? status;
  String? contentType;
  int? bytes;

  void finish({String outcome = 'complete', String? businessErrorCode}) {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    release();
    try {
      metric.attribute('outcome', outcome);
      metric.response(status, bytes, contentType);
      if (businessErrorCode != null) {
        metric.attribute('business_error_code', businessErrorCode);
      }
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
    }
    unawaited(MSXNetworkPerformance._safeStop(metric));
  }

  /// 逐块计数，不缓冲/复制正文；透传背压、原错误和取消。
  Stream<T> observe<T extends List<int>>(Stream<T> stream) {
    late StreamController<T> controller;
    StreamSubscription<T>? subscription;
    controller = StreamController<T>(
        sync: true,
        onListen: () {
          subscription = stream.listen((chunk) {
            bytes = (bytes ?? 0) + chunk.length;
            controller.add(chunk);
          }, onError: (Object error, StackTrace stack) {
            finish(outcome: 'error');
            controller.addError(error, stack);
          }, onDone: () {
            bytes ??= 0;
            finish();
            controller.close();
          });
        },
        onPause: () => subscription?.pause(),
        onResume: () => subscription?.resume(),
        onCancel: () {
          finish(outcome: 'cancelled');
          return subscription?.cancel();
        });
    return controller.stream;
  }
}
