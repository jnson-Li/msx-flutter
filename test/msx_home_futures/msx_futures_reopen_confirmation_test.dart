import 'dart:async';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_position_reconciler.dart';
import '../helpers/msx_position_sync_fixture.dart';

void main() {
  // 不再等待重开候选确认；时间比较拒绝旧 WS，请求期间的真实新 WS 始终即时生效。
  for (final scenario in positionSyncCases()) {
    group('$scenario immediate reopen', () {
      late PositionSyncFixture f;
      setUp(() => f = PositionSyncFixture(scenario));
      test(
          'older positive cannot reopen dated zero; newer same-size reopen is immediate',
          () async {
        f.push('2', time: 100);
        f.push('0', time: 200);
        expect(f.push('2', time: 100), isFalse);
        expect(f.visible, isEmpty);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        expect(f.push('2', time: 300), isTrue);
        expect(f.size, '2');
        response.complete([f.position('0', time: 200)]);
        await pending;
        expect(f.size, '2');
      });
      test(
          'unversioned reopen is immediate and complete HTTP confirms without waiting',
          () async {
        f.push('0');
        expect(f.push('3'), isTrue);
        expect(f.size, '3');
        await f.refresh([f.position('3')]);
        expect(f.size, '3');
      });
      test(
          'close reopen and increase during slow HTTP remain newest visible state',
          () async {
        f.push('2', time: 100);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('0', time: 200);
        f.push('2', time: 300);
        f.push('5', time: 400);
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.size, '5');
      });
      test(
          'zero during slow HTTP hides position; fresh HTTP without positive WS restores actual reopen',
          () async {
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('0', time: 200);
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.visible, isEmpty);
        await f.refresh([f.position('3', time: 300)]);
        expect(f.size, '3');
      });
      test(
          'main/welfare and other directions/symbols do not share request protection',
          () async {
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('0');
        old.complete([
          f.position('2'),
          f.position('5', welfare: !scenario.welfare),
          f.position('7', side: scenario.side == 'LONG' ? 'SHORT' : 'LONG'),
          f.position('9', symbol: 'other_usdt'),
        ]);
        await pending;
        expect(f.visible.map((p) => p.positionSize).toSet(), {'5', '7', '9'});
      });
      test(
          'account reset prevents previous session result from replacing new open',
          () async {
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.guard.invalidate();
        f.push('3', time: 10);
        old.complete([f.position('2', time: 300)]);
        await pending;
        expect(f.size, '3');
      });
    });
  }

  test(
      'polling starts after login, survives refresh, stops on logout and dispose',
      () {
    fakeAsync((clock) {
      var active = false;
      var calls = 0;
      final polling = MSXFuturesPositionPolling(
        refresh: () async => calls++,
        isActive: () => active,
      );
      clock.elapse(const Duration(seconds: 10));
      expect(calls, 0);
      active = true;
      polling.start();
      clock.elapse(const Duration(seconds: 3));
      polling.start();
      clock.elapse(const Duration(seconds: 2));
      expect(calls, 1);
      clock.elapse(const Duration(seconds: 5));
      expect(calls, 2);
      active = false;
      polling.cancel();
      clock.elapse(const Duration(seconds: 10));
      expect(calls, 2);
      active = true;
      polling.start();
      clock.elapse(const Duration(seconds: 5));
      expect(calls, 3);
      active = false;
      clock.elapse(const Duration(seconds: 5));
      expect(calls, 3);
      polling.cancel();
      active = true;
      clock.elapse(const Duration(seconds: 10));
      expect(calls, 3);
    });
  });

  test('polling retries after HTTP failure without unhandled timer errors', () {
    fakeAsync((clock) {
      var calls = 0;
      final polling = MSXFuturesPositionPolling(
        refresh: () async {
          if (++calls == 1) throw StateError('mock offline');
        },
        isActive: () => true,
      );
      polling.start();
      clock.elapse(const Duration(seconds: 10));
      expect(calls, 2);
      polling.cancel();
    });
  });
}
