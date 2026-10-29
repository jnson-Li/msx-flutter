import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_position_reconciler.dart';

MSXFuturesPositionModel _position(String size) =>
    MSXFuturesPositionModel.fromMap({
      'symbol': 'BTCUSDT',
      'positionSide': 'LONG',
      'positionSize': size,
    });

void main() {
  // 三个市场共用保护：近期正数量 WS 保留原有二十秒窗口，平仓事件不能缩短新开仓保护。
  for (final type in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    test('$type default protection preserves recent WS until twenty seconds',
        () async {
      var elapsed = Duration.zero;
      final guard = MSXFuturesPositionSnapshotGuard(elapsed: () => elapsed);
      var current = <MSXFuturesPositionModel>[];
      guard.updateFromWebsocket(_position('2'));
      Future<void> refresh() => guard.refresh(
            fetch: () async => [],
            isActive: () => true,
            apply: (value) => current = value,
          );
      elapsed = const Duration(milliseconds: 3500);
      await refresh();
      expect(current.single.positionSize, '2');
      elapsed = const Duration(seconds: 20);
      await refresh();
      expect(current, isEmpty);
    });

    test('$type closing event reconciles old position without a zero WS', () {
      fakeAsync((clock) {
        final guard =
            MSXFuturesPositionSnapshotGuard(elapsed: () => clock.elapsed);
        var current = [_position('2')];
        guard.updateFromWebsocket(current.single);
        clock.elapse(const Duration(seconds: 20));
        final reconciler = MSXFuturesPositionReconciler(
          refresh: () => guard.refresh(
            fetch: () async => [],
            isActive: () => true,
            apply: (positions) => current = positions,
          ),
        );
        reconciler.schedule();
        clock.elapse(const Duration(milliseconds: 350));
        expect(current, isEmpty);
        clock.elapse(const Duration(milliseconds: 3150));
        expect(current, isEmpty);
        reconciler.cancel();
      });
    });

    test('$type partial close reconciles remaining quantity', () async {
      var elapsed = Duration.zero;
      final guard = MSXFuturesPositionSnapshotGuard(elapsed: () => elapsed);
      guard.updateFromWebsocket(_position('2'));
      elapsed = const Duration(seconds: 20);
      await guard.refresh(
        fetch: () async => [_position('1')],
        isActive: () => true,
        apply: (positions) => expect(positions.single.positionSize, '1'),
      );
    });

    test('$type auxiliary HTTP cannot restore closed position', () async {
      final notifier = MSXFuturesSateNotifier(type);
      addTearDown(notifier.dispose);
      final response = Completer<List<MSXFuturesPositionModel>>();
      final pending = notifier.refreshPositions(() => response.future);
      notifier.positionSnapshotGuard.updateFromWebsocket(_position('0'));
      notifier.updateAllPositionList([]);
      response.complete([_position('2')]);
      expect(await pending, isTrue);
      expect(notifier.state.allPositionList, isEmpty);
    });

    test('$type older concurrent HTTP cannot replace newer snapshot', () async {
      final notifier = MSXFuturesSateNotifier(type);
      addTearDown(notifier.dispose);
      final response = Completer<List<MSXFuturesPositionModel>>();
      final pending = notifier.refreshPositions(() => response.future);
      await notifier.refreshPositions(() async => []);
      response.complete([_position('2')]);
      expect(await pending, isFalse);
      expect(notifier.state.allPositionList, isEmpty);
    });

    test('$type account clear rejects previous session snapshot', () async {
      final notifier = MSXFuturesSateNotifier(type);
      addTearDown(notifier.dispose);
      final response = Completer<List<MSXFuturesPositionModel>>();
      final pending = notifier.refreshPositions(() => response.future);
      notifier.clearAccountScopedData();
      response.complete([_position('2')]);
      expect(await pending, isFalse);
      expect(notifier.state.allPositionList, isEmpty);
      await notifier.refreshPositions(() async => [_position('3')]);
      expect(notifier.state.allPositionList.single.positionSize, '3');
    });

    test('$type disposed notifier rejects pending snapshot', () async {
      final notifier = MSXFuturesSateNotifier(type);
      final response = Completer<List<MSXFuturesPositionModel>>();
      final pending = notifier.refreshPositions(() => response.future);
      notifier.dispose();
      response.complete([_position('2')]);
      expect(await pending, isFalse);
    });
  }

  test('only closing fills and profit triggers schedule reconciliation', () {
    // 覆盖双向平仓、部分成交与触发；撤单、开仓及未成交挂单不能误当成平仓。
    MSXFuturesOrderModel order(String side, String action, String state,
            {String executed = '1'}) =>
        MSXFuturesOrderModel.fromMap({
          'positionSide': side,
          'orderSide': action,
          'state': state,
          'executedQty': executed,
        });
    expect(shouldReconcileFuturesPosition(order('LONG', 'SELL', 'FILLED')),
        isTrue);
    expect(shouldReconcileFuturesPosition(order('SHORT', 'BUY', 'FILLED')),
        isTrue);
    expect(
        shouldReconcileFuturesPosition(
            order('LONG', 'SELL', 'PARTIALLY_FILLED')),
        isTrue);
    expect(
        shouldReconcileFuturesPosition(
            order('LONG', 'SELL', 'PARTIALLY_FILLED', executed: '0')),
        isFalse);
    for (final state in ['NEW', 'CANCELED', 'REJECTED', 'NOT_TRIGGERED']) {
      expect(
          shouldReconcileFuturesPosition(order('LONG', 'SELL', state),
              isProfitEvent: true),
          isFalse);
    }
    expect(shouldReconcileFuturesPosition(order('LONG', 'BUY', 'FILLED')),
        isFalse);
    expect(shouldReconcileFuturesPosition(order('SHORT', 'SELL', 'FILLED')),
        isFalse);
    expect(
        shouldReconcileFuturesPosition(order('LONG', 'SELL', 'TRIGGERED'),
            isProfitEvent: true),
        isTrue);
  });

  test('events coalesce without postponing confirmation; cancel stops timers',
      () {
    fakeAsync((clock) {
      var calls = 0;
      final reconciler = MSXFuturesPositionReconciler(refresh: () async {
        calls++;
      });
      reconciler.schedule();
      reconciler.schedule();
      clock.elapse(const Duration(milliseconds: 350));
      expect(calls, 1);
      clock.elapse(const Duration(seconds: 1));
      reconciler.schedule();
      clock.elapse(const Duration(milliseconds: 2150));
      expect(calls, 3);
      reconciler.schedule();
      reconciler.cancel();
      clock.elapse(const Duration(seconds: 5));
      expect(calls, 3);
      reconciler.schedule();
      clock.elapse(const Duration(milliseconds: 350));
      expect(calls, 4);
      reconciler.cancel();
    });
  });
}
