import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_available_balance.dart';

void main() {
  String display(
    Map<String, MSXAvailable>? assets, {
    MSXSpotProduct product = MSXSpotProduct.rwa,
    MSXBizType bizType = MSXBizType.spot,
    bool isBuy = false,
    String? currency = 'msft.m',
  }) =>
      msxSpotAvailableAmountText(
        assets: assets,
        product: product,
        bizType: bizType,
        currency: isBuy ? 'usdt' : currency,
        symbol: 'msft.m_usdt',
        isBuy: isBuy,
      );

  // 零持仓可能不出现在快照中；已加载的空快照不能被显示为未知余额。
  test('RWA loaded snapshot without selected currency displays zero', () {
    expect(display({}), '0');
    expect(display({'usdt': MSXAvailable(quoteAvailable: '20')}), '0');
    expect(display({}, isBuy: true), '0');
    final unit =
        MSXSpotPairLabels(symbol: 'msft.m_usdt').availableBaseUnit(null);
    expect('${display({})} $unit', '0 MSFT.M');
  });

  test('explicit zero and fractional balances retain their numeric value', () {
    for (final amount in ['0', '0.000', '0.123456789']) {
      final asset = MSXAvailable(
        baseAvailable: amount,
        quoteAvailable: amount,
      );
      final expected = amount == '0.123456789' ? amount : '0';
      expect(display({'msft.m': asset}), expected);
      expect(display({'usdt': asset}, isBuy: true), expected);
    }
  });

  test('unloaded, logged out or invalid data remains unknown', () {
    expect(display(null), '-');
    expect(display({}, currency: null), '-');
    expect(display({}, currency: ''), '-');
    for (final amount in [null, '', 'invalid']) {
      expect(display({'msft.m': MSXAvailable(baseAvailable: amount)}), '-');
    }
  });

  test('ordinary spot and margin missing balances retain placeholders', () {
    expect(display({}, product: MSXSpotProduct.spot), '-');
    expect(display({}, bizType: MSXBizType.lever), '-');
    expect(
      display({
        'msft.m_usdt': MSXAvailable(baseAvailable: '2', quoteAvailable: '30'),
      }, bizType: MSXBizType.lever),
      '2',
    );
  });
}
