import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart';

class _OfflineController extends MSXHomeHotsCoinController {
  @override
  Future<void> loadHotCoinKlineData({bool forceRefresh = false}) async {}
}

void main() {
  test('普通现货和 RWA 行情只更新各自卡片，缺失或无效数据保留旧值', () {
    final controller = _OfflineController();
    final qqq = controller.quotes[0];
    expect(controller.quotes.map((quote) => quote.label),
        ['QQQ.M', 'SPY.M', 'BTC', 'NVDA.M']);
    final spy = controller.quotes[1];
    final btc = controller.quotes[2];
    final nvda = controller.quotes[3];
    controller.applyTickers([
      MSXTickerModel(symbol: 'qqq_usdt', close: '500', changeRate: '0.025'),
      MSXTickerModel(symbol: 'btc_usdt', close: '60000', changeRate: '-0.01'),
    ], rwa: false);
    expect(qqq.price.value, '--');
    expect(btc.price.value, '60000');
    expect(btc.rate.value, '-1.00%');
    expect(btc.negative.value, isTrue);
    controller.applyTickers([
      MSXTickerModel(symbol: 'qqq_usdt', close: '500', changeRate: '0.025'),
      MSXTickerModel(symbol: 'spy_usdt', close: '700', changeRate: '0.02'),
      MSXTickerModel(symbol: 'nvda_usdt', close: '140', changeRate: '0.01'),
      MSXTickerModel(symbol: 'btc_usdt', close: '1'),
    ], rwa: true);
    expect(qqq.price.value, '500');
    expect(qqq.rate.value, '+2.50%');
    expect(spy.price.value, '700');
    expect(spy.rate.value, '+2.00%');
    expect(nvda.price.value, '140');
    expect(btc.price.value, '60000');
    controller.applyTickers(
        [MSXTickerModel(symbol: 'qqq_usdt', changeRate: 'invalid')],
        rwa: true);
    expect(qqq.rate.value, '+2.50%');
  });
}
