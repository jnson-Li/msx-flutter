import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_math.dart';

void main() {
  MSXFuturesStopPLMath math(MSXStopPLType type, bool isUBased,
          {String price = '100',
          String count = '1000',
          String face = '0.001',
          String leverage = '20'}) =>
      MSXFuturesStopPLMath(
          type: type,
          isUBased: isUBased,
          isLong: true,
          orderPrice: price.decimal,
          zhang: count.decimal,
          par: face.decimal,
          lever: leverage.decimal);

  // 缺失字符串在表单边界转为零；计算层必须保留未知，不能伪装成 -100% 或真实零价。
  for (final isUBased in [true, false]) {
    for (final type in MSXStopPLType.values) {
      test('missing/invalid reference price stays unknown $isUBased $type', () {
        for (final price in ['', 'bad', '0', '-1']) {
          final calculator = math(type, isUBased, price: price);
          expect(calculator.mathTypeValue(triggerPrice: 350.decimal), isNull);
          expect(calculator.mathTriggerPrice(typeValue: 58.decimal), isNull);
        }
      });
    }
    for (final type in [MSXStopPLType.pnl, MSXStopPLType.yield]) {
      test('missing quantity/face stays unknown $isUBased $type', () {
        for (final calculator in [
          math(type, isUBased, count: '0'),
          math(type, isUBased, face: '0'),
        ]) {
          expect(calculator.mathTypeValue(triggerPrice: 110.decimal), isNull);
          expect(calculator.mathTriggerPrice(typeValue: 10.decimal), isNull);
        }
      });
    }
    test('missing leverage stays unknown for ROI $isUBased', () {
      final calculator = math(MSXStopPLType.yield, isUBased, leverage: '0');
      expect(calculator.mathTypeValue(triggerPrice: 110.decimal), isNull);
      expect(calculator.mathTriggerPrice(typeValue: 10.decimal), isNull);
    });
    test('real zero profit remains valid $isUBased', () {
      final calculator = math(MSXStopPLType.pnl, isUBased);
      expect(calculator.mathTypeValue(triggerPrice: 100.decimal), Decimal.zero);
      expect(calculator.mathTriggerPrice(typeValue: Decimal.zero), 100.decimal);
    });
  }
  test('inverse trigger with zero derived denominator is unknown', () {
    final calculator = math(MSXStopPLType.pnl, false);
    expect(calculator.mathTriggerPrice(typeValue: '0.01'.decimal), isNull);
  });
}
