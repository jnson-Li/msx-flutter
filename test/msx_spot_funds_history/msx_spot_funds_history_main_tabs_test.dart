import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';

void main() {
  group('资金历史记录 Tab', () {
    test('不展示分发 Tab，其余 Tab 顺序保持不变', () {
      expect(spotFundsHistoryTabs(showFinancial: true), [
        MSXSpotFundsHistoryTag.Deposit,
        MSXSpotFundsHistoryTag.Withdraw,
        MSXSpotFundsHistoryTag.MSXTransfer,
        MSXSpotFundsHistoryTag.Trade,
        MSXSpotFundsHistoryTag.Financial,
        MSXSpotFundsHistoryTag.launchpad,
      ]);
    });

    test('渠道隐藏理财时不展示理财 Tab', () {
      final tabs = spotFundsHistoryTabs(showFinancial: false);

      expect(tabs, isNot(contains(MSXSpotFundsHistoryTag.Financial)));
      expect(tabs, isNot(contains(MSXSpotFundsHistoryTag.Distribute)));
      expect(tabs.last, MSXSpotFundsHistoryTag.launchpad);
    });

    test('初始 Tab 定位到路由指定的已展示 Tab', () {
      final tabs = spotFundsHistoryTabs(showFinancial: true);

      expect(
          spotFundsHistoryInitialIndex(
              tabs, MSXSpotFundsHistoryTag.MSXTransfer),
          2);
      expect(
          spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.launchpad),
          5);
    });

    test('路由指定分发或被隐藏的理财时回退到第一个 Tab', () {
      final withFinancial = spotFundsHistoryTabs(showFinancial: true);
      final withoutFinancial = spotFundsHistoryTabs(showFinancial: false);

      expect(
          spotFundsHistoryInitialIndex(
              withFinancial, MSXSpotFundsHistoryTag.Distribute),
          0);
      expect(
          spotFundsHistoryInitialIndex(
              withoutFinancial, MSXSpotFundsHistoryTag.Financial),
          0);
    });
  });
}
