import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_services/msx_perpetual_funding_refresh.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

const _epoch = 1800000000000;
MSXFuturesFundRateModel _rate(int deadline, {String symbol = 'btc_usdt'}) =>
    MSXFuturesFundRateModel.fromMap({
      'symbol': symbol,
      'nextCollectionTime': deadline,
      'fundingRate': '0.001',
      'collectionInternal': 8,
    });

void main() {
  // 保留实际 Provider、倒计时、可见性与共享请求锁，仅隔离网络和时间。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('${market.name} 首次失败后两秒补查，恢复真实周期并逐秒显示', (tester) async {
      final h = _Harness(tester, market);
      h.fetch = (_) async {
        if (h.calls == 1) throw TimeoutException('fixture timeout');
        return _rate(_epoch + h.elapsed() + 10000);
      };
      await h.mount();
      expect(find.text('--:--:--'), findsOneWidget);
      expect(h.calls, 1);
      await tester.pump(const Duration(milliseconds: 1999));
      expect(h.calls, 1);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(h.calls, 2);
      expect(find.text('00:00:10'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:00:09'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('${market.name} 到期响应缺时间不覆盖旧周期，两秒后恢复', (tester) async {
      final h = _Harness(tester, market);
      h.container
          .read(h.provider.notifier)
          .updateFundRateM(_rate(_epoch + 1000));
      h.fetch = (_) async =>
          h.calls == 1 ? _rate(0) : _rate(_epoch + h.elapsed() + 10000);
      await h.mount();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(h.calls, 1);
      expect(find.text('00:00:00'), findsOneWidget);
      expect(h.container.read(h.provider).fundRateM.nextCollectionTime,
          _epoch + 1000);
      await tester.pump(const Duration(milliseconds: 1999));
      expect(h.calls, 1);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(h.calls, 2);
      expect(find.text('00:00:10'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('${market.name} 未拿到周期时暂停补查，恢复后立即加载', (tester) async {
      final h = _Harness(tester, market);
      h.fetch = (_) async => _rate(0);
      await h.mount();
      expect(h.calls, 1);
      h.visible.value = false;
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(h.calls, 1);
      h.fetch = (_) async => _rate(_epoch + h.elapsed() + 10000);
      h.visible.value = true;
      await tester.pump();
      await tester.pump();
      expect(h.calls, 2);
      expect(find.text('00:00:10'), findsOneWidget);
      await h.dispose();
      await tester.pump(const Duration(seconds: 10));
      expect(h.calls, 2);
    });
  }

  test('首次加载、手动刷新和倒计时补查合并同币对在途请求', () async {
    final coordinator = MSXPerpetualFundingRefreshCoordinator();
    final response = Completer<MSXFuturesFundRateModel>();
    var calls = 0;
    final writes = <MSXFuturesFundRateModel>[];
    Future<void> run() => coordinator.run(
        symbol: 'btc_usdt',
        generation: 1,
        isCurrent: () => true,
        fetch: (_) {
          calls++;
          return response.future;
        },
        apply: writes.add);
    final first = run();
    final manual = run();
    final countdown = run();
    expect(calls, 1);
    response.complete(_rate(_epoch + 1000));
    await Future.wait([first, manual, countdown]);
    expect(writes, hasLength(1));
    await run();
    expect(calls, 2);
    expect(writes, hasLength(2));
  });

  test('切币再切回后，旧代次响应不能覆盖新周期或释放新请求锁', () async {
    final coordinator = MSXPerpetualFundingRefreshCoordinator();
    final old = Completer<MSXFuturesFundRateModel>();
    final middle = Completer<MSXFuturesFundRateModel>();
    final latest = Completer<MSXFuturesFundRateModel>();
    final writes = <MSXFuturesFundRateModel>[];
    Future<void> run(String symbol, int generation,
            Future<MSXFuturesFundRateModel> response) =>
        coordinator.run(
            symbol: symbol,
            generation: generation,
            isCurrent: () => true,
            fetch: (_) => response,
            apply: writes.add);
    final a = run('btc_usdt', 1, old.future);
    final b = run('eth_usdt', 2, middle.future);
    final c = run('btc_usdt', 3, latest.future);
    old.complete(_rate(_epoch + 1000));
    middle.complete(_rate(_epoch + 2000, symbol: 'eth_usdt'));
    await Future.wait([a, b]);
    expect(writes, isEmpty);
    var duplicateCalls = 0;
    final duplicate = coordinator.run(
        symbol: 'btc_usdt',
        generation: 3,
        isCurrent: () => true,
        fetch: (_) async {
          duplicateCalls++;
          return _rate(0);
        },
        apply: writes.add);
    expect(duplicateCalls, 0);
    latest.complete(_rate(_epoch + 10000));
    await Future.wait([c, duplicate]);
    expect(writes.single.nextCollectionTime, _epoch + 10000);
  });

  test('查询异常向调用方报告且释放请求锁，重试可写入', () async {
    final coordinator = MSXPerpetualFundingRefreshCoordinator();
    var calls = 0;
    final writes = <MSXFuturesFundRateModel>[];
    Future<void> run() => coordinator.run(
        symbol: 'btc_usdt',
        generation: 1,
        isCurrent: () => true,
        fetch: (_) async {
          if (++calls == 1) throw StateError('fixture offline');
          return _rate(_epoch + 1000);
        },
        apply: writes.add);
    await expectLater(run(), throwsStateError);
    expect(writes, isEmpty);
    await run();
    expect(calls, 2);
    expect(writes, hasLength(1));
  });

  test('页面销毁后的在途响应不写入', () async {
    final coordinator = MSXPerpetualFundingRefreshCoordinator();
    final response = Completer<MSXFuturesFundRateModel>();
    var mounted = true;
    var writes = 0;
    final pending = coordinator.run(
        symbol: 'btc_usdt',
        generation: 1,
        isCurrent: () => mounted,
        fetch: (_) => response.future,
        apply: (_) => writes++);
    mounted = false;
    response.complete(_rate(_epoch + 1000));
    await pending;
    expect(writes, 0);
  });

  for (final deadline in [0, -1]) {
    test('结算时间 $deadline 不写入，已有数据保持原样', () async {
      var current = _rate(_epoch + 1000);
      await refreshCurrentPerpetualFundingRate(
          symbol: 'btc_usdt',
          isCurrent: () => true,
          fetch: (_) async => _rate(deadline),
          apply: (value) => current = value);
      expect(current.nextCollectionTime, _epoch + 1000);
    });
  }
}

class _Harness {
  _Harness(this.tester, this.market) : started = tester.binding.clock.now() {
    addTearDown(container.dispose);
    addTearDown(visible.dispose);
  }
  final WidgetTester tester;
  final MSXKlineMarketType market;
  final DateTime started;
  final container = ProviderContainer();
  final visible = ValueNotifier(true);
  final coordinator = MSXPerpetualFundingRefreshCoordinator();
  late Future<MSXFuturesFundRateModel> Function(String) fetch;
  var calls = 0;
  var mounted = true;
  int elapsed() =>
      tester.binding.clock.now().difference(started).inMilliseconds;
  FuturesStateNotifierProvider get provider =>
      futuresStateProvider(type: market);

  Future<void> mount() async {
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            home: ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, active, child) =>
              MSXFundingVisibility(visible: active, child: child!),
          child: Consumer(builder: (context, ref, _) {
            final rate = ref.watch(provider.select((state) => state.fundRateM));
            return MSXPerpetualFundingCountdown(
                symbol: 'btc_usdt',
                nextCollectionTime:
                    rate.symbol == 'btc_usdt' ? rate.nextCollectionTime : 0,
                now: () =>
                    DateTime.fromMillisecondsSinceEpoch(_epoch + elapsed()),
                elapsedMilliseconds: elapsed,
                refresh: () => coordinator.run(
                    symbol: 'btc_usdt',
                    generation: 1,
                    isCurrent: () => mounted,
                    fetch: (symbol) {
                      calls++;
                      return fetch(symbol);
                    },
                    apply: container.read(provider.notifier).updateFundRateM),
                builder: (_, text) => Text(text));
          }),
        ))));
    await tester.pump();
  }

  Future<void> dispose() async {
    mounted = false;
    await tester.pumpWidget(const SizedBox());
  }
}
