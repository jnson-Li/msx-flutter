import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_transfer/msx_trade_page_transfer.dart';

void main() {
  test('普通现货与 RWA 现货从资金账户转入各自的交易账户', () {
    final spot = MSXTradePageTransferDirection.forSpot(MSXSpotProduct.spot);
    final rwa = MSXTradePageTransferDirection.forSpot(MSXSpotProduct.rwa);
    expect([spot.from, spot.to, spot.currency], ['FUND', 'SPOT', 'usdt']);
    expect([rwa.from, rwa.to, rwa.currency], ['FUND', 'RWA_SPOT', 'usdt']);
  });

  test('普通 U 本位与 RWA 合约都从资金账户转入并固定 USDT', () {
    final directions = {
      MSXKlineMarketType.uType: 'FUTURES_U',
      MSXKlineMarketType.rwaFutures: 'FUTURES_RWA_U',
    };
    for (final entry in directions.entries) {
      final transfer = MSXTradePageTransferDirection.forFutures(
        entry.key,
        quoteCoin: 'usdc',
        baseCoin: 'eth',
      );
      expect([transfer.from, transfer.to, transfer.currency],
          ['FUND', entry.value, 'usdt']);
    }
  });

  test('币本位及模拟盘保留原方向和结算币，缺少交易对时使用默认币', () {
    final directions = {
      MSXKlineMarketType.cType: ['FUTURES_C', 'eth', 'btc'],
      MSXKlineMarketType.simCType: ['FUTURES_C', 'eth', 'btc'],
      MSXKlineMarketType.simUType: ['FUTURES_U', 'usdc', 'usdt'],
    };
    for (final entry in directions.entries) {
      final configured = MSXTradePageTransferDirection.forFutures(
        entry.key,
        quoteCoin: 'usdc',
        baseCoin: 'eth',
      );
      final defaults = MSXTradePageTransferDirection.forFutures(entry.key);
      expect([configured.from, configured.to, configured.currency],
          ['SPOT', entry.value[0], entry.value[1]]);
      expect([defaults.from, defaults.to, defaults.currency],
          ['SPOT', entry.value[0], entry.value[2]]);
    }
  });
}
