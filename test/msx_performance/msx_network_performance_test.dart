import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_firebase_trace_context.dart';
import 'package:msx/msx_performance/msx_network_clients.dart';
import 'package:msx/msx_performance/msx_network_performance.dart';

class Metric implements MSXNetworkMetric {
  int starts = 0, stops = 0;
  int? status, bytes;
  final attributes = <String, String>{};
  String? fail;
  Completer<void>? stopping;
  @override
  Future<void> start() async {
    starts++;
    if (fail == 'start') throw StateError('fixture');
  }

  @override
  void attribute(String name, String value) {
    if (fail == 'attribute') throw StateError('fixture');
    attributes[name] = value;
  }

  @override
  void response(int? status, int? bytes, String? contentType) {
    if (fail == 'response') throw StateError('fixture');
    this.status = status;
    this.bytes = bytes;
  }

  @override
  Future<void> stop() async {
    stops++;
    if (fail == 'stop') throw StateError('fixture');
    await stopping?.future;
  }
}

MSXNetworkPerformance monitor(
  List<Metric> metrics, {
  bool enabled = true,
  Duration Function()? now,
  int limit = 60,
  int concurrent = 16,
  Duration timeout = const Duration(seconds: 60),
  Metric Function()? factory,
}) =>
    MSXNetworkPerformance(
      enabled: () => enabled,
      now: now,
      maxPerWindow: limit,
      maxConcurrent: concurrent,
      traceTimeout: timeout,
      metricFactory: (url, method) {
        final metric = factory?.call() ?? Metric();
        metrics.add(metric);
        return metric;
      },
      contextProvider: () => const MSXFirebaseTraceContext(
          buildMode: MSXFirebaseBuildMode.debug, appEnv: MSXEnv.test),
    );

class Adapter implements HttpClientAdapter {
  Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions options) reply;
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      reply(options);
  @override
  void close({bool force = false}) {}
}

