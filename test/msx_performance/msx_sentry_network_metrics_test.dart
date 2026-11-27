import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

class _Transport implements Transport {
  final points = <Map<String, dynamic>>[];
  final events = <Map<String, dynamic>>[];

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    for (final item in envelope.items.where((item) => item.header.type == 'event')) {
      events.add(jsonDecode(utf8.decode(await item.dataFactory()))
          as Map<String, dynamic>);
    }
    for (final item in envelope.items.where((item) =>
        item.header.contentType ==
        'application/vnd.sentry.items.trace-metric+json')) {
      final payload = jsonDecode(utf8.decode(await item.dataFactory())) as Map;
      points.addAll((payload['items'] as List).cast<Map<String, dynamic>>());
    }
    return envelope.header.eventId;
  }
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String body, [int status = 200]) =>
    ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });

dynamic _attribute(Map<String, dynamic> point, String name) =>
    (point['attributes'] as Map)[name]?['value'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MSXEnv originalEnv;
  late _Transport transport;

  setUp(() {
    originalEnv = jcEnv;
    transport = _Transport();
  });
  tearDown(() async {
    await Sentry.close();
    jcEnv = originalEnv;
  });

  Future<void> initialize(MSXEnv environment) async {
    jcEnv = environment;
    await Sentry.init((options) {
      MSXSentryHomePerformance.configureOptions(options,
          dsn: 'https://public@example.invalid/1', rate: '0');
      options.transport = transport;
    });
  }

  Future<void> flushMetrics() async {
    // SDK capture is asynchronous even though its metric methods return void.
    await Future<void>.delayed(Duration.zero);
    await Sentry.close();
  }

  MSXRequest makeRequest(ResponseBody Function(RequestOptions) respond) {
    // Plain Dio ensures there is no Firebase metric or first-screen span.
    final dio = Dio()..httpClientAdapter = _Adapter(respond);
    addTearDown(dio.close);
    return MSXRequest.forTesting(dio, host: 'fixture.invalid');
  }

  for (final entry in {
    MSXEnv.test: 'qa',
    MSXEnv.pre: 'preproduction',
    MSXEnv.prd: 'production',
  }.entries) {
    test('实际环境 ${entry.key.name} 标记在 SDK 发送的指标上', () async {
      await initialize(entry.key);
      final request = makeRequest((_) => _json('{"code":0,"data":true}'));
      expect(await request.get(path: '/ex/app/public/banner/list'), true);
      await flushMetrics();

      final count = transport.points
          .singleWhere((point) => point['name'] == 'msx.api.requests');
      expect(_attribute(count, 'network.outcome'), 'success');
      expect(_attribute(count, 'app.env'), entry.key.name);
      expect(_attribute(count, 'sentry.environment'), entry.value);
      expect(_attribute(count, 'http.route'), '/ex/app/public/banner/list');
    });
  }

  test('serverStatus 上报成功指标并返回原始响应', () async {
    await initialize(MSXEnv.pre);
    final request = makeRequest((_) => _json('{"alive":true}'));

    expect(await request.serverStatus(path: '/serverStatus'), {'alive': true});
    await flushMetrics();

    final count = transport.points
        .singleWhere((point) => point['name'] == 'msx.api.requests');
    expect(_attribute(count, 'http.route'), '/serverStatus');
    expect(_attribute(count, 'http.status_code'), 200);
    expect(_attribute(count, 'network.outcome'), 'success');
  });

  test('动态模板聚合短字符串与编码路径参数', () async {
    await initialize(MSXEnv.pre);
    final requested = <String>[];
    final request = makeRequest((options) {
      requested.add(options.uri.path);
      return _json('{"code":0,"data":true}');
    });
    for (final id in ['opaque', 'encoded%2Fvalue']) {
      expect(await request.get(
          path: '/orders/detail/$id',
          routeTemplate: '/orders/detail/:orderId'), isTrue);
    }
    await flushMetrics();

    expect(requested, ['/orders/detail/opaque', '/orders/detail/encoded%2Fvalue']);
    final counts =
        transport.points.where((point) => point['name'] == 'msx.api.requests');
    expect(counts, hasLength(2));
    expect(counts.map((point) => _attribute(point, 'http.route')),
        everyElement('/orders/detail/:orderId'));
    expect(transport.points.toString(), isNot(contains('opaque')));
    expect(transport.points.toString(), isNot(contains('encoded')));
  });

  test('serverStatus 重定向后仍按原接口统计最终 HTTP 500', () async {
    await initialize(MSXEnv.pre);
    final request = makeRequest((_) => _json('{}', 500)
      ..redirects = [
        RedirectRecord(302, 'GET',
            Uri.parse('https://fallback.invalid/private-fixture?ref=fixture')),
      ]);
    await expectLater(
        request.serverStatus(path: '/serverStatus'), throwsA(isA<DioException>()));
    await flushMetrics();

    final count = transport.points
        .singleWhere((point) => point['name'] == 'msx.api.requests');
    expect(_attribute(count, 'http.route'), '/serverStatus');
    expect(_attribute(count, 'http.status_code'), 500);
    expect(_attribute(count, 'network.outcome'), 'http_error');
    expect(_attribute(count, 'http.endpoint'),
        'https://fallback.invalid/:path-hidden');
    expect(transport.points.toString(), isNot(contains('private-fixture')));
  });

  test('Dio 内部重试后只上报最终成功', () async {
    await initialize(MSXEnv.pre);
    var attempts = 0;
    final dio = Dio()
      ..httpClientAdapter = _Adapter((_) {
        attempts++;
        return attempts == 1
            ? _json('{"code":500}', 500)
            : _json('{"code":0,"data":true}');
      });
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onError: (error, handler) async {
      if (attempts != 1) {
        handler.next(error);
        return;
      }
      try {
        handler.resolve(await dio.fetch<dynamic>(error.requestOptions));
      } on DioException catch (retryError) {
        handler.next(retryError);
      }
    }));
    final request = MSXRequest.forTesting(dio, host: 'fixture.invalid');

    expect(await request.get(path: '/retry/private-id',
        routeTemplate: '/retry/:id'), true);
    expect(attempts, 2);
    await flushMetrics();

    final count = transport.points
        .singleWhere((point) => point['name'] == 'msx.api.requests');
    expect(_attribute(count, 'network.outcome'), 'success');
    expect(_attribute(count, 'http.status_code'), 200);
    expect(_attribute(count, 'http.route'), '/retry/:id');
    expect(transport.events, isEmpty);
  });

  test('QA 业务 500 告警和请求指标包含脱敏 HTTPS 接口', () async {
    await initialize(MSXEnv.test);
    await Sentry.configureScope(
        (scope) => scope.setUser(SentryUser(id: 'private-fixture')));
    final request = makeRequest((_) => _json('{"code":500}'));
    await expectLater(
      request.get(
          path: 'https://fixture.invalid/ex/app/public/banner/list?ref=private-fixture#detail',
          routeTemplate: '/ex/app/public/banner/list',
          apiErrorHandler: (_) => true),
      throwsA(isA<MSXJCBizError>()),
    );
    await flushMetrics();

    final event = transport.events.single;
    expect(event['environment'], 'qa');
    expect(event['tags'], containsPair('monitor.source', 'api.qa.biz500'));
    expect(event['tags'], containsPair('http.status_code', '200'));
    expect(event['tags'], containsPair('business.response_code', '500'));
    expect(event['tags'], containsPair('http.endpoint',
        'https://fixture.invalid/ex/app/public/banner/list'));
    expect(event['request'], isNull);
    expect(event['user'], isNull);
    expect(event.toString(), isNot(contains('private-fixture')));
    final count = transport.points
        .singleWhere((point) => point['name'] == 'msx.api.requests');
    expect(_attribute(count, 'http.endpoint'),
        'https://fixture.invalid/ex/app/public/banner/list');
  });

  test('pre 的业务 500 保留 URL 指标且不产生 QA 告警事件', () async {
    await initialize(MSXEnv.pre);
    final request = makeRequest((_) => _json('{"code":500}'));
    await expectLater(
      request.get(path: 'https://fixture.invalid/private-id', apiErrorHandler: (_) => true),
      throwsA(isA<MSXJCBizError>()),
    );
    await flushMetrics();
    expect(transport.events, isEmpty);
    final count = transport.points
        .singleWhere((point) => point['name'] == 'msx.api.requests');
    expect(_attribute(count, 'http.status_code'), 200);
    expect(_attribute(count, 'http.endpoint'),
        'https://fixture.invalid/:path-hidden');
  });

  test('Debug 的默认 DSN 配置读取失败时可继续启动并支持显式 DSN', () async {
    const channel = 'flutter/assets';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    jcEnv = MSXEnv.pre;
    await MSXSentryHomePerformance.initialize(
        isDebug: true, dsn: null, transport: transport);
    expect(Sentry.isEnabled, isFalse);

    await MSXSentryHomePerformance.initialize(
        isDebug: true,
        dsn: 'https://public@example.invalid/1',
        transport: transport);
    expect(Sentry.isEnabled, isTrue);
  });

  for (final entry in {
    MSXEnv.pre: 'preproduction',
    MSXEnv.prd: 'production',
  }.entries) {
    test('Debug 在 ${entry.key.name} 使用默认 DSN 并按接口区分两类 500',
        () async {
      jcEnv = entry.key;
      await MSXSentryHomePerformance.initialize(
          isDebug: true, dsn: null, transport: transport);
      expect(Sentry.isEnabled, isTrue);

      const paths = [
        '/ex/future-u/trade/entrust/profit-list',
        '/ex/future-u/trade/rwa/entrust/profit-list',
      ];
      final request = makeRequest((options) => _json('{"code":500}',
          options.uri.queryParameters['case'] == 'http' ? 500 : 200));
      for (final path in paths) {
        await expectLater(
          request.get(path: '$path?case=http'),
          throwsA(isA<DioException>()),
        );
        await expectLater(
          request.get(path: '$path?case=biz', apiErrorHandler: (_) => true),
          throwsA(isA<MSXJCBizError>()),
        );
      }
      await flushMetrics();

      final counts =
          transport.points.where((point) => point['name'] == 'msx.api.requests');
      expect(counts, hasLength(4));
      for (final path in paths) {
        final byStatus = {
          for (final count in counts)
            if (_attribute(count, 'http.route') == path)
              _attribute(count, 'http.status_code'): count,
        };
        expect(byStatus.keys, unorderedEquals([200, 500]));
        expect(_attribute(byStatus[200]!, 'business.response_code'), '500');
        expect(_attribute(byStatus[500]!, 'network.outcome'), 'http_error');
        for (final count in byStatus.values) {
          expect(_attribute(count, 'http.endpoint'),
              'https://fixture.invalid$path');
          expect(_attribute(count, 'sentry.environment'), entry.value);
        }
      }
    });
  }

  test('最终结果只计一次，业务 500、HTTP 500 和取消使用独立口径', () async {
    await initialize(MSXEnv.test);
    await Sentry.configureScope(
        (scope) => scope.setUser(SentryUser(id: 'private-fixture')));
    final request = makeRequest((options) {
      switch (options.uri.pathSegments.last) {
        case 'success':
          return _json('{"code":0,"data":{"code":500}}');
        case 'business':
          return _json('{"code":500,"mc":"ORDER_REJECTED","ma":[]}');
        case 'list':
          return _json('{"code":500}', 500);
        case 'malformed':
          return _json('{');
        case 'timeout':
          throw DioException.receiveTimeout(
              timeout: const Duration(seconds: 1), requestOptions: options);
        default:
          throw StateError('unexpected fixture request');
      }
    });
    expect(await request.get(path: 'https://fixture.invalid/private-id/success?secret=fixture'),
        {'code': 500});
    await expectLater(
      request.get(path: 'https://fixture.invalid/business', apiErrorHandler: (_) => true),
      throwsA(isA<MSXJCBizError>()),
    );
    await expectLater(
      request.get(path: '/ex/app/public/banner/list?ref=private-fixture#detail'),
      throwsA(isA<DioException>()),
    );
    await expectLater(
        request.get(path: '/malformed'), throwsA(isA<DioException>()));
    await expectLater(
        request.get(path: '/timeout'), throwsA(isA<DioException>()));
    final token = CancelToken()..cancel();
    await expectLater(
      request.get(path: '/cancelled', cancelToken: token),
      throwsA(isA<DioException>()),
    );
    await flushMetrics();

    final counts =
        transport.points.where((point) => point['name'] == 'msx.api.requests');
    final byOutcome = {
      for (final point in counts)
        _attribute(point, 'network.outcome') as String: point,
    };
    expect(counts.length, 6);
    expect(counts.map((point) => point['value']), everyElement(1));
    expect(
        byOutcome.keys,
        unorderedEquals([
          'success',
          'biz_error',
          'http_error',
          'decode_error',
          'timeout',
          'cancelled',
        ]));
    final business = byOutcome['biz_error']!;
    final http = byOutcome['http_error']!;
    expect(_attribute(business, 'http.status_code'), 200);
    expect(_attribute(business, 'business.code'), 'ORDER_REJECTED');
    expect(_attribute(business, 'business.response_code'), '500');
    expect(_attribute(http, 'http.status_code'), 500);
    expect(_attribute(http, 'business.response_code'), isNull);
    expect(_attribute(http, 'business.code'), isNull);
    expect(_attribute(http, 'http.endpoint'),
        'https://fixture.invalid/ex/app/public/banner/list');
    expect(transport.events.single['tags'], containsPair('http.status_code', '200'));
    expect(transport.events.single['tags'], containsPair('http.endpoint',
        'https://fixture.invalid/:path-hidden'));
    expect(_attribute(byOutcome['success']!, 'business.response_code'), isNull);
    expect(_attribute(byOutcome['success']!, 'http.endpoint'), isNull);
    expect(_attribute(byOutcome['success']!, 'http.route'), 'other');
    expect(transport.points.toString(), isNot(contains('private-fixture')));
    expect(transport.points.toString(), isNot(contains('private-id')));
    expect(transport.points.toString(), isNot(contains('secret=fixture')));
    final durations =
        transport.points.where((point) => point['name'] == 'msx.api.duration');
    expect(durations, hasLength(5));
    expect(
        durations.map((point) => point['unit']), everyElement('millisecond'));
  });
}
