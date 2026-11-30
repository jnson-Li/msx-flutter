import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';

void main() {
  test('资金记录仅保留充值、提现、划转和成交', () {
    final tabs = spotFundsHistoryTabs();
    expect(tabs, [
      MSXSpotFundsHistoryTag.Deposit,
      MSXSpotFundsHistoryTag.Withdraw,
      MSXSpotFundsHistoryTag.MSXTransfer,
      MSXSpotFundsHistoryTag.Trade,
    ]);
    expect(spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.Trade), 3);
    expect(spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.NFT), 0);
    expect(spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.launchpad), 0);
    expect(MSXSpotFundsHistoryTag.fromString('Event'), isNull);
  });

  test('资金记录可隐藏充值提现，仅保留划转和成交', () {
    expect(spotFundsHistoryTabs(includeDepositWithdraw: false), [
      MSXSpotFundsHistoryTag.MSXTransfer,
      MSXSpotFundsHistoryTag.Trade,
    ]);
  });
}
