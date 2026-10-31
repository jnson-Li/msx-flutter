import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/msx_position_sync_fixture.dart';

void main() {
  // 无时间消息保留诊断与实时更新；后发 HTTP 立即核对，不保留五秒或永久关闭覆盖。
  for (final scenario in positionSyncCases()) {
    group('$scenario unversioned WS reconciliation', () {
      late PositionSyncFixture f;
      setUp(() => f = PositionSyncFixture(scenario));
      test('post-zero correct HTTP restores same-version position immediately',
          () async {
        f.push('2', time: 100);
        f.push('0');
        expect(f.visible, isEmpty);
        await f.refresh([f.position('2', time: 100)]);
        expect(f.size, '2');
      });
      test('missing and invalid WS time cannot indefinitely block correct HTTP',
          () async {
        for (final invalid in [null, 0, -1, 'invalid']) {
          f.guard.invalidate();
          f.push('2', time: 100);
          f.push('0', time: invalid);
          await f.refresh([f.position('3')]);
          expect(f.size, '3');
        }
      });
      test('identical zero repeats during HTTP are not new business updates',
          () async {
        f.push('0');
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        expect(f.push('0'), isFalse);
        response.complete([f.position('2')]);
        await pending;
        expect(f.size, '2');
      });
      test(
          'zero received during old HTTP wins, next fresh HTTP can confirm reopen',
          () async {
        f.push('2');
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('0');
        response.complete([f.position('2')]);
        await pending;
        expect(f.visible, isEmpty);
        await f.refresh([f.position('3')]);
        expect(f.size, '3');
      });
      test(
          'reopen then increase during old zero HTTP displays newest WS immediately',
          () async {
        f.push('0');
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        expect(f.push('2'), isTrue);
        expect(f.size, '2');
        expect(f.push('5'), isTrue);
        response.complete([f.position('0')]);
        await pending;
        expect(f.size, '5');
        await f.refresh([f.position('5')]);
        expect(f.size, '5');
      });
      test('later genuine unversioned zero still closes after HTTP recovery',
          () async {
        f.push('0');
        await f.refresh([f.position('2')]);
        expect(f.push('0'), isTrue);
        expect(f.visible, isEmpty);
        await f.refresh([]);
        expect(f.visible, isEmpty);
      });
      test(
          'HTTP upgrade to dated zero prevents older dated positive resurrection',
          () async {
        f.push('2', time: 100);
        f.push('0');
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        await f.refresh([f.position('0', time: 200)]);
        expect(f.visible, isEmpty);
        expect(f.push('2', time: 100), isFalse);
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.visible, isEmpty);
        expect(f.push('3', time: 300), isTrue);
        expect(f.size, '3');
      });
      test('failed HTTP preserves zero, retry recovers without any timer',
          () async {
        f.push('0');
        await expectLater(
            f.refreshWith(Future.error(StateError('mock offline'))),
            throwsStateError);
        expect(f.visible, isEmpty);
        await f.refresh([f.position('2')]);
        expect(f.size, '2');
      });
    });
  }
  test(
      'same quantity with changed business fields is a real during-request WS update',
      () async {
    final f = PositionSyncFixture(
        const PositionSyncCase(MSXKlineMarketType.uType, 'LONG', false));
    final first = f.position('2')..leverage = 10;
    f.guard.updateFromWebsocket(first);
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = f.refreshWith(response.future);
    final changed = f.position('2')..leverage = 20;
    expect(f.guard.updateFromWebsocket(changed), isTrue);
    response.complete([first]);
    await pending;
    expect(f.visible.single.leverage, 20);
    await f.refresh([changed]);
    expect(f.visible.single.leverage, 20);
  });
}
