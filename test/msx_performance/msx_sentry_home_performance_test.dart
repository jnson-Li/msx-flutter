import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_network_clients.dart';
import 'package:msx/msx_performance/msx_sentry_home_observer.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

// 不初始化原生插件、不访问网络；断言实际上传字段和父子 span 生命周期。
class ResponseHandler extends ResponseInterceptorHandler {
  Future<dynamic> get result => future;
}

class ErrorHandler extends ErrorInterceptorHandler {
  Future<dynamic> get result => future;
}

class RecordingSpan implements ISentrySpan {
  final tags = <String, String>{};
  final data = <String, dynamic>{};
  final measurements = <String, num>{};
  final children = <RecordingSpan>[];
  String? description;
  int finishes = 0;
  DateTime? endedAt;
  @override
  SpanStatus? status;
  @override
  ISentrySpan startChild(String operation,
      {String? description, DateTime? startTimestamp}) {
    final child = RecordingSpan()..description = description;
    children.add(child);
    return child;
  }

  @override
  void setTag(String key, String value) => tags[key] = value;
  @override
  void setData(String key, dynamic value) => data[key] = value;
  @override
  void setMeasurement(String name, num value, {SentryMeasurementUnit? unit}) =>
      measurements[name] = value;
  @override
  Future<void> finish(
      {SpanStatus? status, DateTime? endTimestamp, Hint? hint}) async {
    finishes++;
    endedAt = endTimestamp;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 保留首页子树在 initState 发出首次请求的实际创建顺序。
class RequestOnInit extends StatefulWidget {
  const RequestOnInit({super.key, required this.onInit});
  final VoidCallback onInit;
  @override
  State<RequestOnInit> createState() => _RequestOnInitState();
}

class _RequestOnInitState extends State<RequestOnInit> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  const endpoint = '/ex/app/public/banner/list';
  late List<RecordingSpan> spans;
  late MSXSentryHomePerformance performance;
  setUp(() {
    spans = [];
    performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () {
        final span = RecordingSpan();
        spans.add(span);
        return span;
      },
    );
  });

  test('未配置时不创建统计，采样值校验边界', () {
    final disabled = MSXSentryHomePerformance(
        enabled: () => false,
        startTransaction: () => throw StateError('must not start'));
    expect(disabled.begin(), isNull);
    for (final input in ['NaN', 'Infinity', '-1', '1.1', 'invalid']) {
      expect(MSXSentryHomePerformance.sampleRate(input), 0.1);
    }
    expect(MSXSentryHomePerformance.sampleRate('0'), 0);
    expect(MSXSentryHomePerformance.sampleRate('1'), 1);
  });

  testWidgets('首帧与接口耗时独立，在途请求阻止空闲结束，完成后只结束一次', (tester) async {
    final load = performance.begin()!;
    final first = performance.request(endpoint, 'GET')!;
    final second = performance.request(endpoint, 'GET')!;
    load.firstFrame();
    expect(spans.single.measurements.keys, contains('home.first_frame'));
    first.finish(status: 200);
    await tester.pump(const Duration(seconds: 3));
    expect(spans.single.finishes, 0);
    second.finish(status: 200);
    await tester.pump(const Duration(seconds: 2));
    expect(spans.single.tags['outcome'], 'settled');
    expect(spans.single.data['request_count'], 2);
    expect(spans.single.children.every((child) => child.finishes == 1), isTrue);
    load.finish('cancelled');
    second.finish(status: 500);
    expect(spans.single.finishes, 1);
    expect(performance.request(endpoint, 'GET'), isNull);
  });

  testWidgets('超时结束所有在途请求，迟到响应不影响下一轮', (tester) async {
    performance.begin()!.firstFrame();
    final oldRequest = performance.request(endpoint, 'GET')!;
    await tester.pump(const Duration(seconds: 30));
    expect(spans.first.tags['outcome'], 'timeout');
    expect(spans.first.children.single.finishes, 1);
    final next = performance.begin()!;
    oldRequest.finish(status: 200);
    expect(spans.last.finishes, 0);
    next.finish('cancelled');
  });

  testWidgets('HTTP 失败标记本轮错误；无请求可正常记录缓存首帧', (tester) async {
    performance.begin()!.firstFrame();
    performance.request(endpoint, 'GET')!.finish(status: 503);
    await tester.pump(const Duration(seconds: 2));
    expect(spans.first.tags['outcome'], 'error');
    performance.begin()!.firstFrame();
    await tester.pump(const Duration(seconds: 2));
    expect(spans.last.data['request_count'], 0);
    expect(spans.last.tags['outcome'], 'settled');
  });

  testWidgets('观察器先于首页子树创建，初次请求挂入同一个首帧 transaction', (tester) async {
    await tester.pumpWidget(MSXSentryHomeObserver(
      active: true,
      performance: performance,
      child: RequestOnInit(onInit: () {
        performance.request(endpoint, 'GET')!.finish(status: 200);
      }),
    ));
    expect(spans.single.children.length, 1);
    expect(spans.single.measurements, contains('home.first_frame'));
    await tester.pump(); // 数据已应用后，还需实际绘制一帧。
    await tester.pump(const Duration(seconds: 2));
    expect(spans.single.tags['outcome'], 'settled');
    await tester.pumpWidget(const SizedBox());
  });

