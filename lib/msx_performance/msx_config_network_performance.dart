import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:http/http.dart' as http;

import 'msx_firebase_trace_context.dart';
import 'msx_page_performance.dart';

/// 仅隔离统计 SDK，业务仍使用原来的 http 请求与错误处理。
abstract class MSXConfigHttpMetric {
  Future<void> start();
  void attribute(String name, String value);
  void response(http.Response response);
  Future<void> stop();
}

class _FirebaseConfigHttpMetric implements MSXConfigHttpMetric {
  _FirebaseConfigHttpMetric(String url)
      : _metric =
            FirebasePerformance.instance.newHttpMetric(url, HttpMethod.Get);
  final HttpMetric _metric;
  @override
  Future<void> start() => _metric.start();
  @override
  void attribute(String name, String value) =>
      _metric.putAttribute(name, value);
  @override
  void response(http.Response response) {
    _metric.httpResponseCode = response.statusCode;
    _metric.responsePayloadSize = response.bodyBytes.length;
    _metric.responseContentType = response.headers['content-type'];
  }

  @override
  Future<void> stop() => _metric.stop();
}

/// config.json 的逐请求网络统计，不计 JSON 解析、线路选择和诊断日志耗时。
class MSXConfigNetworkPerformance {
  MSXConfigNetworkPerformance({
    required this.metricFactory,
    required this.enabled,
    Future<http.Response> Function(Uri)? request,
    MSXFirebaseTraceContext Function()? contextProvider,
  })  : request = request ?? http.get,
        contextProvider = contextProvider ?? MSXFirebaseTraceContext.current;

  static final instance = MSXConfigNetworkPerformance(
    metricFactory: _FirebaseConfigHttpMetric.new,
    enabled: () => MSXPagePerformance.isCollectionAllowed(
        firebaseInitialized: Firebase.apps.isNotEmpty),
  );

  final MSXConfigHttpMetric Function(String url) metricFactory;
  final bool Function() enabled;
  final Future<http.Response> Function(Uri) request;
  final MSXFirebaseTraceContext Function() contextProvider;

  Future<http.Response> get(Uri uri, {required String trigger}) async {
    MSXConfigHttpMetric? metric;
    // 统计仅接受配置文件路径；URL 去除账号信息、query 和 fragment。
    // SDK 创建、配置或启动失败时仍请求原地址，不影响既有线路回退逻辑。
    try {
      if (enabled() &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty &&
          uri.path == '/public/app/config.json') {
        final safeUrl = Uri(
          scheme: uri.scheme,
          host: uri.host,
          port: uri.hasPort ? uri.port : null,
          path: uri.path,
        ).toString();
        final context = contextProvider();
        metric = metricFactory(safeUrl);
        metric.attribute('build_mode', context.buildMode.name);
        metric.attribute('app_env', context.appEnv.name);
        metric.attribute('request_type', 'config');
        metric.attribute(
            'trigger',
            const ['startup', 'network_restored'].contains(trigger)
                ? trigger
                : 'other');
        await metric.start();
      }
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
      await _stop(metric);
      metric = null;
    }

    try {
      final response = await request(uri);
      if (metric != null) {
        try {
          metric.response(response);
        } catch (error) {
          MSXPagePerformance.reportFailure(error);
        }
      }
      return response;
    } finally {
      // http.get 已接收完整响应体才返回；异常也结束，原异常继续交给业务层。
      await _stop(metric);
    }
  }

  static Future<void> _stop(MSXConfigHttpMetric? metric) async {
    if (metric == null) return;
    try {
      await metric.stop();
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
    }
  }
}
