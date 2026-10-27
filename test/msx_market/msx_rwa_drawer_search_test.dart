import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_pair.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_drawer_search.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_drawer_search.dart';

void main() {
  test('RWA spot search matches each company name field', () {
    final symbols = [
      MSXSpotMarketConfig.fromJson({
        'symbol': 'zzzz_usdt',
        'displayName': 'ZZZZ.M/USDT',
        'baseCurrency': 'zzzz',
        'quoteCurrency': 'usdt',
        'ext_info': {
          'lang_company_name': '凌动语言名',
          'company_name': '法定全称甲',
          'company_name_zh': '中文甲',
          'company_name_en': 'EnglishAlpha',
        },
      }),
      MSXSpotMarketConfig.fromJson({
        'symbol': 'yyyy_usdt',
        'displayName': 'YYYY.M/USDT',
        'baseCurrency': 'yyyy',
        'quoteCurrency': 'usdt',
        'company_name': '顶层全称被覆盖',
        'ext_info': {
          'company_name': '法定全称乙',
        },
      }),
    ];

    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, '凌动语言名')), [
      'zzzz_usdt',
    ]);
    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, '法定全称甲')), [
      'zzzz_usdt',
    ]);
    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, '中文甲')), [
      'zzzz_usdt',
    ]);
    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, 'englishalpha')), [
      'zzzz_usdt',
    ]);
    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, '法定全称乙')), [
      'yyyy_usdt',
    ]);
    expect(
      msxFilterRwaDrawerSymbols(symbols, '顶层全称被覆盖'),
      isEmpty,
    );
    expect(_spotSymbols(msxFilterRwaDrawerSymbols(symbols, 'yyyy')), [
      'yyyy_usdt',
    ]);
  });

  test('RWA futures search matches company name fields and ignores lang name',
      () {
    final rows = msxRwaFuturesQuotaRows(
      symbols: msxRwaFuturesSymbolsFromResponse([
        {
          'symbol': 'zzzz_usdt',
          'baseCoin': 'zzzz',
          'quoteCoin': 'usdt',
          'contractType': 'PERPETUAL',
          'isDisplay': true,
          'cnName': '合约甲',
          'enName': 'ContractAlpha',
          'lang_company_name': '语言名不应命中',
          'ext_info': {
            'company_name': '法定全称丙',
            'company_name_zh': '中文丙',
            'company_name_en': 'EnglishGamma',
          },
        },
        {
          'symbol': 'yyyy_usdt',
          'baseCoin': 'yyyy',
          'quoteCoin': 'usdt',
          'contractType': 'PERPETUAL',
          'isDisplay': true,
          'cnName': '合约乙',
          'enName': 'ContractBeta',
        },
      ]),
      plateId: msxRwaFuturesAllPlateId,
      tickers: const [],
      coinSpots: const {},
      logoOf: (_) => null,
      convertOf: (_, __) => null,
    );

    expect(_futureSymbols(msxFilterRwaFuturesDrawerSymbols(rows, '法定全称丙')), [
      'zzzz_usdt',
    ]);
    expect(_futureSymbols(msxFilterRwaFuturesDrawerSymbols(rows, '中文丙')), [
      'zzzz_usdt',
    ]);
    expect(
      _futureSymbols(msxFilterRwaFuturesDrawerSymbols(rows, 'englishgamma')),
      ['zzzz_usdt'],
    );
    expect(msxFilterRwaFuturesDrawerSymbols(rows, '语言名不应命中'), isEmpty);
    expect(_futureSymbols(msxFilterRwaFuturesDrawerSymbols(rows, '合约乙')), [
      'yyyy_usdt',
    ]);
  });

  test('热门对不上配置或缺少报价时不展示，现货和合约类型同一规则', () {
    expect(
      msxSearchPairIsDisplayable(base: 'btc', quote: 'usdt'),
      isTrue,
    );
    expect(msxSearchPairIsDisplayable(base: 'btc', quote: ' '), isFalse);
    expect(msxSearchPairIsDisplayable(base: null, quote: 'usdt'), isFalse);

    final symbols = [
      MSXSpotMarketConfig.fromJson({
        'symbol': 'btc_usdt',
        'baseCurrency': 'btc',
        'quoteCurrency': 'usdt',
      }),
      MSXSpotMarketConfig.fromJson({
        'symbol': 'no_quote',
        'baseCurrency': 'no',
        'quoteCurrency': '',
      }),
    ];
    expect(
      _spotSymbols(msxRwaDrawerHotConfigs(symbols, [
        'missing_usdt',
        'btc_usdt',
        'no_quote',
      ])),
      ['btc_usdt'],
    );
  });

  test('RWA现货搜索收藏标记可加入、取消，空交易对不改原集合', () {
    final added = msxNextRwaSpotSearchFavorites({'bnb_usdt'}, 'aapl_usdt');
    expect(added, {'bnb_usdt', 'aapl_usdt'});

    final removed = msxNextRwaSpotSearchFavorites(added, 'AAPL_USDT');
    expect(removed, {'bnb_usdt'});

    expect(msxNextRwaSpotSearchFavorites(removed, ''), removed);
  });
}

List<String?> _spotSymbols(List<MSXSpotMarketConfig> symbols) {
  return symbols.map((item) => item.symbol).toList();
}

List<String?> _futureSymbols(List<MSXFuturesQuotaListBean> symbols) {
  return symbols.map((item) => item.symbol).toList();
}
