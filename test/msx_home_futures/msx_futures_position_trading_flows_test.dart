import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_position_scope.dart';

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
  test('同名同方向普通和 RWA 持仓在 HTTP 与 WS 对账中各自保留', () async {
    final guard = MSXFuturesPositionSnapshotGuard();
    MSXFuturesPositionModel position(int assetType, String size) =>
        MSXFuturesPositionModel.fromMap({
          'symbol': 'shared_usdt',
          'positionSide': 'LONG',
          'positionSize': size,
          'assetType': assetType,
        });
    final response = Completer<List<MSXFuturesPositionModel>>();
    var displayed = <MSXFuturesPositionModel>[];
    final pending = guard.refresh(
      fetch: () => response.future,
      isActive: () => true,
      apply: (next) => displayed = next,
    );
    expect(guard.updateFromWebsocket(position(1, '5')), isTrue);
    response.complete([position(0, '2'), position(1, '1')]);
    await pending;
    expect({for (final row in displayed) row.assetType: row.positionSize},
        {0: '2', 1: '5'});
    expect(displayed.map(futuresPositionKey).toSet(), hasLength(2));
  });

  // 正常交易后的全量 HTTP 必须反映已提交状态；慢请求另行验证请求期间 WS 优先。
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
              http: ['3'],
              expected: '3'),
        ]) {
          test(
              '$market $side welfare=$welfare ${flow.name} is confirmed by post-WS complete HTTP',
              () async {
            final guard =
                MSXFuturesPositionSnapshotGuard();
            final notifier = MSXFuturesSateNotifier(market);
            addTearDown(notifier.dispose);
            for (final size in flow.pushes) {
              final pushed = position(size);
              if (guard.updateFromWebsocket(pushed)) {
                notifier.updateAllPositionList([pushed]);
              }
            }
            // 后发 HTTP 按后端完整、读新且不回退的契约确认真实交易结果。
            for (var round = 0; round < 3; round++) {
              await guard.refresh(
                fetch: () async => [position(flow.expected)],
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
            final guard =
                MSXFuturesPositionSnapshotGuard();
            final response = Completer<List<MSXFuturesPositionModel>>();
            var displayed = <MSXFuturesPositionModel>[];
            final pending = guard.refresh(
              fetch: () => response.future,
              isActive: () => true,
              apply: (positions) => displayed = positions,
            );
            for (final size in flow.pushes) {
              guard.updateFromWebsocket(position(size));
            }
            response.complete(flow.http.map(position).toList());
            await pending;
            expect(displayed.single.positionSize, flow.expected);
          });
        }
      }
    }
  }
}
