import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_mark_risk.dart';

Decimal d(String s) => Decimal.parse(s);
MSXMarkRiskPosition risk({
  String symbol = 'BTCUSDT',
  bool linear = true,
  bool long = true,
  String quantity = '10',
  String entry = '100',
  String mark = '100',
  List<MSXMarkRiskTier>? tiers,
}) =>
    MSXMarkRiskPosition(
      symbol: symbol,
      isLinear: linear,
      isLong: long,
      quantity: d(quantity),
      entry: d(entry),
      mark: d(mark),
      tiers: tiers ?? [MSXMarkRiskTier(d('1000000'), d('0.005'))],
    );
String? liquidation(List<MSXMarkRiskPosition> positions, String balance) =>
    MSXFuturesMarkRisk.liquidation(
            positions: positions, symbol: 'BTCUSDT', balance: d(balance))
        ?.format(8);

void main() {
  // 预期值来自权益=维持保证金的独立手算；同时验证根的两侧确实跨越风险边界。
  test('linear long and short use liquidation mark, not entry or current mark',
      () {
    expect(liquidation([risk()], '100'), '90.45226131');
    expect(liquidation([risk(mark: '120')], '100'), '90.45226131');
    expect(liquidation([risk(long: false)], '100'), '109.45273631');
    for (final isLong in [true, false]) {
      final p = risk(long: isLong);
      final result = MSXFuturesMarkRisk.liquidation(
          positions: [p], symbol: p.symbol, balance: d('100'))!;
      expect(d('100').toRational() + p.pnl(result.price),
          p.maintenance(result.price));
      final safe = result.price + d(isLong ? '0.01' : '-0.01').toRational();
      final unsafe = result.price + d(isLong ? '-0.01' : '0.01').toRational();
      expect(d('100').toRational() + p.pnl(safe) > p.maintenance(safe), isTrue);
      expect(d('100').toRational() + p.pnl(unsafe) < p.maintenance(unsafe),
          isTrue);
    }
  });

  test('inverse long and short solve reciprocal price with coin collateral',
      () {
    expect(liquidation([risk(linear: false, quantity: '1000')], '1'),
        '91.36363637');
    expect(
        liquidation([risk(linear: false, long: false, quantity: '1000')], '1'),
        '110.55555555');
  });

  test('maintenance follows current mark for linear and inverse contracts', () {
    final linear = risk(mark: '120');
    final inverse = risk(linear: false, quantity: '1000', mark: '125');
    expect(
        MSXFuturesMarkRisk.decimalText(linear.maintenance(linear.mark)), '6');
    expect(MSXFuturesMarkRisk.decimalText(inverse.maintenance(inverse.mark)),
        '0.04');
  });

  test('tier is reselected at liquidation and highest tier never falls to zero',
      () {
    final tiers = [
      MSXMarkRiskTier(d('950'), d('0.005')),
      MSXMarkRiskTier(d('2000'), d('0.01'))
    ];
    final p = risk(tiers: tiers);
    expect(MSXFuturesMarkRisk.decimalText(p.rate(p.mark)), '0.01');
    expect(liquidation([p], '100'), '90.45226131');
    final oversized = risk(mark: '300', tiers: tiers);
    expect(
        MSXFuturesMarkRisk.decimalText(oversized.maintenance(oversized.mark)),
        '30');
  });

  test('tier discontinuity itself can be the liquidation boundary', () {
    final p = risk(long: false, tiers: [
      MSXMarkRiskTier(d('1050'), d('0.005')),
      MSXMarkRiskTier(d('2000'), d('0.1')),
    ]);
    expect(liquidation([p], '100'), '105.00000000');
    final inverse = risk(linear: false, quantity: '1000', tiers: [
      MSXMarkRiskTier(d('10.5'), d('0.005')),
      MSXMarkRiskTier(d('20'), d('0.1')),
    ]);
    expect(liquidation([inverse], '1'), '95.23809524');
  });

  test('root at excluded lower tier boundary is not a liquidation', () {
    final p = risk(mark: '110', tiers: [
      MSXMarkRiskTier(d('1000'), d('0')),
      MSXMarkRiskTier(d('2000'), d('0.1')),
    ]);
    expect(liquidation([p], '100'), '90.00000000');
  });

  test('cross includes other mark PnL and maintenance exactly once', () {
    final other =
        risk(symbol: 'ETHUSDT', quantity: '2', entry: '50', mark: '60');
    // 可抵扣权益=100+20-0.6=119.4，目标强平价=(1000-119.4)/9.95。
    expect(liquidation([risk(), other], '100'), '88.50251257');
    expect(liquidation([risk(), risk(quantity: '5', long: false)], '100'),
        '81.21827412');
  });

  test('fully hedged positions still carry maintenance risk', () {
    expect(liquidation([risk(), risk(long: false)], '100'), '1000.00000000');
    expect(
        liquidation([
          risk(linear: false, quantity: '1000'),
          risk(linear: false, quantity: '1000', long: false)
        ], '1'),
        '10.00000000');
  });

  test('multiple fills preserve quantity-weighted cost', () {
    final positions = [
      risk(quantity: '1', entry: '100'),
      risk(quantity: '3', entry: '200')
    ];
    expect(liquidation(positions, '100'), '150.75376885');
  });

  test(
      'no positive boundary, invalid inputs and missing data return unavailable',
      () {
    expect(liquidation([risk()], '1000'), isNull);
    for (final p in [
      risk(quantity: '0'),
      risk(entry: '0'),
      risk(mark: '0'),
      risk(tiers: []),
      risk(tiers: [MSXMarkRiskTier(d('1000'), d('1'))]),
      risk(tiers: [MSXMarkRiskTier(d('1000'), d('-0.1'))])
    ]) {
      expect(liquidation([p], '100'), isNull);
    }
    expect(liquidation([], '100'), isNull);
  });

  test(
      'additional collateral moves liquidation farther away and exact ticks stay exact',
      () {
    expect(liquidation([risk()], '200'), '80.40201006');
    final p = risk(tiers: [MSXMarkRiskTier(d('100000'), d('0'))]);
    expect(liquidation([p], '100'), '90.00000000');
    final tiny = risk(
        quantity: '0.00000001', entry: '100000000000', mark: '100000000000');
    expect(liquidation([tiny], '100'), '90452261306.53266332');
  });
}
