import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';

void main() {
  test('资金记录仅保留充值、提现、划转、成交和 Launchpad', () {
    final tabs = spotFundsHistoryTabs();
    expect(tabs, [
      MSXSpotFundsHistoryTag.Deposit,
      MSXSpotFundsHistoryTag.Withdraw,
      MSXSpotFundsHistoryTag.MSXTransfer,
      MSXSpotFundsHistoryTag.Trade,
      MSXSpotFundsHistoryTag.launchpad,
    ]);
    expect(spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.Trade), 3);
    expect(spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.NFT), 0);
    expect(MSXSpotFundsHistoryTag.fromString('Event'), isNull);
  });

  test('资金记录可隐藏充值提现，保留划转、成交和 Launchpad', () {
    expect(spotFundsHistoryTabs(includeDepositWithdraw: false), [
      MSXSpotFundsHistoryTag.MSXTransfer,
      MSXSpotFundsHistoryTag.Trade,
      MSXSpotFundsHistoryTag.launchpad,
    ]);
  });
}
