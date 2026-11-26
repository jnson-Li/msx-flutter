import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_observer.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_performance/msx_sentry_pages.dart';
import 'package:sentry/sentry.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;
import 'msx_sentry_home_sdk_test.dart' show MemoryTransport;

void main() {
  tearDown(() => MSXSentryHomePerformance.foreground = null);

  test('异常归属当前路由，跳转期间不沿用旧 Tab 路径', () {
    MSXSentryPages.tabs[1].activate();
    expect(MSXSentryHomePerformance.pagePathForRoute('/'), '/main/market');
    expect(MSXSentryHomePerformance.pagePathForRoute('/orders/:id'),
        '/orders/:id');
    expect(MSXSentryHomePerformance.pagePathForRoute('/k-line-main'),
        '/k-line-main');
    MSXSentryPages.create('/k-line-main', 'K线').activate();
    expect(MSXSentryHomePerformance.pagePathForRoute('/k-line-main'),
        '/k-line-main');
    expect(MSXSentryHomePerformance.pagePathForRoute('/'), '/');
  });

  MSXSentryHomePerformance monitor(String path, RecordingSpan span,
          {String? Function()? uid}) =>
      MSXSentryHomePerformance(
        enabled: () => true,
        startTransaction: () => span,
        pagePath: path,
        pageName: '测试页面',
        requestPaths: MSXSentryPages.readPathsFor(path),
        postPaths:
            path == '/main/wallet' ? MSXSentryPages.cardQueryPaths : const {},
        userIdProvider: uid,
      );

  for (final path in MSXSentryHomePerformance.pagePaths) {
    final endpoint = path == '/main/home'
        ? '/ex/app/public/banner/list'
        : path == '/main/market'
            ? '/ex/spot/market/public/ticker/24h'
            : path == '/main/assets'
                ? '/ex/spot/balance/balance/total'
                : path == '/main/wallet'
                    ? '/api/xcard/card/v2/list'
                    : '/ex/spot/market/public/depth';
    final method = path == '/main/wallet' ? 'POST' : 'GET';
    test('$path 通过真实 SDK 过滤及序列化，保留路径与匿名 IP', () async {
      final transport = MemoryTransport();
      await Sentry.init((options) {
        MSXSentryHomePerformance.configureOptions(options,
            dsn: 'https://public@example.invalid/1', rate: '1');
        options.transport = transport;
      });
      final performance = MSXSentryPages.create(path, '测试页面');
      final load = performance.begin()!;
      load.firstFrame();
      performance.request(endpoint, method)!.finish(status: 200);
      load.finish('settled');
      await transport.sent.future.timeout(const Duration(seconds: 5));
      await Sentry.close();
      final bytes =
          await transport.transactions.single.items.single.dataFactory();
      final event = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      expect(event['transaction'], path);
      expect(event['user'], {'ip_address': '{{auto}}'});
      expect(event['spans'].single['tags']['page.path'], path);
      expect(event['measurements']['business_first_screen'], isNotNull);
    });
    testWidgets('$path 保留首屏、接口和 UID，不记录资源', (tester) async {
      final root = RecordingSpan();
      final performance = monitor(path, root, uid: () => 'test-user');
      final load = performance.begin()!;
      final data = performance.beginData('model')!;
      final request = performance.request(endpoint, method)!;
      load.firstFrame();
      request.finish(status: 200);
      data.finish();
      await tester.pump(const Duration(seconds: 2));
      expect(root.tags['outcome'], 'settled');
      expect(
          root.data.keys,
          containsAll([
            'business.first_screen',
            'business_data_ready',
            'business_render'
          ]));
      expect(root.data, isNot(contains('business.resource_load')));
      expect(root.data, isNot(contains('resource_count')));
      for (final span in [root, ...root.children]) {
        expect(span.tags['page.path'], path);
        expect(span.tags['uid'], 'test-user');
      }
    });
  }

  testWidgets('XCard 只读 POST 保留真实方法，写操作及未知路径不采集', (tester) async {
    final root = RecordingSpan();
    final performance = monitor('/main/wallet', root);
    final load = performance.begin()!;
    performance.request('/api/xcard/card/v2/list', 'POST')!.finish(status: 200);
    expect(root.children.single.data['http.request.method'], 'POST');
    expect(performance.request('/api/xcard/card/v2/created', 'POST'), isNull);
    expect(performance.request('/api/xcard/card/privacy', 'POST'), isNull);
    expect(performance.request('/unknown/private-id', 'GET'), isNull);
    load.finish('cancelled');
  });

  testWidgets('异步任务切页后不借用新加载，返回值和异常保持原样', (tester) async {
    final oldRoot = RecordingSpan(), newRoot = RecordingSpan();
    final oldPage = monitor('/main/market', oldRoot)..activate();
    final oldLoad = oldPage.begin()!;
    final ready = Completer<void>();
    final pending =
        MSXSentryHomePerformance.observePageData('snapshot', () async {
      await ready.future;
      final options = RequestOptions(path: '/ex/spot/market/public/depth');
      MSXSentryHomeInterceptor()
          .onRequest(options, RequestInterceptorHandler());
      return 42;
    });
    oldLoad.finish('cancelled');
    oldPage.deactivate();
    final newPage = monitor('/main/trade', newRoot)..activate();
    final newLoad = newPage.begin()!;
    ready.complete();
    expect(await pending, 42);
    expect(newRoot.children, isEmpty);
    final error = StateError('test');
    await expectLater(
        MSXSentryHomePerformance.observePageData(
            'failure', () async => throw error),
        throwsA(same(error)));
    newLoad.firstFrame();
    await tester.pump(const Duration(seconds: 2));
    expect(newRoot.tags['outcome'], 'error');
  });

  testWidgets('保活 Tab 切换、重建及后台恢复只为当前可见页开启加载', (tester) async {
    final roots = <RecordingSpan>[];
    MSXSentryHomePerformance page(String path) => MSXSentryHomePerformance(
          enabled: () => true,
          pagePath: path,
          startTransaction: () {
            final span = RecordingSpan();
            roots.add(span);
            return span;
          },
        );
    final market = page('/main/market'), trade = page('/main/trade');
    Widget tree(int index) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(children: [
          MSXSentryHomeObserver(
              key: const ValueKey('market'),
              active: index == 0,
              performance: market,
              child: const SizedBox()),
          MSXSentryHomeObserver(
              key: const ValueKey('trade'),
              active: index == 1,
              performance: trade,
              child: const SizedBox()),
        ]));
    await tester.pumpWidget(tree(0));
    await tester.pumpWidget(tree(0));
    expect(roots.length, 1);
    await tester.pumpWidget(tree(1));
    expect(roots.length, 2);
    expect(roots.first.tags['outcome'], 'cancelled');
    expect(MSXSentryHomePerformance.foreground, same(trade));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(MSXSentryHomePerformance.foreground, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(roots.length, 3);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('详情页被覆盖即停止、返回重新采集，销毁不再监听路由', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final roots = <RecordingSpan>[];
    final performance = MSXSentryHomePerformance(
        enabled: () => true,
        pagePath: '/k-line-main',
        startTransaction: () {
          final root = RecordingSpan();
          roots.add(root);
          return root;
        });
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Navigator(
            key: navigator,
            observers: [MSXSentryHomeObserver.routes],
            onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, __, ___) => MSXSentryHomeObserver(
                    active: true,
                    routeAware: true,
                    performance: performance,
                    child: const SizedBox())))));
    expect(roots.length, 1);
    navigator.currentState!.push(
        PageRouteBuilder<void>(pageBuilder: (_, __, ___) => const SizedBox()));
    await tester.pumpAndSettle();
    expect(roots.first.tags['outcome'], 'cancelled');
    expect(MSXSentryHomePerformance.foreground, isNull);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(roots.length, 2);
    expect(MSXSentryHomePerformance.foreground, same(performance));
    await tester.pumpWidget(const SizedBox());
    expect(MSXSentryHomePerformance.foreground, isNull);
  });

  testWidgets('首轮 K 线计算只观察一次，连续推送不使首屏永不结束', (tester) async {
    final root = RecordingSpan();
    final performance = monitor('/k-line-main', root)..activate();
    final load = performance.begin()!;
    final gate = Completer<void>();
    final first = MSXSentryHomePerformance.observePageData(
        'indicators', () => gate.future,
        once: true);
    load.firstFrame();
    await tester.pump(const Duration(seconds: 3));
    expect(root.finishes, 0);
    gate.complete();
    await first;
    final liveUpdate = Completer<void>();
    final second = MSXSentryHomePerformance.observePageData(
        'indicators', () => liveUpdate.future,
        once: true);
    await tester.pump(const Duration(seconds: 2));
    expect(root.tags['outcome'], 'settled');
    expect(root.data['data_task_count'], 1);
    liveUpdate.complete();
    await second;
  });

  testWidgets('Tab 事件在下一帧前发出的请求被采集，观察器接管时不重复开启', (tester) async {
    final roots = <RecordingSpan>[];
    final performance = MSXSentryHomePerformance(
        enabled: () => true,
        pagePath: '/main/wallet',
        postPaths: MSXSentryPages.cardQueryPaths,
        startTransaction: () {
          final root = RecordingSpan();
          roots.add(root);
          return root;
        });
    Widget tree(bool active) => MSXSentryHomeObserver(
        active: active, performance: performance, child: const SizedBox());
    await tester.pumpWidget(tree(false));
    performance.prepare();
    final request = performance.request('/api/xcard/card/v2/list', 'POST')!;
    await tester.pumpWidget(tree(true));
    expect(roots.length, 1);
    request.finish(status: 200);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(roots.single.data['request_count'], 1);
    expect(roots.single.tags['outcome'], 'settled');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Tab 刷新已准备但未显示就销毁时，取消在途加载', (tester) async {
    final root = RecordingSpan();
    final performance = monitor('/main/market', root);
    await tester.pumpWidget(MSXSentryHomeObserver(
        active: false, performance: performance, child: const SizedBox()));
    performance.prepare();
    await tester.pumpWidget(const SizedBox());
    expect(root.finishes, 1);
    expect(root.tags['outcome'], 'cancelled');
    expect(MSXSentryHomePerformance.foreground, isNull);
  });
}
