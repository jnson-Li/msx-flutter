import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import '../helpers/msx_position_sync_fixture.dart';

void main() {
  test('snapshot parser distinguishes empty complete response from malformed data', () {
    expect(parseFuturesPositionSnapshot([]), isEmpty);
    for (final invalid in [null, {}, 'invalid', [null], [{'symbol': 'BTCUSDT'}],
      [{'symbol': 'BTCUSDT', 'positionSide': 'LONG', 'positionSize': 'invalid'}]]) {
      expect(() => parseFuturesPositionSnapshot(invalid), throwsFormatException);
    }
  });
  // 原正数量过期用例改为验证取消 TTL 后的请求边界，不用等待时间伪装对账正确。
  for (final scenario in positionSyncCases()) {
    group('$scenario post-WS HTTP reconciliation', () {
      late PositionSyncFixture f;
      setUp(() => f = PositionSyncFixture(scenario));
      test('complete empty HTTP immediately clears pre-request WS', () async {
        f.push('2');
        await f.refresh([]);
        expect(f.visible, isEmpty);
      });
      test('complete HTTP immediately corrects pre-request quantity', () async {
        f.push('5');
        await f.refresh([f.position('2')]);
        expect(f.size, '2');
      });
      test('empty HTTP already in flight cannot delete new opening WS', () async {
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('2');
        response.complete([]);
        await pending;
        expect(f.size, '2');
        await f.refresh([f.position('2')]);
        expect(f.size, '2');
      });
      test('new WS during HTTP remains protected only for that request', () async {
        f.push('2');
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('5');
        response.complete([f.position('2')]);
        await pending;
        expect(f.size, '5');
        await f.refresh([f.position('3')]);
        expect(f.size, '3');
      });
      test('valid older in-flight HTTP cannot roll back during-request WS', () async {
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('5', time: 300);
        response.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.size, '5');
      });
      test('proven newer HTTP may supersede WS received during request', () async {
        f.push('2', time: 100);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('3', time: 200);
        response.complete([f.position('5', time: 300)]);
        await pending;
        expect(f.size, '5');
      });
      test('equal-time HTTP cannot override during-request WS but next HTTP may reconcile', () async {
        f.push('2', time: 90);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('5', time: 100);
        response.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.size, '5');
        await f.refresh([f.position('3', time: 100)]);
        expect(f.size, '3');
      });
      test('HTTP failure and invalid payload preserve state; correct retry recovers', () async {
        f.push('2');
        await expectLater(f.refreshWith(Future.error(StateError('mock offline'))), throwsStateError);
        expect(f.size, '2');
        await expectLater(f.guard.refresh(fetch: () async => parseFuturesPositionSnapshot([null]),
          isActive: () => true, apply: (rows) => f.visible = rows), throwsFormatException);
        expect(f.size, '2');
        await f.refresh([]);
        expect(f.visible, isEmpty);
      });
      test('later applied full HTTP prevents earlier request from restoring old state', () async {
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        await f.refresh([]);
        old.complete([f.position('2')]);
        await pending;
        expect(f.visible, isEmpty);
      });
    });
  }
}
