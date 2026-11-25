import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';

void main() {
  // 两种分隔符配置必须还原为相同协议金额，非法分组不应静默改变数值。
  test('本地化输入保留小数含义，协议整数与千分位均不丢精度', () {
    expect(
        msxMoneyInputDecimal('1.234,000000000000000001',
                decimalSeparator: ',', groupingSeparator: '.')
            .toString(),
        '1234.000000000000000001');
    expect(msxMoneyInputDecimal('1,234.000000000000000001').toString(),
        '1234.000000000000000001');
    expect(
        msxMoneyInputDecimal('0,58',
                decimalSeparator: ',', groupingSeparator: '.')
            .toString(),
        '0.58');
    expect(msxMoneyInputDecimal('1,2'), isNull);
    expect(
        msxMoneyInputDecimal('1.23,45',
            decimalSeparator: ',', groupingSeparator: '.'),
        isNull);
    expect(msxMoneyInputDecimal('Infinity'), isNull);
  });

  // 上限比较覆盖 double 无法区分的相邻金额和一个最小单位。
  test('输入上限拒绝超出余额最后一位，支持大额与极小数', () {
    final formatter =
        MSXMaxValueTextInputFormatter('9007199254740993.000000000000000001');
    const previous = TextEditingValue(text: '1');
    const exact = TextEditingValue(text: '9007199254740993.000000000000000001');
    const exceeds =
        TextEditingValue(text: '9007199254740993.000000000000000002');
    expect(formatter.formatEditUpdate(previous, exact), exact);
    expect(formatter.formatEditUpdate(previous, exceeds), previous);
    final tiny = MSXMaxValueTextInputFormatter('0.000000000000000001');
    expect(
        tiny
            .formatEditUpdate(const TextEditingValue(),
                const TextEditingValue(text: '0.000000000000000002'))
            .text,
        '');
  });

  // 格式化器接收显示输入，但最大余额始终是协议十进制字符串。
  test('输入上限使用本地化输入和协议余额，不混淆分隔符', () {
    final formatter = MSXMaxValueTextInputFormatter('1.234',
        decimalSeparator: ',', groupingSeparator: '.');
    const previous = TextEditingValue(text: '1');
    const exact = TextEditingValue(text: '1,234');
    const exceeds = TextEditingValue(text: '1,235');
    expect(formatter.formatEditUpdate(previous, exact), exact);
    expect(formatter.formatEditUpdate(previous, exceeds), previous);
    expect(
        formatter.formatEditUpdate(
            previous, const TextEditingValue(text: 'invalid')),
        previous);
    expect(formatter.formatEditUpdate(previous, const TextEditingValue()).text,
        isEmpty);
  });

  // 未知额度不能允许新增金额，但清空操作不会增加风险，不应锁住已有输入。
  test('无效上限仍允许清空，继续阻止填写新金额', () {
    const previous = TextEditingValue(text: '1.23');
    const empty = TextEditingValue();
    for (final limit in ['', '--', 'NaN', '-1']) {
      final formatter = MSXMaxValueTextInputFormatter(limit);
      expect(formatter.formatEditUpdate(previous, empty), empty);
      expect(
          formatter.formatEditUpdate(empty, const TextEditingValue(text: '1')),
          empty);
      expect(
          formatter.formatEditUpdate(
              previous, const TextEditingValue(text: '2')),
          previous);
    }
  });
}
