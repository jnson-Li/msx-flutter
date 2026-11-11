import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';

void main() {
  group('金额格式化', () {
    test('截断到两位小数并加千分位', () {
      expect(MSXConsoleFormat.amount('12486.329'), '12,486.32');
      expect(MSXConsoleFormat.amount('27747.38'), '27,747.38');
      expect(MSXConsoleFormat.amount('0'), '0.00');
      expect(MSXConsoleFormat.amount('8.4'), '8.40');
    });

    test('大额和极小值不丢精度', () {
      expect(
        MSXConsoleFormat.amount('123456789012345678.99'),
        '123,456,789,012,345,678.99',
      );
      expect(MSXConsoleFormat.amount('0.009'), '0.00');
      expect(MSXConsoleFormat.amount('0.00000001', scale: 8), '0.00000001');
    });

    test('负数保留符号，截断后为 0 时不展示负号', () {
      expect(MSXConsoleFormat.amount('-1234.5'), '-1,234.50');
      expect(MSXConsoleFormat.amount('-0.001'), '0.00');
    });

    test('非法或缺失输入展示占位符', () {
      expect(MSXConsoleFormat.amount(null), '--');
      expect(MSXConsoleFormat.amount('abc'), '--');
      expect(MSXConsoleFormat.amount(''), '--');
      expect(MSXConsoleFormat.amountWithUnit('x', 'USDT'), '--');
    });

    test('带币种金额', () {
      expect(MSXConsoleFormat.amountWithUnit('12.8', 'USDT'), '12.80 USDT');
    });
  });

  group('计数格式化', () {
    test('去掉小数并加千分位', () {
      expect(MSXConsoleFormat.count('1248632'), '1,248,632');
      expect(MSXConsoleFormat.count('548'), '548');
      expect(MSXConsoleFormat.count('99.9'), '99');
    });
  });

  group('比例转百分比', () {
    test('0.58 按百分比截断两位得到 58.00%', () {
      expect(MSXConsoleFormat.percent('0.58'), '58.00%');
    });

    test('截断而不是四舍五入，零值和大于 1 的比例正常展示', () {
      expect(MSXConsoleFormat.percent('0.123456'), '12.34%');
      expect(MSXConsoleFormat.percent('0'), '0.00%');
      expect(MSXConsoleFormat.percent('1.5'), '150.00%');
      expect(MSXConsoleFormat.percent('0.00001'), '0.00%');
    });

    test('非法输入展示占位符', () {
      expect(MSXConsoleFormat.percent('NaN'), '--');
      expect(MSXConsoleFormat.percent(null), '--');
    });
  });

  group('与 Web bigFormat 一致：截断不补零', () {
    test('截断到最多 N 位小数，去掉末尾 0，整数不带小数', () {
      expect(MSXConsoleFormat.truncated('12.50000009', 4), '12.5');
      expect(MSXConsoleFormat.truncated('12486.329', 2), '12,486.32');
      expect(MSXConsoleFormat.truncated('1248632', 2), '1,248,632');
      expect(MSXConsoleFormat.truncated('1248632.00', 2), '1,248,632');
      expect(MSXConsoleFormat.truncated('0.00000001', 8), '0.00000001');
      expect(MSXConsoleFormat.truncated('0.000000019', 8), '0.00000001');
      expect(MSXConsoleFormat.truncated('0', 8), '0');
    });

    test('大额不丢精度，负数保留符号，截断为 0 时不带负号，非法输入为占位符', () {
      expect(MSXConsoleFormat.truncated('123456789012345678.123456789', 8),
          '123,456,789,012,345,678.12345678');
      expect(MSXConsoleFormat.truncated('-1234.56789', 4), '-1,234.5678');
      expect(MSXConsoleFormat.truncated('-0.001', 2), '0');
      expect(MSXConsoleFormat.truncated('abc', 2), '--');
      expect(MSXConsoleFormat.truncated(null, 2), '--');
    });
  });

  group('与 Web thousandSeparator 一致：四舍五入', () {
    test('大于 100 四舍五入保留两位（看板交易额图例）', () {
      expect(MSXConsoleFormat.separated('82055.005'), '82,055.01');
      expect(MSXConsoleFormat.separated('81968.595'), '81,968.60');
      expect(MSXConsoleFormat.separated('100.005'), '100.01');
      expect(MSXConsoleFormat.separated('1730782'), '1,730,782.00');
    });

    test('不大于 100 时保留原始小数位，不舍入', () {
      expect(MSXConsoleFormat.separated('86.4123'), '86.4123');
      expect(MSXConsoleFormat.separated('86.4100'), '86.4100');
      expect(MSXConsoleFormat.separated('100'), '100');
      expect(MSXConsoleFormat.separated('0'), '0');
    });

    test('指定位数时四舍五入并补齐，负数和非法输入', () {
      expect(MSXConsoleFormat.separated('12.5', fixed: 8), '12.50000000');
      expect(MSXConsoleFormat.separated('0.123456785', fixed: 8), '0.12345679');
      expect(MSXConsoleFormat.separated('1234.56785', fixed: 4), '1,234.5679');
      expect(MSXConsoleFormat.separated('-12.36'), '-12.36');
      // Web 只对大于 100 的数保留两位，负数保留原始小数位
      expect(MSXConsoleFormat.separated('-123.456'), '-123.456');
      expect(MSXConsoleFormat.separated('abc'), '--');
    });
  });

  group('原值与百分比', () {
    test('原值展示不舍入、不加千分位', () {
      expect(MSXConsoleFormat.plain(' 100.50 '), '100.50');
      expect(MSXConsoleFormat.plain('1234567.891'), '1234567.891');
      expect(MSXConsoleFormat.plain('abc'), '--');
      expect(MSXConsoleFormat.withUnit('--', 'USDT'), '--');
      expect(MSXConsoleFormat.withUnit('12.5', 'USDT'), '12.5 USDT');
    });

    test('邀请码比例与 Web num2Precent 一致：乘 100 后四舍五入两位', () {
      expect(MSXConsoleFormat.percentRounded('0.58'), '58.00%');
      expect(MSXConsoleFormat.percentRounded('0.12345'), '12.35%');
      expect(MSXConsoleFormat.percentRounded('0.3'), '30.00%');
      expect(MSXConsoleFormat.percentRounded('x'), '--');
    });

    test('分配说明比例与 Web 一致：乘 100 原样展示不补零', () {
      expect(MSXConsoleFormat.percentPlain('0.45'), '45%');
      expect(MSXConsoleFormat.percentPlain('0.455'), '45.5%');
      expect(MSXConsoleFormat.percentPlain('0'), '0%');
      expect(MSXConsoleFormat.percentPlain(null), '--');
    });
  });
}
