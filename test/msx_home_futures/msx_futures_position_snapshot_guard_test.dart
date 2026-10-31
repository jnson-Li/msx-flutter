import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

MSXFuturesPositionModel position(String quantity,
        {String symbol = 'BTCUSDT', bool welfareAccount = false}) =>
    MSXFuturesPositionModel.fromMap({
      'symbol': symbol,
      'positionSide': 'LONG',
      'positionSize': quantity,
      'welfareAccount': welfareAccount,
    });

void main() {
  test('dated old WS cannot reopen closed state; later complete HTTP may reopen', () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    expect(guard.updateFromWebsocket(position('0')..updatedTime = 200), isTrue);
    expect(guard.updateFromWebsocket(position('2')..updatedTime = 100), isFalse);
    await guard.refresh(fetch: () async => [position('3')..updatedTime = 300],
      isActive: () => true, apply: (rows) => expect(rows.single.positionSize, '3'));
    guard.invalidate();
    expect(guard.updateFromWebsocket(position('2')..updatedTime = 100), isTrue);
  });

  // 用可控返回顺序验证 WS 较新状态不会被滞后的 HTTP 快照覆盖。
  for (final type in [MSXKlineMarketType.uType, MSXKlineMarketType.cType]) {
    for (final pushedQuantity in ['0', '0.25']) {
      test('$type HTTP snapshot preserves newer WS quantity $pushedQuantity',
          () async {
        final guard = MSXFuturesPositionSnapshotGuard();
        final notifier = MSXFuturesSateNotifier(type);
        addTearDown(notifier.dispose);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
          fetch: () => response.future,
          isActive: () => true,
          apply: notifier.updateAllPositionList,
        );
        final pushed = [position(pushedQuantity)];
        notifier.updateAllPositionList(pushed);
        for (final item in pushed) {
          guard.updateFromWebsocket(item);
        }
        response.complete([position('2')]);
        await pending;
        if (pushedQuantity == '0') {
          expect(notifier.state.allPositionList, isEmpty);
        } else {
          expect(notifier.state.allPositionList.single.positionSize,
              pushedQuantity);
        }

      });
    }
  }

  test('post-zero complete HTTP recovers real reopen without waiting or absence acknowledgement', () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    guard.updateFromWebsocket(position('0'));
    await guard.refresh(fetch: () async => [position('3')], isActive: () => true,
      apply: (rows) => expect(rows.single.positionSize, '3'));
  });

  test('main and welfare pockets on same symbol and side update independently',
      () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    var current = <MSXFuturesPositionModel>[];
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = guard.refresh(fetch: () => response.future,
      isActive: () => true, apply: (value) => current = value);
    guard.updateFromWebsocket(position('0'));
    response.complete([position('2'), position('5', welfareAccount: true)]);
    await pending;
    expect(current, hasLength(1));
    expect(current.single.welfareAccount, isTrue);
    expect(current.single.positionSize, '5');
  });

  test(
      'later full snapshot replaces all prior positions and empty snapshot clears',
      () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    var current = [position('1', symbol: 'WS_ONLY'), position('0')];
    await guard.refresh(
      fetch: () async => [position('2'), position('3', symbol: 'ETHUSDT')],
      isActive: () => true,
      apply: (value) => current = value,
    );
    expect({
      for (final p in current) p.symbol: p.positionSize
    }, {
      'BTCUSDT': '2',
      'ETHUSDT': '3',
    });
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = guard.refresh(
      fetch: () => response.future,
      isActive: () => true,
      apply: (value) => current = value,
    );
    current = [position('4', symbol: 'WS_NEW')];
    response.complete([]);
    await pending;
    expect(current, isEmpty);
  });

  test(
      'account clear rejects in-flight result even if the account logs in again',
      () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    final response = Completer<List<MSXFuturesPositionModel>>();
    var applied = false;
    final pending = guard.refresh(
      fetch: () => response.future,
      isActive: () => true,
      apply: (_) => applied = true,
    );
    guard.invalidate();
    response.complete([position('2')]);
    await pending;
    expect(applied, isFalse);
  });

  test('disposed page or changed account rejects HTTP result', () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    final response = Completer<List<MSXFuturesPositionModel>>();
    var active = true;
    var applied = false;
    final pending = guard.refresh(
      fetch: () => response.future,
      isActive: () => active,
      apply: (_) => applied = true,
    );
    active = false;
    response.complete([position('2')]);
    await pending;
    expect(applied, isFalse);
  });

  test('fetch failures propagate and do not prevent subsequent refresh',
      () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    var applied = false;
    await expectLater(
      guard.refresh(
        fetch: () async => throw StateError('mock request failure'),
        isActive: () => true,
        apply: (_) => applied = true,
      ),
      throwsStateError,
    );
    expect(applied, isFalse);
    await guard.refresh(
      fetch: () async => [],
      isActive: () => true,
      apply: (_) => applied = true,
    );
    expect(applied, isTrue);
  });
}