void main() {
  final uri = Uri.parse('https://fixture.invalid/api/orders');
  test('只有主 Dio 和公共独立 Dio 接入，明确排除的调用链保持原客户端', () {
    final source = File('lib/msx_common/msx_request/msx_http_request.dart')
        .readAsStringSync();
    expect('msxCreateMonitoredDio(options)'.allMatches(source).length, 2);
    for (final path in [
      'lib/msx_common/msx_request/msx_base_rpc_request.dart',
      'lib/msx_biz/msx_web_game/msx_open_platform_repository.dart',
      'lib/msx_biz/msx_web_game/msx_web_game_domain_selector.dart',
      'lib/msx_untils/msx_image_download_util.dart',
      'lib/msx_untils/msx_share_util.dart',
      'lib/msx_tracker/msx_user_tracker.dart',
      'lib/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_ping.dart',
    ]) {
      expect(File(path).readAsStringSync(),
          isNot(contains('msx_network_clients.dart')),
          reason: path);
    }
  });

  test('清除查询/凭证，动态 ID 归一化，专用 config 与非 HTTP 不重复采集', () {
    expect(
        MSXNetworkPerformance.safeUrl(Uri.parse(
            'https://user:secret@fixture.invalid:8443/api/order/123?token=secret#private')),
        'https://fixture.invalid:8443/api/order/:id');
    for (final url in [
      'wss://fixture.invalid/ws',
      'https://fixture.invalid/public/app/config.json',
      'https://firebaselogging.googleapis.com/v1/log'
    ]) {
      expect(MSXNetworkPerformance.safeUrl(Uri.parse(url)), isNull);
    }
  });

  test('未初始化/策略关闭时不创建指标，仍执行 HTTP', () async {
    final metrics = <Metric>[];
    final client = MSXPerformanceHttpClient(
        MockClient((request) async => http.Response('ok', 200)),
        performance: monitor(metrics, enabled: false));
    expect((await client.get(uri)).body, 'ok');
    expect(metrics, isEmpty);
    client.close();
  });

  test('共享端点/全局预算，窗口恢复，限流不创建 SDK 对象', () async {
    var time = Duration.zero;
    final metrics = <Metric>[];
    final perf = monitor(metrics, now: () => time, limit: 2);
    final first = await perf.begin(uri, 'GET', 'dio');
    first!.finish();
    expect(await perf.begin(uri, 'GET', 'http'), isNull);
    time = const Duration(seconds: 5);
    (await perf.begin(uri, 'GET', 'http'))!.finish();
    expect(await perf.begin(uri.replace(path: '/different'), 'POST', 'dio'),
        isNull);
    expect(metrics.length, 2);
    time = const Duration(minutes: 1);
    (await perf.begin(uri, 'GET', 'dio'))!.finish();
    expect(metrics.length, 3);
  });

  test('并发预算与幂等结束，释放后允许下一请求', () async {
    final metrics = <Metric>[];
    final perf = monitor(metrics, concurrent: 1);
    final first = await perf.begin(uri, 'GET', 'dio');
    expect(
        await perf.begin(uri.replace(path: '/other'), 'GET', 'http'), isNull);
    first!
      ..finish()
      ..finish();
    (await perf.begin(uri.replace(path: '/other'), 'GET', 'http'))!.finish();
    expect(metrics.map((m) => m.stops), [1, 1]);
    expect(metrics.first.attributes, {
      'build_mode': 'debug',
      'app_env': 'test',
      'request_source': 'dio',
      'outcome': 'complete'
    });
  });

  test('统计超时释放资源，不取消业务流且不重复结束', () async {
    final metrics = <Metric>[];
    final perf = monitor(metrics,
        concurrent: 1, timeout: const Duration(milliseconds: 5));
    final first = await perf.begin(uri, 'GET', 'http');
    await Future<void>.delayed(const Duration(milliseconds: 15));
    expect(metrics.single.stops, 1);
    expect(metrics.single.attributes['outcome'], 'timeout');
    final stream = first!.observe(Stream.value([1, 2]));
    expect(await stream.toList(), [
      [1, 2]
    ]);
    expect(metrics.single.stops, 1);
    (await perf.begin(uri.replace(path: '/other'), 'GET', 'http'))!.finish();
  });

  for (final status in [200, 503]) {
    test('Dio $status 保留响应/错误、方法、请求参数和长度', () async {
      final metrics = <Metric>[];
      final dio = msxCreateMonitoredDio(null, monitor(metrics));
      addTearDown(dio.close);
      dio.httpClientAdapter = Adapter((options) async {
        expect(options.method, 'POST');
        expect(options.uri.query, 'token=fixture');
        expect(options.headers['Authorization'], 'fixture');
        expect(options.data, {'value': 'unchanged'});
        return ResponseBody.fromString('abc', status, headers: {
          Headers.contentLengthHeader: ['3']
        });
      });
      final pending = dio.post<String>('$uri?token=fixture',
          data: {'value': 'unchanged'},
          options: Options(
              headers: {'Authorization': 'fixture'},
              responseType: ResponseType.plain));
      if (status == 200) {
        expect((await pending).data, 'abc');
        expect(metrics.single.bytes, 3);
      } else {
        await expectLater(
            pending,
            throwsA(isA<DioException>()
                .having((e) => e.response?.statusCode, 'status', 503)));
      }
      expect(metrics.single.status, status);
      expect(metrics.single.stops, 1);
    });
  }

  test('被限流的 Dio 请求仍全部执行', () async {
    final metrics = <Metric>[];
    final dio = msxCreateMonitoredDio(null, monitor(metrics));
    addTearDown(dio.close);
    var calls = 0;
    dio.httpClientAdapter = Adapter((_) async {
      calls++;
      return ResponseBody.fromString('ok', 200);
    });
    await Future.wait(List.generate(20, (_) => dio.get<String>('$uri')));
    expect(calls, 20);
    expect(metrics.length, 1);
    expect(metrics.single.stops, 1);
  });

  test('Dio 网络异常原样保留，结束指标', () async {
    final metrics = <Metric>[];
    final dio = msxCreateMonitoredDio(null, monitor(metrics));
    addTearDown(dio.close);
    late DioException failure;
    dio.httpClientAdapter = Adapter((options) async {
      failure = DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException('fixture'));
      throw failure;
    });
    await expectLater(dio.get<String>('$uri'),
        throwsA(predicate((e) => identical(e, failure))));
    expect(metrics.single.stops, 1);
  });

  test('Dio 取消不改变取消语义，且不会等到业务超时才释放指标', () async {
    final metrics = <Metric>[];
    final dio = msxCreateMonitoredDio(null, monitor(metrics));
    addTearDown(dio.close);
    final entered = Completer<void>();
    final reply = Completer<ResponseBody>();
    dio.httpClientAdapter = Adapter((_) {
      entered.complete();
      return reply.future;
    });
    final token = CancelToken();
    final pending = dio.get<String>('$uri', cancelToken: token);
    final assertion = expectLater(
        pending,
        throwsA(isA<DioException>()
            .having((e) => e.type, 'type', DioExceptionType.cancel)));
    await entered.future;
    token.cancel('fixture');
    await assertion;
    expect(metrics.single.stops, 1);
    reply.complete(ResponseBody.fromString('late', 200));
  });

  test('Dio stream 响应到正文消费完成才停止，逐块计数', () async {
    final metrics = <Metric>[];
    final dio = msxCreateMonitoredDio(null, monitor(metrics));
    addTearDown(dio.close);
    final body = StreamController<Uint8List>();
    dio.httpClientAdapter =
        Adapter((_) async => ResponseBody(body.stream, 200));
    final response = await dio.get<ResponseBody>('$uri',
        options: Options(responseType: ResponseType.stream));
    expect(metrics.single.stops, 0);
    final pending = response.data!.stream.toList();
    body.add(Uint8List.fromList([1, 2]));
    body.add(Uint8List.fromList([3]));
    await body.close();
    expect((await pending).expand((e) => e), [1, 2, 3]);
    expect(metrics.single.bytes, 3);
    expect(metrics.single.stops, 1);
  });

  test('直接 HTTP 保留请求和完整流元数据，直到正文完成', () async {
    final metrics = <Metric>[];
    final body = StreamController<List<int>>();
    final client =
        MSXPerformanceHttpClient(MockClient.streaming((request, stream) async {
      expect(request.url.query, 'token=fixture');
      return http.StreamedResponse(body.stream, 201,
          headers: {'content-type': 'application/octet-stream'},
          contentLength: 3,
          reasonPhrase: 'created',
          persistentConnection: false,
          request: request);
    }), performance: monitor(metrics));
    addTearDown(client.close);
    final response = await client
        .send(http.Request('POST', uri.replace(query: 'token=fixture')));
    expect(response.statusCode, 201);
    expect(response.reasonPhrase, 'created');
    expect(response.persistentConnection, false);
    expect(response.contentLength, 3);
    expect(metrics.single.stops, 0);
    final pending = response.stream.toBytes();
    body.add([1, 2, 3]);
    await body.close();
    expect(await pending, [1, 2, 3]);
    expect(metrics.single.bytes, 3);
    expect(metrics.single.stops, 1);
  });

  test('HTTP 流错误与取消均结束一次，错误保持原对象', () async {
    for (final cancel in [false, true]) {
      final metrics = <Metric>[];
      final span = (await monitor(metrics).begin(uri, 'GET', 'http'))!;
      final body = StreamController<List<int>>();
      final failure = StateError('fixture');
      final errors = <Object>[];
      final subscription =
          span.observe(body.stream).listen((_) {}, onError: errors.add);
      if (cancel) {
        await subscription.cancel();
      } else {
        body.addError(failure);
        await Future<void>.delayed(Duration.zero);
        expect(errors.single, same(failure));
        await subscription.cancel();
      }
      await body.close();
      expect(metrics.single.stops, 1);
    }
  });

  test('HTTP 发送异常保持原对象并结束指标', () async {
    final metrics = <Metric>[];
    const failure = SocketException('fixture');
    final client = MSXPerformanceHttpClient(
        MockClient((_) async => throw failure),
        performance: monitor(metrics));
    addTearDown(client.close);
    await expectLater(client.get(uri), throwsA(same(failure)));
    expect(metrics.single.stops, 1);
  });

  for (final failure in ['factory', 'attribute', 'start', 'response', 'stop']) {
    test('SDK $failure 失败不改变 HTTP 成功响应', () async {
      final metrics = <Metric>[];
      final client = MSXPerformanceHttpClient(
          MockClient((_) async => http.Response('ok', 200)),
          performance: monitor(metrics, factory: () {
            if (failure == 'factory') throw StateError('fixture');
            return Metric()..fail = failure;
          }));
      addTearDown(client.close);
      expect((await client.get(uri)).body, 'ok');
      expect(metrics.isEmpty || metrics.single.stops == 1, isTrue);
    });
  }

  test('停止 SDK 尚未完成时业务响应仍可返回', () async {
    final metrics = <Metric>[];
    final stopped = Completer<void>();
    final client = MSXPerformanceHttpClient(
        MockClient((_) async => http.Response('ok', 200)),
        performance:
            monitor(metrics, factory: () => Metric()..stopping = stopped));
    addTearDown(client.close);
    expect((await client.get(uri)).body, 'ok');
    expect(stopped.isCompleted, false);
    stopped.complete();
  });
}
