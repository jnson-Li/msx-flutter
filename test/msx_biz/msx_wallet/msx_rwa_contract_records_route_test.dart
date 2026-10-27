import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_page.dart';

void main() {
  test('RWA 合约资产记录进入 RWA 合约资金流水，不进普通 U 本位', () {
    expect(
      msxRwaContractAssetRecordsRoute(),
      '/futures/history-record?coinType=12&index=3',
    );
  });

  test('RWA 现货资产记录进入 RWA 现货全部订单，不进币币现货', () {
    expect(
      msxRwaSpotAssetRecordsRoute(),
      '/spot/spot-margin-order?bizType=SPOT&product=rwa',
    );
  });
}
