import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class _Flow {
  const _Flow(
      {required this.name,
      required this.pushes,
      required this.http,
      required this.expected});
  final String name;
  final List<String> pushes;
  final List<String> http;
  final String expected;
}

void main() {
  // 用实际张数和可控时序覆盖四类正常交易；滞后 HTTP 不能在 3.5 秒对账时回退 WS。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final side in ['LONG', 'SHORT']) {
      for (final welfare in [false, true]) {
        MSXFuturesPositionModel position(String size) =>
            MSXFuturesPositionModel.fromMap({
              'symbol': market == MSXKlineMarketType.rwaFutures
                  ? 'AAPLUSDT'
                  : 'BTCUSDT',
              'positionSide': side,
              'positionSize': size,
              'welfareAccount': welfare,
            });

        for (final flow in const [
          _Flow(name: 'open', pushes: ['2'], http: <String>[], expected: '2'),
          _Flow(
              name: 'increase', pushes: ['1', '5'], http: ['1'], expected: '5'),
          _Flow(
              name: 'partial close',
              pushes: ['5', '2'],
              http: ['5'],
              expected: '2'),
          _Flow(
              name: 'close then reopen',
              pushes: ['2', '0', '3'],
              http: <String>[],
              expected: '3'),
        ]) {
          test(
              '$market $side welfare=$welfare ${flow.name} survives delayed snapshot',
              () async {
            var elapsed = Duration.zero;
            final guard =
                MSXFuturesPositionSnapshotGuard(elapsed: () => elapsed);
            final notifier = MSXFuturesSateNotifier(market);
            addTearDown(notifier.dispose);
            for (final size in flow.pushes) {
              final pushed = position(size);
              guard.updateFromWebsocket(pushed);
              notifier.updateAllPositionList([pushed]);
            }
            // 第一次近期对账和第二次 3.5 秒对账均可能读到旧快照。
            for (final milliseconds in [350, 3500, 5000, 19999]) {
              elapsed = Duration(milliseconds: milliseconds);
              await guard.refresh(
                fetch: () async => flow.http.map(position).toList(),
                isActive: () => true,
                apply: notifier.updateAllPositionList,
              );
              expect(notifier.state.allPositionList.single.positionSize,
                  flow.expected);
            }
          });

          test(
              '$market $side welfare=$welfare ${flow.name} during slow HTTP stays protected',
              () async {
            var elapsed = Duration.zero;
            final guard =
                MSXFuturesPositionSnapshotGuard(elapsed: () => elapsed);
            final response = Completer<List<MSXFuturesPositionModel>>();
            var displayed = <MSXFuturesPositionModel>[];
            final pending = guard.refresh(
              fetch: () => response.future,
              isActive: () => true,
              apply: (positions) => displayed = positions,
            );
            elapsed = const Duration(seconds: 1);
            for (final size in flow.pushes) {
              guard.updateFromWebsocket(position(size));
            }
            elapsed = const Duration(minutes: 1);
            response.complete(flow.http.map(position).toList());
            await pending;
            expect(displayed.single.positionSize, flow.expected);
          });
        }
      }
    }
  }
}
