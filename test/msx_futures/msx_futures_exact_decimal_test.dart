import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';

void main() {
  // 公共兼容入口零除仍返回零；需要区分未知值的计算边界显式选择严格入口。
  test('divideExact 保留零除返回零的公共契约', () {
    expect(Decimal.parse('123.58').divideExact(Decimal.zero), Decimal.zero);
    expect(Decimal.zero.divideExact(Decimal.zero), Decimal.zero);
  });

  test('严格入口显式抛出零除异常', () {
    expect(() => Decimal.one.divideExactOrThrow(Decimal.zero),
        throwsA(isA<MSXFuturesZeroDivisorException>()));
  });

  for (final values in [
    ['0.58', '0.01', '58'],
    ['0.000000000000000001', '0.001', '0.000000000000001'],
    ['123456789012345678901234567890', '10', '12345678901234567890123456789'],
    ['0', '0.58', '0'],
    ['-0.58', '0.01', '-58'],
    ['1', '3', '0.33333333333333333333333333333333'],
  ]) {
    test('两种入口保留相同十进制精度 $values', () {
      final value = Decimal.parse(values[0]);
      final divisor = Decimal.parse(values[1]);
      final expected = Decimal.parse(values[2]);
      expect(value.divideExact(divisor), expected);
      expect(value.divideExactOrThrow(divisor), expected);
    });
  }
}
