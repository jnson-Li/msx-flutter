import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

MSXFuturesPositionModel _position(String quantity, {bool welfare = false}) =>
    MSXFuturesPositionModel.fromMap({
      'symbol': 'BTCUSDT',
      'positionSide': 'LONG',
      'positionSize': quantity,
      'welfareAccount': welfare,
    });

void main() {
  test(
      'snapshot parser distinguishes valid empty list from malformed responses',
      () {
    // 合法空仓可以用于对账；结构、主键或数量非法的响应必须显式失败。
    expect(parseFuturesPositionSnapshot([]), isEmpty);
    final valid = _position('2').toMap();
    expect(parseFuturesPositionSnapshot([valid]).single.positionSize, '2');
    for (final invalid in [
      null,
      {},
      'invalid',
      [null],
      [
        valid,
        {'symbol': 'BTCUSDT'}
      ],
      [
        {...valid, 'positionSize': 'invalid'}
      ],
      [
        {...valid, 'symbol': ''}
      ],
      [
        {...valid, 'positionSide': ''}
      ],
      [
        {...valid, 'welfareAccount': 'invalid'}
      ],
    ]) {
      expect(
          () => parseFuturesPositionSnapshot(invalid), throwsFormatException);
    }
  });

  // 用虚拟单调时钟和可控 HTTP 返回顺序覆盖过期边界，不依赖网络或实际等待。
  for (final type in [MSXKlineMarketType.uType, MSXKlineMarketType.cType, MSXKlineMarketType.rwaFutures]) {
    group('$type positive WS override expiry', () {
      late Duration elapsed;
      late MSXFuturesPositionSnapshotGuard guard;
      late MSXFuturesSateNotifier notifier;

      setUp(() {
        elapsed = Duration.zero;
        guard = MSXFuturesPositionSnapshotGuard(
          positiveOverrideTtl: const Duration(seconds: 20),
          elapsed: () => elapsed,
        );
        notifier = MSXFuturesSateNotifier(type);
        addTearDown(notifier.dispose);
      });

      void push(String quantity, {bool welfare = false}) {
        final position = _position(quantity, welfare: welfare);
        guard.updateFromWebsocket(position);
        notifier.updateAllPositionList([position]);
      }

      Future<void> refresh(List<MSXFuturesPositionModel> snapshot) =>
          guard.refresh(
            fetch: () async => snapshot,
            isActive: () => true,
            apply: notifier.updateAllPositionList,
          );

      test('protects before TTL and accepts empty HTTP exactly at TTL',
          () async {
        push('2');
        elapsed = const Duration(milliseconds: 19999);
        await refresh([]);
        expect(notifier.state.allPositionList.single.positionSize, '2');

        elapsed = const Duration(seconds: 20);
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('expired override accepts corrected HTTP quantity and stays cleared',
          () async {
        push('2');
        elapsed = const Duration(seconds: 20);
        await refresh([_position('1')]);
        expect(notifier.state.allPositionList.single.positionSize, '1');
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('expiry alone does not clear position without a successful snapshot',
          () async {
        push('2');
        elapsed = const Duration(minutes: 1);
        await expectLater(
          guard.refresh(
            fetch: () async => throw StateError('mock HTTP failure'),
            isActive: () => true,
            apply: notifier.updateAllPositionList,
          ),
          throwsStateError,
        );
        expect(notifier.state.allPositionList.single.positionSize, '2');
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('invalid HTTP payload cannot expire override or clear current state',
          () async {
        push('2');
        elapsed = const Duration(seconds: 20);
        await expectLater(
          guard.refresh(
            fetch: () async => parseFuturesPositionSnapshot([null]),
            isActive: () => true,
            apply: notifier.updateAllPositionList,
          ),
          throwsFormatException,
        );
        expect(notifier.state.allPositionList.single.positionSize, '2');
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('HTTP started before expiry cannot discard WS on a slow response',
          () async {
        push('2');
        elapsed = const Duration(seconds: 19);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
          fetch: () => response.future,
          isActive: () => true,
          apply: notifier.updateAllPositionList,
        );
        elapsed = const Duration(seconds: 50);
        response.complete([]);
        await pending;
        expect(notifier.state.allPositionList.single.positionSize, '2');
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('new WS during expired-cache HTTP request remains protected',
          () async {
        push('2');
        elapsed = const Duration(seconds: 20);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
          fetch: () => response.future,
          isActive: () => true,
          apply: notifier.updateAllPositionList,
        );
        elapsed = const Duration(seconds: 21);
        push('3');
        elapsed = const Duration(seconds: 50);
        response.complete([]);
        await pending;
        expect(notifier.state.allPositionList.single.positionSize, '3');
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('each new positive WS renews its own protection window', () async {
        push('2');
        elapsed = const Duration(seconds: 19);
        push('3');
        elapsed = const Duration(seconds: 20);
        await refresh([]);
        expect(notifier.state.allPositionList.single.positionSize, '3');
        elapsed = const Duration(seconds: 39);
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('zero WS keeps close protection beyond positive TTL', () async {
        push('2');
        elapsed = const Duration(seconds: 19);
        push('0');
        elapsed = const Duration(minutes: 1);
        await refresh([_position('2')]);
        expect(notifier.state.allPositionList, isEmpty);
        await refresh([]);
        await refresh([_position('3')]);
        expect(notifier.state.allPositionList.single.positionSize, '3');
      });

      test('main and welfare pockets expire independently', () async {
        guard.updateFromWebsocket(_position('2'));
        elapsed = const Duration(seconds: 15);
        guard.updateFromWebsocket(_position('5', welfare: true));
        elapsed = const Duration(seconds: 20);
        await refresh([]);
        expect(notifier.state.allPositionList.single.welfareAccount, isTrue);
        expect(notifier.state.allPositionList.single.positionSize, '5');
        elapsed = const Duration(seconds: 35);
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });

      test('account clear rejects an in-flight expiry result', () async {
        push('2');
        elapsed = const Duration(seconds: 20);
        final response = Completer<List<MSXFuturesPositionModel>>();
        var applied = false;
        final pending = guard.refresh(
          fetch: () => response.future,
          isActive: () => true,
          apply: (_) => applied = true,
        );
        guard.invalidate();
        response.complete([]);
        await pending;
        expect(applied, isFalse);
        await refresh([]);
        expect(notifier.state.allPositionList, isEmpty);
      });
    });
  }
}
