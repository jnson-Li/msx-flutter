import 'package:flutter_test/flutter_test.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';

void main() {
  test('下单数量小数不能静默截断', () {
    expect(() => formatFuturesOrderQuantity(Decimal.parse('1.75')), throwsFormatException);
  });

  test('小于一张的正数不能自动补足', () {
    expect(() => formatFuturesOrderQuantity(Decimal.parse('0.25')), throwsFormatException);
  });

  test('零或负数不能序列化提交', () {
    expect(() => formatFuturesOrderQuantity(Decimal.zero), throwsFormatException);
    expect(() => formatFuturesOrderQuantity(Decimal.parse('-1.2')), throwsFormatException);
  });
}
