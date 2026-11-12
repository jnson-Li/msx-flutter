import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_math/msx_spot_slider_math.dart';

void main() {
  String? amount(
          {String? balance = '1',
          String? price = '100',
          int percent = 100,
          bool buy = true,
          bool quote = false,
          int precision = 3,
          double? step}) =>
      MSXSpotSliderMath.amount(
          available: balance,
          price: price,
          percent: percent,
          isBuy: buy,
          quoteInput: quote,
          quantityScale: precision,
          quoteScale: 18,
          tickerSize: step);

  test('非十进制步进和数量精度取交集，向下对齐而非截断或加量', () {
    expect(amount(step: 0.003), '0.009');
    expect(amount(step: 0.0003), '0.009');
    expect(amount(step: 0.015, precision: 2, balance: '10'), '0.09');
    expect(amount(balance: '1', price: '3', precision: 18),
        '0.333333333333333333');
  });

  test('极小数和大额保持协议字符串精度，不经过 double', () {
    expect(
        amount(
            balance: '100000000000000000000.000000000000000001',
            buy: true,
            quote: true),
        '100000000000000000000.000000000000000001');
    expect(amount(balance: '0.000000000000000003', price: '1', precision: 18),
        '0.000000000000000003');
    expect(amount(balance: '0.58', percent: 50, quote: true), '0.29');
  });

  test('卖出成交额先对齐数量步进，不能把不足一步进的比例标成可卖金额', () {
    expect(amount(balance: '0.002', buy: false, quote: true, step: 0.003), '0');
    expect(
        amount(
            balance: '0.01', percent: 25, buy: false, quote: true, step: 0.003),
        '0');
    expect(
        amount(balance: '0.01', buy: false, quote: true, step: 0.003), '0.9');
  });

  for (final price in [null, '', 'bad', '0', '-1']) {
    test('需要价格的模式拒绝无效价格 $price，其他模式不依赖行情', () {
      expect(amount(price: price), isNull);
      expect(amount(price: price, buy: false, quote: true), isNull);
      expect(amount(price: price, buy: true, quote: true), '1');
      expect(amount(price: price, buy: false), '1');
    });
  }
  for (final balance in [null, '', 'bad', '-1']) {
    test('无效余额不伪造可买数量 $balance', () {
      expect(amount(balance: balance), isNull);
    });
  }
  test('零余额和零比例不产生正数，越界比例明确无效', () {
    expect(amount(balance: '0'), '0');
    expect(amount(percent: 0), '0');
    expect(amount(percent: -1), isNull);
    expect(amount(percent: 101), isNull);
    expect(amount(step: 0), '0.01');
  });
}
