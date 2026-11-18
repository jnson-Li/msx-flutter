import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_performance/msx_page_load_observer.dart';
import 'package:msx/msx_performance/msx_performance_page_route.dart';

import 'page_performance_fakes.dart';

void main() {
  testWidgets('直接 Material 导航按 Widget 类型统计首帧，保留返回值和构造次数', (tester) async {
    final fake = FakePagePerformance();
    final key = GlobalKey<NavigatorState>();
    var builds = 0;
    await tester
        .pumpWidget(MaterialApp(navigatorKey: key, home: const SizedBox()));
    final result = key.currentState!.push<int>(MSXPerformancePageRoute<int>(
      performance: fake.performance,
      builder: (_) {
        builds++;
        return const _DirectPage();
      },
    ));
    await tester.pumpAndSettle();
    expect(builds, 1);
    expect(fake.traces.single.attributes['page'], '/widget/_DirectPage');
    expect(fake.traces.single.attributes['outcome'], 'success');
    key.currentState!.pop(7);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(fake.traces, hasLength(1));
  });
  testWidgets('实际 GoRouter 首帧按静态路由模板上报，不携带参数；重建不重复', (tester) async {
    final fake = FakePagePerformance();
    final observer = MSXPageLoadObserver(performance: fake.performance);
    final router = GoRouter(
      initialLocation: '/orders/fixture-id?token=fixture',
      observers: [observer],
      routes: observer.registerRoutes([
        GoRoute(path: '/orders/:id', builder: (_, __) => const Text('order')),
        GoRoute(path: '/settings', builder: (_, __) => const Text('settings')),
      ]),
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(fake.traces.single.name, 'page_frame_orders_id');
    expect(fake.traces.single.attributes['page'], '/orders/:id');
    expect(fake.traces.single.attributes['outcome'], 'success');
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    expect(fake.traces, hasLength(1));
    router.push('/settings');
    await tester.pumpAndSettle();
    expect(fake.traces.last.name, 'page_frame_settings');
    router.pop();
    await tester.pumpAndSettle();
    expect(fake.traces, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });

  testWidgets('同帧 push 后退出标为取消；弹窗不统计成新页面', (tester) async {
    final fake = FakePagePerformance();
    final observer = MSXPageLoadObserver(performance: fake.performance);
    final key = GlobalKey<NavigatorState>();
    observer.registerRoutes(
        [GoRoute(path: '/next', builder: (_, __) => const SizedBox())]);
    await tester.pumpWidget(MaterialApp(
        navigatorKey: key,
        navigatorObservers: [observer],
        home: const SizedBox()));
    key.currentState!.push(MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/next'),
        builder: (_) => const Text('next')));
    key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(fake.traces.single.attributes['outcome'], 'cancelled');
    showDialog<void>(
        context: key.currentContext!,
        builder: (_) => const AlertDialog(content: Text('dialog')));
    await tester.pumpAndSettle();
    expect(fake.traces, hasLength(1));
    key.currentState!.pop();
    await tester.pumpAndSettle();
  });

  testWidgets('主 Tab 预建不采集，激活和再次进入各采一次，普通重建不重复', (tester) async {
    final fake = FakePagePerformance();
    Widget host(bool active) => Directionality(
        textDirection: TextDirection.ltr,
        child: MSXPageFirstFrame(
          page: '/main/trade',
          active: active,
          performance: fake.performance,
          child: const Text('trade'),
        ));
    await tester.pumpWidget(host(false));
    expect(fake.traces, isEmpty);
    await tester.pumpWidget(host(true));
    await tester.pump();
    expect(fake.traces.single.attributes['outcome'], 'success');
    await tester.pumpWidget(host(true));
    expect(fake.traces, hasLength(1));
    await tester.pumpWidget(host(false));
    await tester.pumpWidget(host(true));
    await tester.pump();
    expect(fake.traces, hasLength(2));
  });
}

class _DirectPage extends StatelessWidget {
  const _DirectPage();
  @override
  Widget build(BuildContext context) => const Text('direct');
}
