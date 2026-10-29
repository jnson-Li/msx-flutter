import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/entity/index.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_displayed_bars.dart';

KLineEntity _bar(double close) {
  return KLineEntity.fromCustom(
    open: close,
    close: close,
    time: 1,
    high: close,
    low: close,
    vol: 1,
    amount: 1,
  );
}

void main() {
  test(
      'switching basis on a following market drops bars and retires in-flight work',
      () {
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.rwaFutures,
    ]) {
      final displayed = MSXKlineDisplayedBars()..bars = [_bar(100)];
      final inFlight = displayed.capture();

      final dropped = displayed.invalidateForBasisSwitch(
        marketType: market,
        hasActiveInterval: true,
      );
      final fresh = displayed.capture();
      displayed.bars = [_bar(230)];

      expect(dropped, isTrue, reason: market.name);
      expect(displayed.accepts(inFlight), isFalse, reason: market.name);
      expect(displayed.accepts(fresh), isTrue, reason: market.name);
      expect(displayed.bars?.single.close, 230, reason: market.name);
    }
  });

  test('markets whose chart stays on latest keep the cached bars', () {
    for (final market in [
      MSXKlineMarketType.spot,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.deUType,
      MSXKlineMarketType.deCType,
      MSXKlineMarketType.forceType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
      MSXKlineMarketType.margin,
      MSXKlineMarketType.stock,
      MSXKlineMarketType.onChainType,
    ]) {
      final displayed = MSXKlineDisplayedBars()..bars = [_bar(100)];
      final inFlight = displayed.capture();

      final dropped = displayed.invalidateForBasisSwitch(
        marketType: market,
        hasActiveInterval: true,
      );

      expect(dropped, isFalse, reason: market.name);
      expect(displayed.bars?.single.close, 100, reason: market.name);
      expect(displayed.accepts(inFlight), isTrue, reason: market.name);
    }
  });

  test('a following market without an active interval does not drop bars', () {
    final displayed = MSXKlineDisplayedBars()..bars = [_bar(100)];
    final inFlight = displayed.capture();

    final dropped = displayed.invalidateForBasisSwitch(
      marketType: MSXKlineMarketType.uType,
      hasActiveInterval: false,
    );

    expect(dropped, isFalse);
    expect(displayed.bars?.single.close, 100);
    expect(displayed.accepts(inFlight), isTrue);
  });
}
