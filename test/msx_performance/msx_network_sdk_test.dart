import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_performance_platform_interface/src/pigeon/messages.pigeon.dart'
    as pigeon;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_config_network_performance.dart';
import 'package:msx/msx_performance/msx_network_clients.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('abc', 200, headers: {
        Headers.contentLengthHeader: ['3']
      });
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
        stops
            .add((message as List<Object?>)[1]! as pigeon.HttpMetricAttributes);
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
  });
}
