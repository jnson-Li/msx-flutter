import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_math_ubased.dart';

// 使用模拟器实际配置形态：面值为 1、数量精度为 0，但最小数量允许小数。
// 杠杆和风险上限注入测试，隔离全局持仓状态及外部服务。
class FractionalMaxMath extends MSXUsdtBasedMath {
  FractionalMaxMath(
      {String balance = '267.9',
      double par = 1,
      double minimum = 0.00000001,
      this.riskLimit})
      : super(
          coinType: MSXKlineMarketType.uType,
          symbolM: MSXFuturesSymbolModel.fromMap({
            'symbol': 'btc_usdt',
            'contractSize': par,
            'minQty': minimum,
            'quantityPrecision': 0,
            'underlyingType': 'U_BASED',
          }),
          price: Decimal.parse('80000'),
          zhang: Decimal.zero,
          inputCount: Decimal.zero,
          par: par.decimal,
          takerFee: Decimal.parse('0.0005'),
          balance: Decimal.parse(balance),
        );
  final Decimal? riskLimit;
  @override
  Decimal get longLever => Decimal.fromInt(20);
  @override
  Decimal get shortLever => Decimal.fromInt(20);
  @override
  Decimal longRiskMaxValue() => riskLimit ?? Decimal.fromInt(10000);
  @override
  Decimal shortRiskMaxValue() => riskLimit ?? Decimal.fromInt(10000);
  // 公式诊断也读取持仓和档位，测试应完整注入上下文，避免依赖全局 WidgetRef。
  @override
  MSXFuturesPositionModel get longPosition => MSXFuturesPositionModel.fromMap({});
  @override
  MSXFuturesPositionModel get shortPosition => MSXFuturesPositionModel.fromMap({});
  @override
  Decimal? get longLeverMaxNominal => null;
  @override
  Decimal? get shortLeverMaxNominal => null;
}

void main() {
  test('267.9 USDT at 20x retains sub-one BTC Max on both sides', () {
    final math = FractionalMaxMath();
    // 原来的整张入口可复现归零；Max 必须走保留小数的展示入口。
    expect(math.openLongAmounts(), Decimal.zero);
    expect(math.openShortAmounts(), Decimal.zero);
    for (final value in [
      math.openLongDisplayAmounts(),
      math.openShortDisplayAmounts()
    ]) {
      expect(value.toString(), '0.06631188');
      final shown = MSXUnitConverter.getShowDecimalAmounts(
        unitType: MSXUnitType.amount,
        isUBased: true,
        zhang: value,
        par: '1',
        price: '80000',
        lever: 20,
      );
      expect(shown, '0.06631188');
      final digits = MSXUnitConverter.maxDisplayPrecision(
        unitType: MSXUnitType.amount,
        symbol: math.symbolM,
        unitPrecision: 0,
      );
      expect(digits, 8);
      expect(
          shown.toDecimalString(
              scale: digits,
              minDigits: digits,
              mDecimalSeparator: '.',
              mGroupingSeparator: ','),
          '0.06631188');
      expect(value * Decimal.parse('80000') * Decimal.parse('0.0505'),
          lessThanOrEqualTo(Decimal.parse('267.9')));
    }
  });

  test('zero balance, minimum quantity and risk ceiling remain effective', () {
    expect(
        FractionalMaxMath(balance: '0').openLongDisplayAmounts(), Decimal.zero);
    expect(FractionalMaxMath(balance: '0.000001').openShortDisplayAmounts(),
        Decimal.zero);
    expect(
        FractionalMaxMath(minimum: 0.1).openLongDisplayAmounts(), Decimal.zero);
    final capped = FractionalMaxMath(riskLimit: Decimal.parse('0.0123456789'));
    expect(capped.openLongDisplayAmounts().toString(), '0.01234567');
    expect(capped.openShortDisplayAmounts().toString(), '0.01234567');
  });

  test('legacy integer contracts and decimal unit conversion retain behavior',
      () {
    final legacy = FractionalMaxMath(par: 0.001, minimum: 1);
    expect(legacy.openLongDisplayAmounts(), legacy.openLongAmounts());
    expect(legacy.openShortDisplayAmounts(), legacy.openShortAmounts());
    for (final isUBased in [true, false]) {
      for (final unit in MSXUnitType.values) {
        expect(
            MSXUnitConverter.getShowDecimalAmounts(
              unitType: unit,
              isUBased: isUBased,
              zhang: Decimal.fromInt(17),
              par: '0.001',
              price: '80000',
              lever: 20,
            ),
            MSXUnitConverter.getShowAmounts(
              unitType: unit,
              isUBased: isUBased,
              zhang: BigInt.from(17),
              par: '0.001',
              price: '80000',
              lever: 20,
            ));
      }
    }
  });
}
