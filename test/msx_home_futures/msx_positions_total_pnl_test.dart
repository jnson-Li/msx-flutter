import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_positions_total_pnl.dart';

void main() {
  test('总盈亏正数补充加号并保留两位小数', () {
    expect(formatTotalPnlValue(377.7), '+377.70 USDT');
  });

  test('总盈亏负数保留负号，零不添加符号', () {
    expect(formatTotalPnlValue(-893.84), '-893.84 USDT');
    expect(formatTotalPnlValue(0), '0 USDT');
  });

  test('单个有效持仓也展示总盈亏栏', () {
    expect(shouldShowTotalPnl(1), isTrue);
    expect(shouldShowTotalPnl(0), isFalse);
  });
}