  test('监控初始化异常不能中断页面或请求', () {
    final broken = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () => throw StateError('fixture'),
    );
    expect(broken.begin(), isNull);
    final options = RequestOptions(path: endpoint, method: 'GET');
    final handler = RequestInterceptorHandler();
    expect(() => MSXSentryHomeInterceptor(broken).onRequest(options, handler),
        returnsNormally);
    expect(handler.isCompleted, isTrue);
  });

  testWidgets('登录、同账号刷新、换账号和退出事件正确切分，释放页面后取消监听', (tester) async {
    String? uid;
    performance.userIdProvider = () => uid;
    final events = StreamController<Object?>.broadcast(sync: true);
    await tester.pumpWidget(MSXSentryHomeObserver(
      active: true,
      performance: performance,
      identityChanges: events.stream,
      child: const SizedBox(),
    ));
    expect(spans.last.tags['login_state'], 'anonymous');
    uid = '10001';
    events.add(null);
    await tester.pump();
    expect(spans.length, 2);
    expect(spans.first.tags['outcome'], 'identity_changed');
    expect(spans.last.tags['uid'], '10001');
    expect(spans.last.tags['trigger'], 'identity_change');
    events.add(null);
    await tester.pump();
    expect(spans.length, 2);
    uid = '10002';
    events.add(null);
    await tester.pump();
    expect(spans.last.tags['uid'], '10002');
    uid = null;
    events.add(null);
    await tester.pump();
    expect(spans.last.tags.containsKey('uid'), isFalse);
    expect(spans.last.tags['login_state'], 'anonymous');
    await tester.pumpWidget(const SizedBox());
    expect(events.hasListener, isFalse);
    await events.close();
  });

  test('所有路径和方法均采集，保留单轮预算限制', () {
    final load = performance.begin()!;
    expect(performance.request('/new/endpoint', 'GET'), isNotNull);
    expect(performance.request(endpoint, 'POST'), isNotNull);
    for (var i = 0; i < 78; i++) {
      expect(performance.request(endpoint, 'GET'), isNotNull);
    }
    expect(performance.request(endpoint, 'GET'), isNull);
    load.finish('cancelled');
  });

  testWidgets('保留 Tab 激活、重建、离开、后台与释放时序', (tester) async {
    Widget page(bool active) => MSXSentryHomeObserver(
          active: active,
          performance: performance,
          child: const SizedBox(),
        );
    await tester.pumpWidget(page(false));
    expect(spans, isEmpty);
    await tester.pumpWidget(page(true));
    expect(spans.single.measurements, contains('home.first_frame'));
    await tester.pumpWidget(page(true));
    expect(spans.length, 1);
    await tester.pumpWidget(page(false));
    expect(spans.first.tags['outcome'], 'cancelled');
    await tester.pumpWidget(page(true));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(spans.last.tags['outcome'], 'background');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(spans.length, 3);
    await tester.pumpWidget(const SizedBox());
    expect(spans.last.tags['outcome'], 'cancelled');
  });

  test('拦截器保留业务响应且不上传查询、头、正文及域名', () async {
    final dio = msxCreateMonitoredDio();
    expect(dio.interceptors.whereType<MSXSentryHomeInterceptor>().length, 1);
    dio.close();
    final load = performance.begin()!;
    final interceptor = MSXSentryHomeInterceptor(performance);
    final options = RequestOptions(
      path: 'https://example.invalid$endpoint?secret=fixture-query',
      method: 'GET',
      headers: {'Authorization': 'fixture-header'},
      data: 'fixture-body',
    );
    final requestHandler = RequestInterceptorHandler();
    interceptor.onRequest(options, requestHandler);
    final response = Response<dynamic>(
        requestOptions: options, statusCode: 200, data: 'fixture-response');
    final handler = ResponseHandler();
    interceptor.onResponse(response, handler);
    expect((await handler.result).data, same(response));
    final child = spans.single.children.single;
    expect(child.description, 'GET $endpoint');
    expect(child.data, {
      'http.request.method': 'GET',
      'http.response.status_code': 200,
    });
    expect(child.finishes, 1);
    load.finish('settled');
  });

  for (final type in [
    DioExceptionType.receiveTimeout,
    DioExceptionType.cancel,
    DioExceptionType.connectionError,
  ]) {
    test('拦截器透传 $type 并记录安全失败分类', () async {
      final load = performance.begin()!;
      final interceptor = MSXSentryHomeInterceptor(performance);
      final options = RequestOptions(path: endpoint, method: 'GET');
      interceptor.onRequest(options, RequestInterceptorHandler());
      final error = DioException(
          requestOptions: options, type: type, message: 'fixture-secret');
      final handler = ErrorHandler();
      interceptor.onError(error, handler);
      await expectLater(handler.result,
          throwsA(predicate<dynamic>((state) => identical(state.data, error))));
      final child = spans.single.children.single;
      expect(
          child.tags['outcome'],
          type == DioExceptionType.cancel
              ? 'cancelled'
              : type == DioExceptionType.receiveTimeout
                  ? 'timeout'
                  : 'error');
      expect(child.data.toString(), isNot(contains('fixture-secret')));
      load.finish('cancelled');
    });
  }
}
