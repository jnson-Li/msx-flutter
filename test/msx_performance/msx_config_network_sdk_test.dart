import 'package:firebase_core/firebase_core.dart';
// 官方测试初始化与 SDK 编解码仅用于隔离原生边界，不发送外部请求。
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_performance_platform_interface/src/pigeon/messages.pigeon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:msx/msx_performance/msx_config_network_performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  test('生产适配器通过 SDK 网络通道上报 GET、状态码和实际响应字节数', () async {
    await Firebase.initializeApp();
    const prefix =
        'dev.flutter.pigeon.firebase_performance_platform_interface.FirebasePerformanceHostApi';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    HttpMetricOptions? options;
    HttpMetricAttributes? result;
    final events = <String>[];
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>('$prefix.startHttpMetric',
          FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        events.add('start');
        options = (message as List<Object?>).single! as HttpMetricOptions;
        return <Object?>[9];
      },
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>('$prefix.stopHttpMetric',
          FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        events.add('stop');
        final args = message as List<Object?>;
        expect(args.first, 9);
        result = args[1]! as HttpMetricAttributes;
        return <Object?>[null];
      },
    );
    addTearDown(() {
      for (final method in ['startHttpMetric', 'stopHttpMetric']) {
        messenger.setMockMessageHandler('$prefix.$method', null);
      }
    });
    final response = http.Response.bytes([1, 2, 3, 4], 502,
        headers: {'content-type': 'application/json'});
    final actual = await http.runWithClient(
      () => MSXConfigNetworkPerformance.instance.get(
        Uri.parse(
            'https://fixture.invalid/public/app/config.json?fixture=test'),
        trigger: 'startup',
      ),
      () => MockClient((request) async {
        events.add('request');
        expect(request.url.query, 'fixture=test');
        return response;
      }),
    );
    expect(actual.statusCode, 502);
    expect(events, ['start', 'request', 'stop']);
    expect(options!.url, 'https://fixture.invalid/public/app/config.json');
    expect(options!.httpMethod, HttpMethod.get);
    expect(result!.httpResponseCode, 502);
    expect(result!.responsePayloadSize, 4);
    expect(result!.responseContentType, 'application/json');
    expect(result!.attributes!['build_mode'], 'debug');
    expect(result!.attributes!['trigger'], 'startup');
    expect(result!.attributes!.keys,
        unorderedEquals(['build_mode', 'app_env', 'trigger', 'request_type']));
  });
}
