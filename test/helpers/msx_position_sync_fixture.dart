import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
export 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

// 测试只使用内存状态与可控 Future；覆盖各市场、双向和账户口袋，不连接外部服务。
class PositionSyncCase {
  const PositionSyncCase(this.market, this.side, this.welfare);
  final MSXKlineMarketType market;
  final String side;
  final bool welfare;
  @override
  String toString() => '$market $side welfare=$welfare';
}

Iterable<PositionSyncCase> positionSyncCases() sync* {
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final side in ['LONG', 'SHORT']) {
      for (final welfare in [false, true]) {
        yield PositionSyncCase(market, side, welfare);
      }
    }
  }
}

class PositionSyncFixture {
  PositionSyncFixture(this.scenario);
  final PositionSyncCase scenario;
  final guard = MSXFuturesPositionSnapshotGuard();
  List<MSXFuturesPositionModel> visible = [];

  MSXFuturesPositionModel position(String size,
          {Object? time, String? symbol, String? side, bool? welfare}) =>
      MSXFuturesPositionModel.fromMap({
        'symbol': symbol ??
            (scenario.market == MSXKlineMarketType.rwaFutures
                ? 'aapl_usdt'
                : 'btc_usdt'),
        'positionSide': side ?? scenario.side,
        'welfareAccount': welfare ?? scenario.welfare,
        'positionSize': size,
        'updatedTime': time,
      });

  bool push(String size, {Object? time}) {
    final model = position(size, time: time);
    final accepted = guard.updateFromWebsocket(model);
    if (accepted) {
      visible = model.positionSize.decimal > Decimal.zero ? [model] : [];
    }
    return accepted;
  }

  Future<void> refresh(List<MSXFuturesPositionModel> rows) =>
      refreshWith(Future.value(rows));
  Future<void> refreshWith(Future<List<MSXFuturesPositionModel>> response) =>
      guard.refresh(
        fetch: () => response,
        isActive: () => true,
        apply: (rows) => visible = rows,
      );
  String? get size => visible.isEmpty ? null : visible.single.positionSize;
}
