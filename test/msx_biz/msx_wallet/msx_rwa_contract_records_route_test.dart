import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';

void main() {
  test('RWA 合约资产记录进入 RWA 合约资金流水，不进普通 U 本位', () {
    expect(
      msxRwaContractAssetRecordsRoute(),
      '/futures/history-record?coinType=12&index=3',
    );
  });

  test('RWA 现货记录弹窗「订单」进入 RWA 现货全部订单，不进币币现货', () {
    expect(
      msxRwaSpotAssetRecordsRoute(),
      '/spot/spot-margin-order?bizType=SPOT&product=rwa',
    );
  });

  test('RWA 现货记录弹窗「资产」进入资金历史记录，保留充提、停在充值，交易记录为 RWA', () {
    expect(
      msxRwaSpotAssetHistoryRoute(),
      '/spot_funds_history_main?type=Deposit&product=rwa',
    );
  });

  test('币币现货记录弹窗「资产」进入资金历史记录，隐藏充提并停在划转', () {
    expect(
      msxSpotAssetHistoryRoute(),
      '/spot_funds_history_main?type=MCMTransfer&depositWithdraw=0',
    );
  });

  test('币币现货记录弹窗「订单」进入币币现货全部订单，不进 RWA', () {
    expect(
      msxSpotOrderRecordsRoute(),
      '/spot/spot-margin-order?bizType=SPOT&product=spot',
    );
  });
}
