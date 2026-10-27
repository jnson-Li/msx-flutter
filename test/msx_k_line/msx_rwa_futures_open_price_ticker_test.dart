import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  final manager = MSXOpenPriceManager();

  setUp(manager.debugClearOpenPrices);
  tearDown(manager.debugClearOpenPrices);

  test('RWA futures ticker change rate uses the RWA open price table', () {
    manager.debugReplaceRwaFutureOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'aapl_usdt',
        'openToday': '100',
      }),
    ]);
    manager.debugReplaceFutureOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'aapl_usdt',
        'openToday': '200',
      }),
    ]);

    final ticker = MSXFuturesTicker.fromJson(
      {
        's': 'aapl_usdt',
        'c': '110',
        'o': '180',
        'r': '0.5',
        'rp': 'RWA-TEST-AAPL',
        'pt': 'CONTRACT',
        'ss': 'REGULAR',
      },
      applyOpenPrice: false,
    );
    final listed = MSXRwaFuturesTicker.fromJson({
      's': 'aapl_usdt',
      'c': '110',
      'r': '0.5',
      'ss': 'REGULAR',
    });

    expect(ticker.open, '100');
    expect(ticker.changeRate, '0.1');
    expect(ticker.rawOpen, '180');
    expect(listed?.changeRate, '0.1');
  });

  test('RWA futures ticker keeps r when its own table has no open', () {
    manager.debugReplaceFutureOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'aapl_usdt',
        'openToday': '100',
      }),
    ]);

    final ticker = MSXFuturesTicker.fromJson({
      's': 'aapl_usdt',
      'c': '110',
      'r': '0.5',
      'pt': 'CONTRACT',
    });

    expect(ticker.changeRate, '0.5');
  });

  test('plain futures ticker keeps using the futures open price table', () {
    manager.debugReplaceRwaFutureOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'btc_usdt',
        'openToday': '100',
      }),
    ]);
    manager.debugReplaceFutureOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'btc_usdt',
        'openToday': '200',
      }),
    ]);

    final ticker = MSXFuturesTicker.fromJson({
      's': 'btc_usdt',
      'c': '220',
      'r': '0.5',
    });

    expect(ticker.open, '200');
    expect(ticker.changeRate, '0.1');
  });
}
