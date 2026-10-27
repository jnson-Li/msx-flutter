import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

void main() {
  test('creates item update IDs for valid symbols only', () {
    final controller = MSXSpotQuotaListController(
      tabBean: MSXQuotaItemModel(id: 'all'),
      bizType: MSXBizType.spot,
      index: 0,
    );

    expect(
      controller.getQuotaItemUpdateIds(['btc_usdt', null, '', 'eth_usdt']),
      [
        'quotaItemUpdate_spot_all_btc_usdt',
        'quotaItemUpdate_spot_all_eth_usdt',
      ],
    );
  });

  test('normalizes symbol keys used to match WS and page data', () {
    final controller = MSXSpotQuotaListController(
      tabBean: MSXQuotaItemModel(id: 'all'),
      bizType: MSXBizType.spot,
      index: 0,
    );

    expect(controller.normalizeSpotSymbol('BTC-USDT'), 'btc_usdt');
    expect(controller.normalizeSpotSymbol('eth_usdt'), 'eth_usdt');
  });
}
