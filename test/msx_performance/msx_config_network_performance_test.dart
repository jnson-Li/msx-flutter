import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_config_network_performance.dart';
import 'package:msx/msx_performance/msx_firebase_trace_context.dart';

void main() {
  final uri = Uri.parse('https://fixture.invalid/public/app/config.json');

  for (final status in [200, 503]) {
    test('HTTP $status 返回原响应，完整接收响应体后结束网络计时', () async {
      final metric = _Metric();
      final body = Completer<http.Response>();
      final response = http.Response.bytes(utf8.encode('配置'), status,
          headers: {'content-type': 'application/json'});
      final performance = MSXConfigNetworkPerformance(
        metricFactory: (_) => metric,
        enabled: () => true,
        request: (_) {
          metric.events.add('request');
          return body.future;
        },
        contextProvider: () => const MSXFirebaseTraceContext(
            buildMode: MSXFirebaseBuildMode.debug, appEnv: MSXEnv.test),
      );
      final pending = performance.get(uri, trigger: 'startup');
      await Future<void>.delayed(Duration.zero);
      expect(metric.events, ['start', 'request']);
      body.complete(response);
      expect(await pending, same(response));
      expect(metric.events, ['start', 'request', 'response', 'stop']);
      expect(metric.status, status);
      expect(metric.bytes, 6);
      expect(metric.attributes, {
        'build_mode': 'debug',
        'app_env': 'test',
        'request_type': 'config',
        'trigger': 'startup',
      });
    });
  }

  for (final error in [
    const SocketException('fixture'),
    TimeoutException('fixture'),
  ]) {
    test('${error.runtimeType} 保留原异常并结束统计', () async {
      final metric = _Metric();
      final performance = MSXConfigNetworkPerformance(
        metricFactory: (_) => metric,
        enabled: () => true,
        request: (_) async => throw error,
      );
      await expectLater(
          performance.get(uri, trigger: 'startup'), throwsA(same(error)));
      expect(metric.events, ['start', 'stop']);
      expect(metric.status, isNull);
    });
  }

  for (final stage in ['factory', 'attribute', 'start', 'response', 'stop']) {
    test('SDK $stage 失败不改变配置请求返回值', () async {
      final metric = _Metric()..failure = stage;
      final response = http.Response('{}', 200);
      var requests = 0;
      final performance = MSXConfigNetworkPerformance(
        metricFactory: (_) {
          if (stage == 'factory') throw StateError('fixture');
          return metric;
        },
        enabled: () => true,
        request: (_) async {
          requests++;
          return response;
        },
      );
      expect(await performance.get(uri, trigger: 'startup'), same(response));
      expect(requests, 1);
      expect(metric.events.where((e) => e == 'stop'),
          hasLength(stage == 'factory' ? 0 : 1));
    });
  }

  test('停止统计失败也不覆盖网络异常', () async {
    final metric = _Metric()..failure = 'stop';
    final error = TimeoutException('fixture');
    final performance = MSXConfigNetworkPerformance(
      metricFactory: (_) => metric,
      enabled: () => true,
      request: (_) async => throw error,
    );
    await expectLater(
        performance.get(uri, trigger: 'startup'), throwsA(same(error)));
  });

  test('SDK 未就绪或策略停用时不创建指标，仍请求配置', () async {
    final response = http.Response('{}', 200);
    final performance = MSXConfigNetworkPerformance(
      metricFactory: (_) => throw StateError('must not create'),
      enabled: () => false,
      request: (_) async => response,
    );
    expect(await performance.get(uri, trigger: 'startup'), same(response));
  });

  test('指标 URL 不含认证、query 或 fragment，实际请求地址保持原样', () async {
    final original = Uri.parse(
        'https://fixture:placeholder@fixture.invalid:8443/public/app/config.json?fixture=value#part');
    String? recorded;
    final metric = _Metric();
    final performance = MSXConfigNetworkPerformance(
      metricFactory: (url) {
        recorded = url;
        return metric;
      },
      enabled: () => true,
      request: (url) async {
        expect(url, original);
        return http.Response('{}', 200);
      },
    );
    await performance.get(original, trigger: 'unknown-value');
    expect(recorded, 'https://fixture.invalid:8443/public/app/config.json');
    expect(metric.attributes['trigger'], 'other');
  });

  test('其他接口不在配置文件监控范围内', () async {
    final performance = MSXConfigNetworkPerformance(
      metricFactory: (_) => throw StateError('must not create'),
      enabled: () => true,
      request: (_) async => http.Response('{}', 200),
    );
    expect(
        (await performance.get(Uri.parse('https://fixture.invalid/other'),
                trigger: 'startup'))
            .statusCode,
        200);
  });

  test('并行配置地址各自独立结束，先完成一个不会停止其他请求', () async {
    final metrics = <_Metric>[];
    final responses = <Completer<http.Response>>[];
    final performance = MSXConfigNetworkPerformance(
      metricFactory: (_) {
        final metric = _Metric();
        metrics.add(metric);
        return metric;
      },
      enabled: () => true,
      request: (_) {
        final response = Completer<http.Response>();
        responses.add(response);
        return response.future;
      },
    );
    final first = performance.get(uri, trigger: 'startup');
    final second = performance.get(uri, trigger: 'network_restored');
    await Future<void>.delayed(Duration.zero);
    responses[1].complete(http.Response('{}', 503));
    await second;
    expect(metrics[0].events, ['start']);
    expect(metrics[1].events.last, 'stop');
    expect(metrics[1].attributes['trigger'], 'network_restored');
    responses[0].complete(http.Response('{}', 200));
    await first;
    expect(metrics[0].events.last, 'stop');
  });

  test('启动配置请求前已安排 Firebase 初始化和 Debug Crashlytics 策略', () {
    // 启动入口依赖多种原生服务，此处校验调用位置；请求行为由上述隔离测试覆盖。
    final source = File('lib/main.dart').readAsStringSync();
    final initialize = source.indexOf('await Firebase.initializeApp()');
    final config =
        source.indexOf('await MSXLineSwitchManager().loadNetworkLineList()');
    expect(initialize, greaterThan(source.indexOf('await loadJcEnv()')));
    expect(initialize, lessThan(config));
    final policy = source.indexOf('configureCrashlytics(');
    expect(policy, greaterThan(initialize));
    expect(policy, lessThan(config));
    expect('await Firebase.initializeApp()'.allMatches(source), hasLength(1));
  });
}

class _Metric implements MSXConfigHttpMetric {
  final events = <String>[];
  final attributes = <String, String>{};
  String? failure;
  int? status;
  int? bytes;

  @override
  Future<void> start() async {
    events.add('start');
    if (failure == 'start') throw StateError('fixture');
  }

  @override
  void attribute(String name, String value) {
    if (failure == 'attribute') throw StateError('fixture');
    attributes[name] = value;
  }

  @override
  void response(http.Response response) {
    events.add('response');
    if (failure == 'response') throw StateError('fixture');
    status = response.statusCode;
    bytes = response.bodyBytes.length;
  }

  @override
  Future<void> stop() async {
    events.add('stop');
    if (failure == 'stop') throw StateError('fixture');
  }
}
