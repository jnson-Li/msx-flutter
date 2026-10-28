import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_uri_routers.dart';

/// 测试装配结果：持有 GoRouter 与发起跳转页面的 BuildContext
class _RouterSetup {
  _RouterSetup(this.router, this.sourceContext);

  final GoRouter router;
  final BuildContext sourceContext;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 从非首页的福利中心占位页发起跳转，用于验证会先回到首页
  Future<_RouterSetup> pumpRouter(WidgetTester tester) async {
    BuildContext? sourceContext;
    final router = GoRouter(
      initialLocation: '/benefit-center',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: '/benefit-center',
          builder: (context, state) {
            sourceContext = context;
            return const Scaffold(body: Text('WelfareCenterPage'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('WelfareCenterPage'), findsOneWidget);
    return _RouterSetup(router, sourceContext!);
  }

  // 粘性广播 maxSize 为 1，取回放队列中的最后一个事件即本次跳转发出的合约事件
  MSXFuturesTabSelectEvent lastStickyFuturesEvent() {
    final event = eventBus.replaySubject.values.last;
    expect(event, isA<MSXFuturesTabSelectEvent>());
    return event as MSXFuturesTabSelectEvent;
  }

  testWidgets('/welfare-center/use 回到首页并发送粘性 U 本位合约事件', (tester) async {
    final setup = await pumpRouter(tester);

    MSXUriRouter().parse(setup.sourceContext, '/welfare-center/use',
        queries: {'market': 'btc_usdt', 'side': 'sell', 'id': '1'});
    await tester.pumpAndSettle();

    expect(find.text('HomePage'), findsOneWidget);
    final event = lastStickyFuturesEvent();
    expect(event.type, kFuturesU);
    expect(event.symbol, 'btc_usdt');
    expect(event.side, 'close');
  });

  testWidgets('/welfare-center/use 缺省 side 时为开仓', (tester) async {
    final setup = await pumpRouter(tester);

    MSXUriRouter().parse(setup.sourceContext, '/welfare-center/use',
        queries: {'market': 'eth_usdt'});
    await tester.pumpAndSettle();

    final event = lastStickyFuturesEvent();
    expect(event.type, kFuturesU);
    expect(event.symbol, 'eth_usdt');
    expect(event.side, 'open');
  });

  testWidgets('/welfare-center/use 与 /futures/usd-m 产生相同的合约事件', (tester) async {
    const queries = {
      'market': 'btc_usdt',
      'side': 'buy',
      'experienceId': '88',
    };

    final usdM = await pumpRouter(tester);
    MSXUriRouter()
        .parse(usdM.sourceContext, '/futures/usd-m', queries: queries);
    await tester.pumpAndSettle();
    final usdMEvent = lastStickyFuturesEvent();

    final welfare = await pumpRouter(tester);
    MSXUriRouter()
        .parse(welfare.sourceContext, '/welfare-center/use', queries: queries);
    await tester.pumpAndSettle();
    final welfareEvent = lastStickyFuturesEvent();

    expect(find.text('HomePage'), findsOneWidget);
    expect(welfareEvent, isNot(same(usdMEvent)));
    expect(welfareEvent.type, usdMEvent.type);
    expect(welfareEvent.symbol, usdMEvent.symbol);
    expect(welfareEvent.side, usdMEvent.side);
    expect(welfareEvent.experienceId, '88');
    expect(welfareEvent.experienceId, usdMEvent.experienceId);
  });

  testWidgets('/welfare-center 暂时关闭，不再跳转旧版原生福利中心', (tester) async {
    // 从首页发起跳转，路由表中仍保留 /benefit-center 占位页，用于确认不会被 push
    BuildContext? homeContext;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) {
            homeContext = context;
            return const Scaffold(body: Text('HomePage'));
          },
        ),
        GoRoute(
          path: '/benefit-center',
          builder: (context, state) =>
              const Scaffold(body: Text('WelfareCenterPage')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    MSXUriRouter()
        .parse(homeContext!, '/welfare-center', queries: {'index': '1'});
    await tester.pumpAndSettle();

    expect(find.text('WelfareCenterPage'), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });
}
