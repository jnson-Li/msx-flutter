import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import '../helpers/msx_position_sync_fixture.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

void main() {
  // 超前时间使用服务端矛盾与请求边界识别，不依赖本机日期或真实网络。
  for (final scenario in positionSyncCases()) {
    group('$scenario WS ahead-time recovery', () {
      late PositionSyncFixture f;
      setUp(() => f = PositionSyncFixture(scenario));
      test(
          'fresh HTTP zero supersedes pre-request future positive and prevents its replay',
          () async {
        f.push('5', time: 999999);
        await f.refresh([f.position('0', time: 200)]);
        expect(f.visible, isEmpty);
        expect(f.push('5', time: 999999), isFalse);
        expect(f.visible, isEmpty);
        expect(f.push('5', time: 300), isTrue);
        expect(f.size, '5');
      });
      test(
          'fresh HTTP positive restores future-zero hidden position; normal add close reopen work',
          () async {
        f.push('2', time: 100);
        f.push('0', time: 999999);
        await f.refresh([f.position('2', time: 200)]);
        expect(f.size, '2');
        expect(f.push('0', time: 999999), isFalse);
        expect(f.push('5', time: 300), isTrue);
        expect(f.size, '5');
        expect(f.push('0', time: 400), isTrue);
        expect(f.visible, isEmpty);
        expect(f.push('5', time: 500), isTrue);
        expect(f.size, '5');
      });
      test(
          'during-request future WS remains protected only until next fresh HTTP',
          () async {
        f.push('2', time: 100);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        f.push('9', time: 999999);
        old.complete([f.position('2', time: 100)]);
        await pending;
        expect(f.size, '9');
        await f.refresh([f.position('3', time: 200)]);
        expect(f.size, '3');
        expect(f.push('5', time: 300), isTrue);
      });
      test(
          'HTTP revalidates genuine during-request WS previously blocked by future watermark',
          () async {
        f.push('9', time: 999999);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        expect(f.push('5', time: 300), isFalse);
        expect(f.push('2', time: 100), isFalse);
        response.complete([f.position('2', time: 200)]);
        await pending;
        expect(f.size, '5');
        expect(f.push('9', time: 999999), isFalse);
        await f.refresh([f.position('5', time: 300)]);
        expect(f.size, '5');
      });
      test(
          'HTTP does not revalidate rejected WS older than trusted result or received before request',
          () async {
        f.push('9', time: 999999);
        expect(f.push('8', time: 800), isFalse);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        expect(f.push('1', time: 100), isFalse);
        response.complete([f.position('3', time: 200)]);
        await pending;
        expect(f.size, '3');
      });
      test(
          'genuine newer zero during recovery stays closed, and newer reopen is not lost',
          () async {
        f.push('9', time: 999999);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(response.future);
        f.push('0', time: 300);
        response.complete([f.position('2', time: 200)]);
        await pending;
        expect(f.visible, isEmpty);
        expect(f.push('5', time: 400), isTrue);
        expect(f.size, '5');
      });
      test(
          'failed HTTP does not rebase or invalidate WS; successful retry can recover',
          () async {
        f.push('9', time: 999999);
        await expectLater(
            f.refreshWith(Future.error(StateError('mock offline'))),
            throwsStateError);
        expect(f.size, '9');
        await f.refresh([f.position('3', time: 200)]);
        expect(f.size, '3');
      });
      test(
          'older concurrent HTTP cannot undo recovery, session reset clears invalid WS times',
          () async {
        f.push('9', time: 999999);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = f.refreshWith(old.future);
        await f.refresh([f.position('3', time: 200)]);
        old.complete([f.position('9', time: 999999)]);
        await pending;
        expect(f.size, '3');
        f.guard.invalidate();
        expect(f.push('2', time: 999999), isTrue);
        expect(f.size, '2');
      });
      test(
          'empty HTTP closes future state; later correct row rebases and reopens',
          () async {
        f.push('9', time: 999999);
        await f.refresh([]);
        expect(f.visible, isEmpty);
        await f.refresh([f.position('5', time: 200)]);
        expect(f.size, '5');
        expect(f.push('0', time: 300), isTrue);
        expect(f.push('5', time: 400), isTrue);
        expect(f.size, '5');
      });
    });
  }

  test(
      'time isolation is per pocket and does not block another position during HTTP',
      () async {
    final f = PositionSyncFixture(
        const PositionSyncCase(MSXKlineMarketType.uType, 'LONG', false));
    f.push('9', time: 999999);
    await f.refresh([
      f.position('0', time: 200),
      f.position('5', time: 100, welfare: true)
    ]);
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = f.refreshWith(response.future);
    expect(
        f.guard
            .updateFromWebsocket(f.position('5', time: 999999, welfare: true)),
        isTrue);
    expect(f.push('9', time: 999999), isFalse);
    response.complete([
      f.position('0', time: 200),
      f.position('5', time: 100, welfare: true)
    ]);
    await pending;
    expect(f.visible, hasLength(1));
    expect(f.visible.single.welfareAccount, isTrue);
    expect(f.visible.single.updatedTime, 999999);
  });

  test(
      'candidate captures receive-time state instead of later mutable model changes',
      () async {
    final f = PositionSyncFixture(
        const PositionSyncCase(MSXKlineMarketType.uType, 'LONG', false));
    f.push('9', time: 999999);
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = f.refreshWith(response.future);
    final candidate = f.position('5', time: 300);
    expect(f.guard.updateFromWebsocket(candidate), isFalse);
    candidate.positionSize = '9';
    candidate.updatedTime = 999999;
    response.complete([f.position('2', time: 200)]);
    await pending;
    expect(f.size, '5');
    expect(f.visible.single.updatedTime, 300);
  });

  test(
      'diagnostics link WS time correction, rejected replay and revalidated candidate',
      () async {
    final previous = debugPrint;
    final lines = <String>[];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    final f = PositionSyncFixture(
        const PositionSyncCase(MSXKlineMarketType.uType, 'LONG', false));
    final ahead = f.position('9', time: 999999)
      ..diagnosticWsTraceId = 'ahead-ws';
    f.guard.updateFromWebsocket(ahead);
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = f.refreshWith(response.future);
    final candidate = f.position('5', time: 300)
      ..diagnosticWsTraceId = 'normal-ws';
    f.guard.updateFromWebsocket(candidate);
    response.complete([f.position('2', time: 200)]);
    await pending;
    expect(f.size, '5');
    expect(f.guard.updateFromWebsocket(ahead), isFalse);
    if (MSXFuturesRefreshDiagnostics.enabled) {
      expect(
          lines.any((line) =>
              line.contains('position.http.time-ahead-corrected') &&
              line.contains('wsTrace=ahead-ws') &&
              line.contains('currentUpdatedTime=999999') &&
              line.contains('httpUpdatedTime=200')),
          isTrue);
      expect(
          lines.any((line) =>
              line.contains('position.websocket.revalidated-after-http') &&
              line.contains('wsTrace=normal-ws')),
          isTrue);
      expect(lines.any((line) => line.contains('reason=http-invalidated-time')),
          isTrue);
    }
  });
}
