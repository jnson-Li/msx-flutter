import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/msx_position_sync_fixture.dart';

void main() {
  // 完整 HTTP 的缺记录可直接清仓；保留时间水位拦截旧 WS，并发缺仓屏障不使用 TTL。
  for (final scenario in positionSyncCases()) {
    group('$scenario complete HTTP absence', () {
      late PositionSyncFixture f;
      setUp(() => f = PositionSyncFixture(scenario));
      Future<void> absent() async {
        f.push('2', time: 100);
        await f.refresh([]);
        expect(f.visible, isEmpty);
      }

      test(
          'empty response clears immediately; next equal-time correct row restores',
          () async {
        await absent();
        await f.refresh([f.position('2', time: 100)]);
        expect(f.size, '2');
        await f.refresh([]);
        expect(f.visible, isEmpty);
      });
      test(
          'old/equal WS cannot restore absent position; strictly newer reopen can',
          () async {
        await absent();
        expect(f.push('2', time: 90), isFalse);
        expect(f.push('2', time: 100), isFalse);
        expect(f.visible, isEmpty);
        expect(f.push('3', time: 200), isTrue);
        expect(f.size, '3');
      });
      test('HTTP begun before absence application cannot restore old positive',
          () async {
        f.push('2', time: 100);
        final empty = Completer<List<MSXFuturesPositionModel>>();
        final first = f.refreshWith(empty.future);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final second = f.refreshWith(old.future);
        empty.complete([]);
        await first;
        old.complete([f.position('2', time: 100)]);
        await second;
        expect(f.visible, isEmpty);
        await f.refresh([f.position('2', time: 100)]);
        expect(f.size, '2');
      });
      test(
          'later completed HTTP rejects earlier request regardless its late positive',
          () async {
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        await f.refresh([]);
        old.complete([f.position('2')]);
        await pending;
        expect(f.visible, isEmpty);
      });
      test(
          'dated close during recovery blocks old HTTP and supports same-size reopen',
          () async {
        await absent();
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('0', time: 200);
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.visible, isEmpty);
        await f.refresh([f.position('0', time: 200)]);
        expect(f.visible, isEmpty);
        expect(f.push('2', time: 300), isTrue);
        expect(f.size, '2');
      });
      test('reopen and increase during empty HTTP cannot be swallowed',
          () async {
        await absent();
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('3', time: 200);
        f.push('5', time: 300);
        old.complete([]);
        await pending;
        expect(f.size, '5');
        await f.refresh([f.position('5', time: 300)]);
        expect(f.size, '5');
      });
      test('failure retains state and retry applies complete snapshot',
          () async {
        f.push('2');
        await expectLater(
            f.refreshWith(Future.error(StateError('mock offline'))),
            throwsStateError);
        expect(f.size, '2');
        await f.refresh([]);
        expect(f.visible, isEmpty);
      });
      test(
          'account clear rejects in-flight recovery and resets timestamp and absence barriers',
          () async {
        await absent();
        final old = Completer<List<MSXFuturesPositionModel>>();
        var applied = false;
        final pending = f.guard.refresh(
            fetch: () => old.future,
            isActive: () => true,
            apply: (_) => applied = true);
        f.guard.invalidate();
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(applied, isFalse);
        expect(f.push('1', time: 10), isTrue);
        await f.refresh([f.position('3', time: 20)]);
        expect(f.size, '3');
      });
    });
  }
}
