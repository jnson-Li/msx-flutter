import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

void main() {
  Map<String, dynamic> row(String size, Object? time) => {
        'symbol': 'BTCUSDT',
        'positionSide': 'LONG',
        'positionSize': size,
        'updatedTime': time,
      };
  MSXFuturesPositionModel position(String size, Object? time) =>
      MSXFuturesPositionModel.fromMap(row(size, time));

  test('HTTP and WS parse numeric/string time and preserve it through copies',
      () {
    for (final value in [1700000000000, '1700000000000', 1700000000000.0]) {
      final http = parseFuturesPositionSnapshot([row('2', value)]).single;
      final ws = MSXFuturesPositionModel.fromPosition(
          MSXFuturesPosition.fromJson(row('2', value)));
      for (final model in [http, ws]) {
        expect(model.updatedTime, 1700000000000);
        expect(MSXFuturesPositionModel.fromMap(model.toMap()).updatedTime,
            1700000000000);
      }
    }
  });

  test(
      'invalid/missing time stays unknown and diagnostics never expose raw text',
      () {
    for (final value in [
      null,
      0,
      -1,
      '',
      'secret',
      '1.5',
      1.5,
      true,
      {},
      double.infinity
    ]) {
      expect(position('2', value).updatedTime, isNull);
      expect(MSXFuturesPosition.fromJson(row('2', value)).updatedTime, isNull);
      final metadata = MSXFuturesRefreshDiagnostics.positionUpdatedTimeMetadata(
          row('2', value));
      expect(metadata['hasUpdatedTime'], isTrue);
      expect(metadata['updatedTimeValid'], isFalse);
      expect(metadata['updatedTime'], isNull);
      expect(metadata.toString(), isNot(contains('secret')));
    }
    final metadata =
        MSXFuturesRefreshDiagnostics.positionUpdatedTimeMetadata({});
    expect(metadata['hasUpdatedTime'], isFalse);
    expect(metadata['updatedTimeValid'], isFalse);
    expect(
        MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata({
          'updatedTime': 100,
          'data': {'updatedTime': '200'},
        }),
        {'envelope.updatedTime': 100, 'data.updatedTime': '200'});
  });

  // 三市场的有效时间直接排序；缺时间时仅保护请求期间的 WS，不保留 TTL。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures
  ]) {
    group('$market updatedTime reconciliation', () {
      late MSXFuturesPositionSnapshotGuard guard;
      var visible = <MSXFuturesPositionModel>[];
      setUp(() {
        guard = MSXFuturesPositionSnapshotGuard();
        visible = [];
      });
      bool push(String size, Object? time) {
        final model = position(size, time);
        final accepted = guard.updateFromWebsocket(model);
        if (accepted) visible = size == '0' ? [] : [model];
        return accepted;
      }

      Future<void> refresh(List<MSXFuturesPositionModel> rows) => guard.refresh(
          fetch: () async => rows,
          isActive: () => true,
          apply: (rows) => visible = rows);
      test(
          'old/equal WS cannot resurrect zero; newer reopen and increase apply immediately',
          () async {
        push('0', 200);
        expect(push('2', 100), isFalse);
        expect(push('2', 200), isFalse);
        expect(visible, isEmpty);
        expect(push('3', 300), isTrue);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
            fetch: () => response.future,
            isActive: () => true,
            apply: (rows) => visible = rows);
        expect(push('5', 400), isTrue);
        expect(push('0', 200), isFalse);
        response.complete([position('2', 100)]);
        await pending;
        expect(visible.single.positionSize, '5');
      });
      test(
          'newer HTTP corrects current WS; older in-flight HTTP cannot overwrite new WS',
          () async {
        push('2', 100);
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
            fetch: () => response.future,
            isActive: () => true,
            apply: (rows) => visible = rows);
        push('5', 200);
        response.complete([position('2', 100)]);
        await pending;
        expect(visible.single.positionSize, '5');
        await refresh([position('5', 200)]);
        expect(push('0', 150), isFalse);
      });
      test('newer HTTP zero closes and newer HTTP positive reopens without WS',
          () async {
        push('2', 100);
        await refresh([position('0', 200)]);
        expect(visible, isEmpty);
        await refresh([position('3', 300)]);
        expect(visible.single.positionSize, '3');
        final response = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
            fetch: () => response.future,
            isActive: () => true,
            apply: (rows) => visible = rows);
        push('5', 400);
        response.complete([position('0', 200)]);
        await pending;
        expect(visible.single.positionSize, '5');
      });
      test('equal-time post-request HTTP reflects actual close and reopen',
          () async {
        push('2', 100);
        expect(push('5', 100), isFalse);
        await refresh([position('0', 100)]);
        expect(visible, isEmpty);
        await refresh([]);
        expect(visible, isEmpty);
        await refresh([position('2', 100)]);
        expect(visible.single.positionSize, '2');
      });
      test('WS during slow HTTP wins against an older server timestamp',
          () async {
        push('2', 100);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
            fetch: () => old.future,
            isActive: () => true,
            apply: (rows) => visible = rows);
        push('5', 300);
        old.complete([position('0', 200)]);
        await pending;
        expect(visible.single.positionSize, '5');
      });
      test('unknown time adopts post-WS complete HTTP immediately', () async {
        push('2', 100);
        await refresh([position('5', null)]);
        expect(visible.single.positionSize, '5');
        push('0', null);
        expect(push('3', 300), isTrue);
        await refresh([position('3', 300)]);
        expect(visible.single.positionSize, '3');
      });
      test(
          'HTTP absence retains time watermark against old WS, not against correct equal HTTP',
          () async {
        push('2', 100);
        await refresh([]);
        expect(push('2', 100), isFalse);
        expect(push('2', 90), isFalse);
        await refresh([]);
        expect(visible, isEmpty);
        await refresh([position('2', 100)]);
        expect(visible.single.positionSize, '2');
      });
      test(
          'session invalidation clears watermarks and ignores previous in-flight response',
          () async {
        push('2', 300);
        final old = Completer<List<MSXFuturesPositionModel>>();
        final pending = guard.refresh(
            fetch: () => old.future,
            isActive: () => true,
            apply: (rows) => visible = rows);
        guard.invalidate();
        push('1', 10);
        old.complete([position('9', 400)]);
        await pending;
        expect(visible.single.positionSize, '1');
        await refresh([position('2', 20)]);
        expect(visible.single.positionSize, '2');
      });
    });
  }

  test(
      'comparison diagnostics report time presence, outcome and safe decisions',
      () async {
    final previous = debugPrint;
    final lines = <String>[];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    parseFuturesPositionSnapshot([row('2', 'secret')]);
    parseFuturesPositionSnapshot([row('2', 100)]);
    final guard = MSXFuturesPositionSnapshotGuard();
    guard.updateFromWebsocket(position('2', 100));
    guard.updateFromWebsocket(position('0', 90));
    guard.updateFromWebsocket(position('3', 100));
    await guard.refresh(
        fetch: () async => [position('5', 200)],
        isActive: () => true,
        apply: (_) {});
    if (MSXFuturesRefreshDiagnostics.enabled) {
      expect(
          lines.any((line) =>
              line.contains('hasUpdatedTime=true') &&
              line.contains('updatedTimeValid=false')),
          isTrue);
      expect(
          lines.any((line) => line.contains('updatedTimeValid=true')), isTrue);
      expect(lines.join(), isNot(contains('secret')));
      for (final outcome in ['unknown', 'older', 'equal', 'newer']) {
        expect(
            lines.any((line) => line.contains('comparison=$outcome')), isTrue);
      }
      expect(
          lines.any((line) =>
              line.contains('source=http') &&
              line.contains('decision=use-incoming')),
          isTrue);
      expect(
          lines.any((line) =>
              line.contains('incomingUpdatedTime=90') &&
              line.contains('currentUpdatedTime=100') &&
              line.contains('decision=keep-current')),
          isTrue);
    }
  });
}
