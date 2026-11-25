import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

void main() {
  test('按精度计算最小单位不走浮点除法', () {
    expect(msxMinUnitByPrecision(0).toString(), '1');
    expect(msxMinUnitByPrecision(1).toString(), '0.1');
    expect(msxMinUnitByPrecision(8).toString(), '0.00000001');
    expect(msxMinUnitByPrecision(-1).toString(), '1');
  });

  // 字符串金额覆盖超出 double 整数精度的余额以及 18 位链上精度。
  test('主币预留 gas 时保留大额和极小数，Token 不扣减主币 gas', () {
    expect(
        msxMaximumWithdrawal(
                balance: '9007199254740993.000000000000000001',
                gasFee: '0.000000000000000001',
                isMainCoin: true)
            .toString(),
        '9007199254740993');
    expect(
        msxMaximumWithdrawal(balance: '0.3', gasFee: '0.1', isMainCoin: true)
            .toString(),
        '0.2');
    expect(
        msxMaximumWithdrawal(balance: '0.3', gasFee: '1', isMainCoin: false)
            .toString(),
        '0.3');
    expect(
        msxMaximumWithdrawal(balance: '0.3', gasFee: '1', isMainCoin: true)
            .toString(),
        '0');
    expect(msxMaximumWithdrawal(balance: '1', gasFee: '--', isMainCoin: true),
        isNull);
    expect(msxMaximumWithdrawal(balance: '-1', gasFee: '0', isMainCoin: false),
        isNull);
  });

  // 协议精度直接使用测试夹具，不再为公共金额测试引入已退役的钱包链配置。
  for (final chain in ['JU', 'ETH']) {
    test('$chain gas 与最小单位换算保留原始精度', () {
      expect(
          msxGasFeeDecimal(
              gasLimit: BigInt.from(21000),
              gasPrice: BigInt.from(1000000001),
              decimals: 18),
          '0.000021000000021');
      expect(msxMoneyToBaseUnits('1.000000000000000001', 18),
          BigInt.parse('1000000000000000001'));
    });
  }

  test('提交换算拒绝超精度、非法金额、无效 decimals 和溢出', () {
    expect(msxMoneyToBaseUnits('0.000001', 6), BigInt.one);
    expect(msxMoneyToBaseUnits('0', 18), BigInt.zero);
    for (final amount in ['0.0000001', '-1', 'NaN', 'Infinity', 'invalid']) {
      expect(() => msxMoneyToBaseUnits(amount, 6), throwsFormatException);
    }
    expect(() => msxMoneyToBaseUnits('1', -1), throwsFormatException);
    expect(() => msxMoneyToBaseUnits('1', 256), throwsFormatException);
    expect(() => msxMoneyToBaseUnits((BigInt.one << 256).toString(), 0),
        throwsFormatException);
  });

  test('费率百分比、除法展示、零分母和负值按明确边界处理', () {
    final percent = msxMoneyDecimal('0.58')! * msxMoneyDecimal('100')!;
    expect('${msxMoneyRatioFixed(percent.toString(), '1')}%', '58.00%');
    expect(msxMoneyRatioFixed('1', '3', digits: 4), '0.3333');
    expect(msxMoneyRatioFixed('1', '3', digits: 4, ceiling: true), '0.3334');
    expect(msxMoneyRatioFixed('-1', '3', digits: 2), '-0.33');
    expect(msxMoneyRatioFixed('1', '0'), isNull);
    expect(msxMoneyRatioFixed('invalid', '1'), isNull);
    expect(msxMoneyDecimal('1,000.000000000000000001').toString(),
        '1000.000000000000000001');
  });
  test('资产缩写保留边界与小数精度，固定金额不丢最后一位', () {
    expect(msxMoneyDisplay('9999999.999999999999999999', digits: 18),
        '9,999,999.999999999999999999');
    expect(msxMoneyDisplay('10000000', digits: 2), '10m');
    expect(msxMoneyDisplay('1000000000', digits: 2), '1b');
    expect(msxMoneyDisplay('0.000000000000000001', digits: 18),
        '0.000000000000000001');
    expect(msxMoneyDisplay('-0.58', digits: 2, fixed: true), '-0.58');
    expect(msxMoneyDisplay('0', fixed: true), '0.00');
    expect(msxMoneyDisplay('invalid'), '--');
  });
}
