import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_margin_adjustment.dart';

void main() {
  test('滑杆在结算币精度边界不会少一个最小单位', () {
    final boundary = MSXFuturesMarginAdjustment(
      maximum: Decimal.parse('0.10'),
      precision: 2,
    );
    // 原实现计算出 0.06999999999999999，向下取位后错误回填 0.06。
    expect(boundary.amountAtPercent(70).toString(), '0.07');

    final adjustment = MSXFuturesMarginAdjustment(
      maximum: Decimal.parse('0.58'),
      precision: 2,
    );
    final amount = adjustment.amountAtPercent(50).toString();
    expect(amount, '0.29');
    expect(adjustment.validAmount(amount).toString(), '0.29');
    expect(
      adjustment
          .marginAfterAdjustment(
            input: amount,
            currentMargin: '2.01',
            isAdding: true,
          )
          .toString(),
      '2.3',
    );
    expect(
      adjustment
          .marginAfterAdjustment(
            input: amount,
            currentMargin: '2.01',
            isAdding: false,
          )
          .toString(),
      '1.72',
    );
  });

  test('上限与提交共享向下取位后的结算币精度', () {
    final adjustment = MSXFuturesMarginAdjustment(
      maximum: Decimal.parse('12.349'),
      precision: 2,
    );
    expect(adjustment.limit.toString(), '12.34');
    expect(adjustment.amountAtPercent(100), adjustment.limit);
    expect(adjustment.validAmount('12.34'), adjustment.limit);
    expect(adjustment.validAmount('12.35'), isNull);
    expect(adjustment.validAmount('12.341'), isNull);
  });

  test('极小额不进位，大额和币本位小数不丢失', () {
    final small = MSXFuturesMarginAdjustment(
      maximum: Decimal.parse('0.00000001'),
      precision: 8,
    );
    expect(small.amountAtPercent(99), Decimal.zero);
    expect(small.validAmount('0.00000001').toString(), '0.00000001');

    final large = MSXFuturesMarginAdjustment(
      maximum: Decimal.parse('9007199254740993.12345678'),
      precision: 8,
    );
    final amount = large.amountAtPercent(100).toString();
    expect(amount, '9007199254740993.12345678');
    expect(large.validAmount(amount).toString(), amount);
  });

  test('未知额度、零额与非法输入无法进入预览和提交', () {
    const unknown = MSXFuturesMarginAdjustment(maximum: null, precision: 2);
    expect(unknown.amountAtPercent(100), Decimal.zero);
    expect(unknown.validAmount('0.01'), isNull);

    final known = MSXFuturesMarginAdjustment(
      maximum: Decimal.one,
      precision: 2,
    );
    for (final input in ['', '0', '-0.01', 'NaN', 'Infinity', '0.001', '1,2']) {
      expect(known.validAmount(input), isNull, reason: input);
    }
    expect(
      known.marginAfterAdjustment(
        input: '1.01',
        currentMargin: '2',
        isAdding: true,
      ),
      isNull,
    );
  });
}
