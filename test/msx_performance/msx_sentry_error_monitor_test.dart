import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_error_monitor.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;
import 'msx_sentry_home_sdk_test.dart' show MemoryTransport;

class ErrorTestTransport extends MemoryTransport {
  final receivedTwo = Completer<void>();
  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    final id = await super.send(envelope);
    if (transactions.length == 2 && !receivedTwo.isCompleted) {
      receivedTwo.complete();
    }
    return id;
  }
}

void main() {
  late ErrorTestTransport transport;
  late MSXSentryErrorMonitor monitor;
  String? uid;
  setUp(() async {
    transport = ErrorTestTransport();
    uid = null;
    monitor = MSXSentryErrorMonitor();
    monitor.userIdProvider = () => uid;
    monitor.pagePathProvider = () => '/orders/:id';
    await Sentry.init((options) {
      MSXSentryHomePerformance.configureOptions(options,
          dsn: 'https://public@example.invalid/1',
          rate: '0',
          environment: 'qa');
      options.transport = transport;
    });
  });
  tearDown(Sentry.close);

  Future<Map<String, dynamic>> lastEvent() async {
    await Sentry.close();
    final envelope = transport.transactions.last;
    return jsonDecode(utf8.decode(await envelope.items.single.dataFactory()))
        as Map<String, dynamic>;
  }

  test('其他页面 HTTP 异常保留页面、UID 和 POST 方法，零性能采样仍上报', () async {
    await monitor.captureHttp(
        '/api/xcard/card/v2/list', 503, 'complete', 'test-user',
        pagePath: '/main/wallet', method: 'POST');
    final event = await lastEvent();
    expect(event['transaction'], '/main/wallet');
    expect(event['tags']['monitor.source'], 'page.http');
    expect(event['tags']['http.method'], 'POST');
    expect(event['tags']['uid'], 'test-user');
    expect(event['user'], {'id': 'test-user', 'ip_address': '{{auto}}'});
    expect(event['exception']['values'].single['type'], 'PageHttpFailure');
    expect(event['request'], isNull);
  });

  test('零性能采样仍采集异常，保留类型、代码位置，排除异常正文及全局秘密', () async {
    uid = '10001';
    await Sentry.configureScope((scope) async {
      await scope.setTag('token', 'secret-test-token');
      await scope.setUser(SentryUser(email: 'private@example.invalid'));
    });
    await monitor.captureUnhandled(StateError('secret-test-token'),
        StackTrace.fromString('#0      load (package:msx/home.dart:12:3)'),
        source: 'dart.unhandled');
    final event = await lastEvent();
    expect(event['environment'], 'qa');
    expect(event['user'], {'id': '10001', 'ip_address': '{{auto}}'});
    expect(event['tags']['page.path'], '/orders/:id');
    final error = event['exception']['values'].single;
    expect(error['type'], 'StateError');
    expect(error['mechanism']['handled'], isFalse);
    expect(error['stacktrace']['frames'].last['lineno'], 12);
    expect(jsonEncode(event), isNot(contains('secret-test-token')));
    expect(jsonEncode(event), isNot(contains('private@example.invalid')));
    expect(event['request'], isNull);
  });

  test('登录、刷新、切换账号与退出各使用调用时身份快照', () async {
    for (final identity in [null, '10001', '10001', '10002', null]) {
      uid = identity;
      final pending = monitor.captureUnhandled(StateError('private'), null,
          source: 'dart.unhandled');
      uid = 'changed-after-capture';
      await pending;
    }
    await Sentry.close();
    expect(transport.transactions, hasLength(5));
    final identities = <String?>[];
    for (final envelope in transport.transactions) {
      final event =
          jsonDecode(utf8.decode(await envelope.items.single.dataFactory()));
      identities.add(event['user']['id'] as String?);
    }
    expect(identities, [null, '10001', '10001', '10002', null]);
  });

  test('框架和异步错误继续委托原处理器并保留返回值，Sentry 关闭不影响业务', () async {
    await Sentry.close();
    final error = StateError('failure');
    final stack = StackTrace.current;
    final details = FlutterErrorDetails(exception: error, stack: stack);
    FlutterErrorDetails? received;
    monitor.forwardFlutter(details, (value) => received = value);
    expect(received, same(details));
    expect(
        monitor.forwardDart(error, stack, (e, s) {
          expect(e, same(error));
          expect(s, same(stack));
          return true;
        }),
        isTrue);
    expect(monitor.forwardDart(error, stack, (_, __) => false), isFalse);
    expect(monitor.forwardDart(error, stack, null), isFalse);
    expect(transport.transactions, isEmpty);
  });

  test('首页 HTTP 失败按路径归组，取消、成功、观察结束和重复完成不产生异常', () {
    final failures = <List<Object?>>[];
    final performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: RecordingSpan.new,
      userIdProvider: () => '10001',
      onHttpFailure: (path, status, outcome, uid, method) =>
          failures.add([path, status, outcome, uid]),
    );
    final load = performance.begin()!;
    const path = '/ex/app/public/banner/list';
    performance.request(path, 'GET')!.finish(status: 200);
    performance.request(path, 'GET')!.finish(outcome: 'cancelled');
    final failed = performance.request(path, 'GET')!;
    failed.finish(status: 500);
    failed.finish(status: 500);
    performance.request(path, 'GET')!.finish(outcome: 'timeout');
    performance.request(path, 'GET')!.finish(outcome: 'error');
    performance.request(path, 'GET');
    load.finish('timeout');
    expect(failures, [
      [path, 500, 'complete', '10001'],
      [path, null, 'timeout', '10001'],
      [path, null, 'error', '10001'],
    ]);
  });

  test('HTTP 异常与性能采样独立，不带响应体和请求数据', () async {
    await Sentry.configureScope((scope) => scope.setUser(
        SentryUser(id: 'stale-user', email: 'private@example.invalid')));
    await monitor.captureHttp(
        '/ex/app/public/banner/list', 500, 'complete', '10001');
    final event = await lastEvent();
    expect(event['exception']['values'].single['type'], 'HomeHttpFailure');
    expect(event['exception']['values'].single['mechanism']['handled'], isTrue);
    expect(event['fingerprint'],
        ['home.http', '/ex/app/public/banner/list', 'http_error', '500']);
    expect(event['user']['id'], '10001');
    expect(event['request'], isNull);
  });

  test('游客 HTTP 事件不会继承全局旧账号', () async {
    await Sentry.configureScope(
        (scope) => scope.setUser(SentryUser(id: 'stale-user')));
    await monitor.captureHttp(
        '/ex/app/public/banner/list', null, 'timeout', null);
    final event = await lastEvent();
    expect(event['user'], {'ip_address': '{{auto}}'});
    expect(event['tags']['login_state'], 'anonymous');
    expect(event['tags'].containsKey('uid'), isFalse);
  });

  test('监控身份读取失败不会阻止既有框架和平台错误处理', () async {
    monitor.userIdProvider = () => throw StateError('provider failure');
    var forwarded = 0;
    monitor.forwardFlutter(
        FlutterErrorDetails(exception: StateError('failure')),
        (_) => forwarded++);
    expect(
        monitor.forwardDart(StateError('failure'), StackTrace.current, (_, __) {
          forwarded++;
          return true;
        }),
        isTrue);
    await monitor.captureUnhandled(StateError('failure'), null,
        source: 'dart.unhandled');
    expect(forwarded, 2);
    expect(transport.transactions, isEmpty);
  });

  test('AOT 异常保留有效指令地址，移除本机绝对路径', () {
    final event = MSXSentryErrorMonitor.beforeSend(
        SentryEvent(
          tags: {'monitor.source': 'dart.unhandled'},
          exceptions: [
            SentryException(
              type: 'StateError',
              value: 'private',
              stackTrace: SentryStackTrace(frames: [
                SentryStackFrame(
                  absPath: '/Users/private/app',
                  instructionAddr: '0x12ab',
                  imageAddr: '0x1000',
                )
              ]),
            )
          ],
        ),
        Hint())!;
    final frame = event.exceptions!.single.stackTrace!.frames.single;
    expect(frame.instructionAddr, '0x12ab');
    expect(frame.absPath, isNull);
    expect(jsonEncode(event.toJson()), isNot(contains('/Users/private')));
  });

  test('实际安装只包装一次，框架及平台入口保留原处理器并发送异常', () async {
    final oldFlutter = FlutterError.onError;
    final oldDart = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = oldFlutter;
      PlatformDispatcher.instance.onError = oldDart;
    });
    var flutterCalls = 0;
    var dartCalls = 0;
    FlutterError.onError = (_) => flutterCalls++;
    PlatformDispatcher.instance.onError = (_, __) {
      dartCalls++;
      return false;
    };
    monitor.installHandlers();
    monitor.installHandlers();
    FlutterError.reportError(FlutterErrorDetails(
        exception: StateError('test failure'), stack: StackTrace.current));
    expect(
        PlatformDispatcher.instance.onError!(
            StateError('test failure'), StackTrace.current),
        isFalse);
    await transport.receivedTwo.future.timeout(const Duration(seconds: 5));
    await Sentry.close();
    expect(flutterCalls, 1);
    expect(dartCalls, 1);
    expect(transport.transactions, hasLength(2));
  });
}
