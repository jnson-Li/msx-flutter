import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_order_input_validation.dart';

void main() {
  // 四类改单共用同一正数边界，不允许清空、零值或未完成的数字进入提交链路。
  test('rejects empty, zero and invalid inputs', () {
    for (final input in ['', ' ', '0', '0.00', '-0', '-1', '.', 'invalid']) {
      expect(msxHasInvalidOrderInput(input), isTrue, reason: input);
    }
  });

  test('retains tiny positive prices and large quantities without rounding',
      () {
    for (final input in [
      '0.000000000000000001',
      '1',
      '341.42',
      '9007199254740993'
    ]) {
      expect(msxHasInvalidOrderInput(input), isFalse, reason: input);
    }
  });
}
