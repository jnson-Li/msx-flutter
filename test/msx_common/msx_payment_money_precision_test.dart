import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('支付校验保留余额最后一位，拒绝超精度、非法值及超出限额', () {
    expect(
        msxMoneyCovers('9007199254740993.000000000000000001',
            '9007199254740993.000000000000000002'),
        isFalse);
    expect(msxMoneyCovers('0.3', '0.3'), isTrue);
    expect(msxMoneyCovers('invalid', '0'), isFalse);
    expect(msxMoneyCovers('1', '-1'), isFalse);
    expect(msxValidMoneyInput('0.000001', 6), isTrue);
    expect(msxValidMoneyInput('0.0000001', 6), isFalse);
    expect(msxValidMoneyInput('1,000.01', 2, maximum: '1000'), isFalse);
    expect(
        msxValidMoneyInput('1.000000000000000001', 18,
            minimum: '1.000000000000000002'),
        isFalse);
    for (final input in ['0', '-1', 'NaN', 'Infinity', '1e2', '1,2']) {
      expect(msxValidMoneyInput(input, 18), isFalse);
    }
  });

  test('充值预览精确计算手续费并限制本金，非法费率拒绝预览', () {
    final preview = msxRechargePreview(
        '9007199254740993.00000001', '9007199254740993.00000001', '0.01')!;
    expect(preview.fee.toString(), '90071992547409.9300000001');
    expect(preview.received.toString(), '8917127262193583.0700000099');
    expect(msxRechargePreview('0.3', '0.2', '0.58')!.fee.toString(), '0.116');
    expect(msxRechargePreview('0', '1', '0.01')!.received, Decimal.zero);
    expect(msxRechargePreview('1', '1', '-1'), isNull);
    expect(msxRechargePreview('1', '1', '1.01'), isNull);
    expect(msxRechargePreview('invalid', '1', '0.01'), isNull);
  });
}
