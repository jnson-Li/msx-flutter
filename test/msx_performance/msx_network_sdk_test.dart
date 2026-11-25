import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_performance_platform_interface/src/pigeon/messages.pigeon.dart'
    as pigeon;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_performance/msx_config_network_performance.dart';
import 'package:msx/msx_performance/msx_network_clients.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.uri.path == '/api/order') {
      return ResponseBody.fromString('abc', 200, headers: {
        Headers.contentLengthHeader: ['3']
      });
    }
    const bodies = <String, Object>{
      '/api/rejected': {'code': 1001, 'msg': 'fixture message'},
      '/api/gzip-rejected': {'rc': 1, 'mc': 'ORDER_REJECTED', 'ma': <String>[]},
      '/api/futures-rejected': {
        'biz': 'future',
        'code': 400,
        'msgInfo': {'code': 'contract_not_open'},
      },
      '/api/return-code': {'returnCode': 8001},
      '/api/gzip-http-error': {'code': 1002},
      '/api/gateway-error': {'code': 502},
      '/api/unsafe-code': {'code': 'person@example.invalid'},
      '/api/download-error': {
        'error': {'code': 'EXPORT_FAILED'}
      },
      '/api/success': {
        'code': 0,
        'data': {'code': 1003}
      },
    };
    const errorStatuses = {
      '/api/gzip-http-error': 422,
      '/api/gateway-error': 502
    };
    final path = options.uri.path;
    final data = bodies[path];
    final status = errorStatuses[path] ?? 200;
    final compressed = path.startsWith('/api/gzip-');
    final bytes = utf8.encode(jsonEncode(data));
    return ResponseBody.fromBytes(
      compressed ? gzip.encode(bytes) : bytes,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        if (compressed) 'content-encoding': ['gzip'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  // 使用真实 FlutterFire 编解码，隔离原生通道与 HTTP，禁止访问外部服务。
  test('主客户端生产适配器与 QA config 使用正确 SDK 通道及独立指标', () async {
    await Firebase.initializeApp();
    const prefix =
        'dev.flutter.pigeon.firebase_performance_platform_interface.FirebasePerformanceHostApi';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final starts = <pigeon.HttpMetricOptions>[];
    final stops = <pigeon.HttpMetricAttributes>[];
    final stoppedByUrl = <String, pigeon.HttpMetricAttributes>{};
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>('$prefix.startHttpMetric',
          pigeon.FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        starts.add(
            (message as List<Object?>).single! as pigeon.HttpMetricOptions);
        return <Object?>[starts.length];
      },
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>('$prefix.stopHttpMetric',
          pigeon.FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        final args = message as List<Object?>;
        final index = args[0]! as int;
        final attributes = args[1]! as pigeon.HttpMetricAttributes;
        stops.add(attributes);
        stoppedByUrl[starts[index - 1].url] = attributes;
        return <Object?>[null];
      },
    );
    addTearDown(() {
      for (final method in ['startHttpMetric', 'stopHttpMetric']) {
        messenger.setMockMessageHandler('$prefix.$method', null);
      }
    });
    final dio = msxCreateMonitoredDio()..httpClientAdapter = _Adapter();
    addTearDown(dio.close);
    expect(
        (await dio.post<String>(
                'https://fixture.invalid/api/order?token=fixture'))
            .data,
        'abc');
    await http.runWithClient(
      () => MSXConfigNetworkPerformance.instance.get(
          Uri.parse('https://qa.msxzcun.click/public/app/config.json'),
          trigger: 'startup'),
      () => MockClient((_) async => http.Response('config', 200)),
    );
    expect(starts.map((v) => v.url), [
      'https://fixture.invalid/api/order',
      'https://qa.msxzcun.click/public/app/config.json',
    ]);
    expect(starts.first.httpMethod, pigeon.HttpMethod.post);
    expect(starts.last.httpMethod, pigeon.HttpMethod.get);
    expect(stops.length, 2);
    expect(stops.first.attributes!['build_mode'], 'debug');
    expect(stops.first.attributes!['request_source'], 'dio');
    expect(stops.first.attributes!['outcome'], 'complete');
    expect(stops.first.responsePayloadSize, 3);
    expect(stops.last.attributes!['request_type'], 'config');
    expect(stops.last.attributes!['trigger'], 'startup');
    expect(stops.last.responsePayloadSize, 6);
    expect(stops.last.httpResponseCode, 200);

    final request = MSXRequest.forTesting(dio, host: 'fixture.invalid');
    bool handleError(MSXJCBizError _) => true;
    pigeon.HttpMetricAttributes metricFor(String path) =>
        stoppedByUrl['https://fixture.invalid$path']!;

    Future<void> expectBusinessError(
        String path, Future<dynamic> response, String? expectedCode) async {
      await expectLater(response, throwsA(isA<MSXJCBizError>()));
      final metric = metricFor(path);
      expect(metric.httpResponseCode, 200);
      expect(metric.attributes!['outcome'], 'complete');
      expect(metric.attributes!['business_error_code'], expectedCode);
    }

    await Future.wait([
      expectBusinessError(
        '/api/rejected',
        request.get(path: '/api/rejected', apiErrorHandler: handleError),
        '1001',
      ),
      expectBusinessError(
        '/api/gzip-rejected',
        request.getGzipJson(
            path: '/api/gzip-rejected', apiErrorHandler: handleError),
        'ORDER_REJECTED',
      ),
      expectBusinessError(
        '/api/futures-rejected',
        request.post(
            path: '/api/futures-rejected', apiErrorHandler: handleError),
        'contract_not_open',
      ),
      expectBusinessError(
        '/api/return-code',
        request.get(path: '/api/return-code', apiErrorHandler: handleError),
        '8001',
      ),
      expectBusinessError(
        '/api/unsafe-code',
        request.get(path: '/api/unsafe-code', apiErrorHandler: handleError),
        null,
      ),
      expectBusinessError(
        '/api/download-error',
        request.getBytes(
            path: '/api/download-error', apiErrorHandler: handleError),
        'EXPORT_FAILED',
      ),
    ]);
    await expectLater(
      request.getGzipJson(path: '/api/gzip-http-error'),
      throwsA(isA<DioException>().having((error) => error.response?.data,
          'decoded error body', {'code': 1002})),
    );
    expect(metricFor('/api/gzip-http-error').httpResponseCode, 422);
    expect(metricFor('/api/gzip-http-error').attributes!['business_error_code'],
        '1002');
    await expectLater(
        request.get(path: '/api/gateway-error'), throwsA(isA<DioException>()));
    expect(metricFor('/api/gateway-error').attributes!['business_error_code'],
        isNull);
    expect(await request.get(path: '/api/success'), {'code': 1003});
    expect(
        metricFor('/api/success').attributes!['business_error_code'], isNull);
  });
}
