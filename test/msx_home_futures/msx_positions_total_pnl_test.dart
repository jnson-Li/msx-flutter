import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_positions_total_pnl.dart';

void main() {
  test('总盈亏正数补充加号并保留两位小数', () {
    expect(formatTotalPnlValue(Decimal.parse('377.7')), '+377.70 USDT');
  });

  test('总盈亏负数保留负号，零不添加符号', () {
    expect(formatTotalPnlValue(Decimal.parse('-893.84')), '-893.84 USDT');
    expect(formatTotalPnlValue(Decimal.parse('0')), '0 USDT');
  });

  test('大额盈亏相抵后保留精确的两位小数', () {
    final pnl = Decimal.parse('9007199254740992.58') -
        Decimal.parse('9007199254740992');
    expect(formatTotalPnlValue(pnl), '+0.58 USDT');
    expect(formatTotalPnlValue(-pnl), '-0.58 USDT');
  });

  test('单个有效持仓也展示总盈亏栏', () {
    expect(shouldShowTotalPnl(1), isTrue);
    expect(shouldShowTotalPnl(0), isFalse);
  });
}
