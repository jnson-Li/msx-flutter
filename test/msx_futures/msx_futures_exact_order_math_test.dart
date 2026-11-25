import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_math.dart';

void main() {
  test('数量比例 0.58 显示 58.00% 且不能少提交一张', () {
    final percent = MSXUnitConverter.amountPercent(
        amount: Decimal.parse('0.58'), maximum: Decimal.one);
    expect('${percent.scaleString(digits: 2)}%', '58.00%');
    final contracts = MSXUnitConverter.normalizeOrderZhang(
        value: (Decimal.fromInt(100) * percent / Decimal.fromInt(100))
            .toDecimal(scaleOnInfinitePrecision: 32),
        minimum: Decimal.one);
    expect(contracts, Decimal.fromInt(58));
    expect(
        MSXUnitConverter.getSliderZhang(
            maximum: Decimal.fromInt(100), percent: 58, minimum: Decimal.one),
        contracts);
  });

  test('数量比例处理极小数、大额、零和越界', () {
    for (final maximum in [
      Decimal.parse('0.00000000000000000001'),
      Decimal.parse('999999999999999999999999999999'),
    ]) {
      expect(
          MSXUnitConverter.amountPercent(
              amount: maximum * Decimal.parse('0.58'), maximum: maximum),
          Decimal.fromInt(58));
      expect(MSXUnitConverter.amountPercent(amount: -maximum, maximum: maximum),
          Decimal.zero);
      expect(
          MSXUnitConverter.amountPercent(
              amount: maximum * Decimal.fromInt(2), maximum: maximum),
          Decimal.fromInt(100));
    }
    expect(
        MSXUnitConverter.amountPercent(
            amount: Decimal.one, maximum: Decimal.zero),
        Decimal.zero);
  });

  test('止盈止损涨幅和数量占比使用相同的精确百分比规则', () {
    final math = MSXFuturesStopPLMath(
      type: MSXStopPLType.updown,
      isUBased: true,
      isLong: true,
      orderPrice: Decimal.fromInt(100),
      zhang: Decimal.one,
      par: Decimal.one,
      lever: Decimal.fromInt(20),
    );
    final percent = math.mathTypeValue(triggerPrice: Decimal.fromInt(158));
    expect('${percent!.scaleString(digits: 2)}%', '58.00%');
    expect(math.mathTriggerPrice(typeValue: percent), Decimal.fromInt(158));
    expect(math.mathTriggerPrice(typeValue: Decimal.fromInt(-100)), isNull);
  });

  test('止盈止损极小金额和大额触发价不丢失原始精度', () {
    for (final price in [
      Decimal.parse('0.00000000000000000001'),
      Decimal.parse('999999999999999999999999999999'),
    ]) {
      final math = MSXFuturesStopPLMath(
        type: MSXStopPLType.pnl,
        isUBased: true,
        isLong: true,
        orderPrice: price,
        zhang: Decimal.fromInt(1000),
        par: Decimal.parse('0.001'),
        lever: Decimal.fromInt(20),
      );
      final trigger = price + Decimal.parse('0.00000000000000000001');
      final pnl = math.mathTypeValue(triggerPrice: trigger);
      expect(pnl, Decimal.parse('0.00000000000000000001'));
      expect(math.mathTriggerPrice(typeValue: pnl!), trigger);
    }
  });

  for (final isUBased in [true, false]) {
    for (final isLong in [true, false]) {
      test('止盈止损盈亏及收益率往返 isUBased=$isUBased isLong=$isLong', () {
        for (final type in [MSXStopPLType.pnl, MSXStopPLType.yield]) {
          final math = MSXFuturesStopPLMath(
            type: type,
            isUBased: isUBased,
            isLong: isLong,
            orderPrice: Decimal.fromInt(100),
            zhang: Decimal.fromInt(1000),
            par: Decimal.parse('0.001'),
            lever: Decimal.fromInt(10),
          );
          final expected = type == MSXStopPLType.pnl
              ? (isUBased ? Decimal.fromInt(100) : Decimal.parse('0.005'))
              : Decimal.fromInt(isUBased ? 1000 : 500);
          final value = math.mathTypeValue(triggerPrice: Decimal.fromInt(200));
          expect(value, isLong ? expected : -expected);
          expect(
              math.mathTriggerPrice(typeValue: value!), Decimal.fromInt(200));
        }
      });
    }
  }
}
