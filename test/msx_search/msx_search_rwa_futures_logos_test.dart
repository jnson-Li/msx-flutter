import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_rwa_futures_logos.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';

class _Source implements MSXRwaFuturesMarketSource {
  int calls = 0;
  bool failCoins = false;
  bool failLogos = false;
  Map<String, String> logos = {'aapl': 'mapped.png', 'stock': 'symbol.png'};
  @override
  Future<List<MSXRwaFuturesCoin>> fetchCoins() async {
    calls++;
    if (failCoins) throw StateError('mock coins failure');
    return [const MSXRwaFuturesCoin(coin: 'AAPLUS', spotCoin: 'AAPL')];
  }

  @override
  Future<Map<String, String>> fetchLogos() async {
    if (failLogos) throw StateError('mock logos failure');
    return logos;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 隔离收藏及原生存储，保留真实搜索行组装链路。
class _ViewModel extends MSXSearchPageViewModal {
  _ViewModel(MSXSearchRwaFuturesLogos logos)
      : super(MSXSearchRepository(), MSXSpotApiRepository(),
            rwaFuturesLogos: logos);
  @override
  Future<void> refreshRwaFavorites(List<MSXSearchItemUiData> items,
      {List<MSXSearchItemUiData> Function()? currentItems}) async {}
}

void main() {
  test('RWA 合约搜索行使用行情的映射图标，多行复用一次加载', () async {
    final source = _Source();
    final model = _ViewModel(
        MSXSearchRwaFuturesLogos(source: source, cachedLogo: (_) => null));
    final rows = await model.unifiedItems('future', [
      for (var i = 0; i < 2; i++)
        {
          'symbol': 'aaplus_usdt',
          'baseCurrency': 'AAPLUS',
          'spotCoin': 'stock',
          'assetType': 1
        }
    ], favorites: {});
    expect(rows.map((row) => row.imgUrl), ['mapped.png', 'mapped.png']);
    expect(source.calls, 1);
  });

  test('映射图标缺失时依次尝试交易对 spotCoin、标的名和空图标', () async {
    final source = _Source()..logos = {'stock': 'symbol.png'};
    final logos = MSXSearchRwaFuturesLogos(
        source: source,
        cachedLogo: (coin) => coin == 'AAPLUS' ? 'base.png' : null);
    expect(await logos.resolve(baseCoin: 'AAPLUS', symbolSpotCoin: 'stock'),
        'symbol.png');
    expect(await logos.resolve(baseCoin: 'AAPLUS', symbolSpotCoin: ''),
        'base.png');
    expect(
        await logos.resolve(baseCoin: 'unknown', symbolSpotCoin: ''), isNull);
  });

  test('全部币种加载失败时通过映射读取既有缓存', () async {
    final source = _Source()..failLogos = true;
    final logos = MSXSearchRwaFuturesLogos(
        source: source,
        cachedLogo: (coin) => coin == 'AAPL' ? 'cached.png' : null);
    expect(await logos.resolve(baseCoin: 'AAPLUS', symbolSpotCoin: ''),
        'cached.png');
  });

  test('映射接口失败仍能使用交易对 spotCoin，不阻断搜索', () async {
    final source = _Source()..failCoins = true;
    final logos =
        MSXSearchRwaFuturesLogos(source: source, cachedLogo: (_) => null);
    expect(await logos.resolve(baseCoin: 'AAPLUS', symbolSpotCoin: 'stock'),
        'symbol.png');
  });
}
