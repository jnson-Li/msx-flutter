import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;

void main() {
  tearDown(() => MSXSentryHomePerformance.foreground = null);

  for (final page in MSXSentryHomePerformance.pagePaths) {
    testWidgets('$page 加载期间记录所有方法、未知接口和交互请求', (tester) async {
      final root = RecordingSpan();
      final failures = <String>[];
      final performance = MSXSentryHomePerformance(
        enabled: () => true,
        pagePath: page,
        startTransaction: () => root,
        userIdProvider: () => 'fixture-user',
        onHttpFailure: (path, status, outcome, uid, method) =>
            failures.add('$method $path'),
      )..activate();
      final load = performance.begin()!;
      load.firstFrame();
      final dio = Dio()..interceptors.add(MSXSentryHomeInterceptor());
      // 通过真实拦截器入口验证，不发起网络请求或真实下单。
      final requests = <RequestOptions>[];
      for (final method in ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']) {
        final options = RequestOptions(
          path: '/new/order/submit',
          method: method,
          queryParameters: {'token': 'fixture-secret'},
          data: {'password': 'fixture-secret'},
        );
        requests.add(options);
        dio.interceptors.last.onRequest(options, RequestInterceptorHandler());
      }
      await tester.pump(const Duration(seconds: 3));
      expect(root.finishes, 0);
      for (final request in requests) {
        dio.interceptors.last.onResponse(
          Response(requestOptions: request, statusCode: 200),
          ResponseInterceptorHandler(),
        );
      }
      await tester.pump(const Duration(seconds: 2));
      expect(root.tags['outcome'], 'settled');
      expect(root.data['request_count'], 5);
      expect(root.children.map((span) => span.data['http.request.method']),
          ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']);
      for (final span in root.children) {
        expect(span.tags['uid'], 'fixture-user');
        expect(span.tags['page.path'], page);
        expect(span.description, endsWith('/new/order/submit'));
        expect(span.data.toString(), isNot(contains('fixture-secret')));
      }
      expect(performance.request('/after/settled', 'POST'), isNull);
      expect(failures, isEmpty);
      dio.close();
    });
  }

  testWidgets('加载期间交互失败保留真实方法、UID 和归一化路径', (tester) async {
    final root = RecordingSpan();
    final failures = <List<Object?>>[];
    final performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () => root,
      userIdProvider: () => 'fixture-user',
      onHttpFailure: (path, status, outcome, uid, method) =>
          failures.add([path, status, outcome, uid, method]),
    );
    final load = performance.begin()!;
    load.firstFrame();
    performance.request('/order/123456?token=fixture-secret', 'DELETE')!
        .finish(status: 503);
    await tester.pump(const Duration(seconds: 2));
    expect(failures, [
      ['/order/:id', 503, 'complete', 'fixture-user', 'DELETE']
    ]);
    expect(root.tags['outcome'], 'error');
    expect(root.children.single.description, 'DELETE /order/:id');
  });

  test('动态地址、UUID、长串和查询参数不进入上报路径', () {
    final root = RecordingSpan();
    final performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () => root,
    );
    final load = performance.begin()!;
    for (final path in [
      '/user/325773559825/detail?token=fixture-secret',
      '/user/0x1234567890123456789012345678901234567890/detail',
      '/user/12345678-1234-1234-1234-123456789012/detail',
      '/user/fixture-long-string-123456789/detail',
    ]) {
      performance.request(path, 'GET')!.finish(status: 200);
    }
    expect(root.children.map((span) => span.description),
        everyElement('GET /user/:id/detail'));
    load.finish('cancelled');
  });
  test('短 ID 按路由参数位置归一化，静态操作名保持不变', () {
    final root = RecordingSpan();
    final performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () => root,
    );
    final load = performance.begin()!;
    for (final operation in ['remark', 'default']) {
      performance.request('/ex/invite/invite-code/$operation/inv_ab12', 'PUT')!
          .finish(status: 200);
      expect(root.children.last.description,
          'PUT /ex/invite/invite-code/$operation/:id');
    }
    performance.request('/ex/invite/invite-code/inv_ab12', 'DELETE')!
        .finish(status: 200);
    expect(root.children.last.description, 'DELETE /ex/invite/invite-code/:id');
    performance.request('/ex/invite/invite-code/custom', 'POST')!
        .finish(status: 200);
    expect(root.children.last.description, 'POST /ex/invite/invite-code/custom');
    performance.request('/user/fixture@example.com/detail', 'GET')!
        .finish(status: 200);
    expect(root.children.last.description, 'GET /user/:id/detail');
    load.finish('cancelled');
  });

}
