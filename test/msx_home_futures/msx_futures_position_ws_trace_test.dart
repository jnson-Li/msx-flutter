import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

void main() {
  Map<String, dynamic> row(String size, [int? time]) => {
        'symbol': 'btc_usdt',
        'positionSide': 'LONG',
        'positionSize': size,
        'welfareAccount': false,
        if (time != null) 'updatedTime': time,
      };

  test(
      'entry metadata distinguishes missing-time zero from nonzero and invalid size',
      () {
    // 缺时间的零仓位必须能在入口直接识别，不能把缺失或非法数量误记为零。
    final zero = row('0');
    expect({
      ...MSXFuturesRefreshDiagnostics.positionIdentityMetadata(zero),
      ...MSXFuturesRefreshDiagnostics.positionUpdatedTimeMetadata(zero),
    }, {
      'symbol': 'btc_usdt',
      'positionSide': 'LONG',
      'positionSize': '0',
      'isZeroPosition': true,
      'welfareAccount': false,
      'hasUpdatedTime': false,
      'updatedTimeType': 'Null',
      'updatedTimeValid': false,
      'updatedTime': null,
    });
    expect(
        MSXFuturesRefreshDiagnostics.positionIdentityMetadata(
            row('2'))['isZeroPosition'],
        isFalse);
    for (final invalid in [
      {},
      row('secret'),
      {
        'positionSize': {'token': 'secret'}
      }
    ]) {
      final metadata =
          MSXFuturesRefreshDiagnostics.positionIdentityMetadata(invalid);
      expect(metadata['positionSize'], isNull);
      expect(metadata['isZeroPosition'], isNull);
      expect(metadata.toString(), isNot(contains('secret')));
    }
  });

  test(
      'local WS trace survives model conversion but never enters protocol maps',
      () {
    final ws = MSXFuturesPosition.fromJson(row('2', 100))
      ..diagnosticWsTraceId = 'position-ws-local';
    final position = MSXFuturesPositionModel.fromPosition(ws);
    expect(position.diagnosticWsTraceId, 'position-ws-local');
    expect(position.updatedTime, 100);
    for (final map in [ws.toMap(), position.toMap()]) {
      expect(map.toString(), isNot(contains('position-ws-local')));
      expect(map.containsKey('diagnosticWsTraceId'), isFalse);
    }
  });

  test(
      'same WS trace links comparison to close, rejected old message, immediate reopen decisions',
      () async {
    final previous = debugPrint;
    final lines = <String>[];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    final guard = MSXFuturesPositionSnapshotGuard();
    MSXFuturesPositionModel incoming(String trace, String size, int? time) =>
        MSXFuturesPositionModel.fromPosition(
          MSXFuturesPosition.fromJson(row(size, time))
            ..diagnosticWsTraceId = trace,
        );

    expect(guard.updateFromWebsocket(incoming('trace-open', '2', 100)), isTrue);
    expect(
        guard.updateFromWebsocket(incoming('trace-close', '0', 200)), isTrue);
    expect(guard.updateFromWebsocket(incoming('trace-old', '2', 100)), isFalse);
    final response = Completer<List<MSXFuturesPositionModel>>();
    final pending = guard.refresh(
        fetch: () => response.future,
        isActive: () => true,
        apply: (positions) => expect(positions.single.positionSize, '3'));
    expect(
        guard.updateFromWebsocket(incoming('trace-reopen', '3', 300)), isTrue);
    expect(
        guard.updateFromWebsocket(incoming('trace-equal', '3', 300)), isFalse);
    response.complete([MSXFuturesPositionModel.fromMap(row('2', 100))]);
    await pending;
    expect(
        guard.updateFromWebsocket(incoming('trace-no-time-close', '0', null)),
        isTrue);
    expect(guard.updateFromWebsocket(incoming('trace-pending', '3', null)),
        isTrue);

    if (MSXFuturesRefreshDiagnostics.enabled) {
      for (final event in [
        ['trace-close', 'apply', 'close'],
        ['trace-old', 'reject', 'older'],
        ['trace-reopen', 'apply', 'reopen'],
        ['trace-equal', 'reject', 'equal'],
        ['trace-no-time-close', 'apply', 'close'],
        ['trace-pending', 'apply', 'reopen'],
      ]) {
        final comparison = lines.singleWhere((line) =>
            line.contains('position.updated-time.compare') &&
            line.contains('wsTrace=${event[0]} '));
        expect(comparison, contains('source=websocket'));
        final decision = lines.singleWhere((line) =>
            line.contains('position.websocket.decision') &&
            line.contains('wsTrace=${event[0]} '));
        expect(decision, contains('decision=${event[1]}'));
        expect(decision, contains('reason=${event[2]}'));
        expect(decision, contains('symbol=btc_usdt positionSide=LONG'));
      }
      expect(
          lines.any((line) =>
              line.contains('source=http') &&
              line.contains('currentWsTrace=trace-reopen') &&
              line.contains('comparison=older')),
          isTrue);
      expect(
          lines.singleWhere((line) =>
              line.contains('position.websocket.decision') &&
              line.contains('wsTrace=trace-no-time-close ')),
          contains('isZeroPosition=true'));
    }
  });
}
