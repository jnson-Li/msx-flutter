import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';

void main() {
  test('company names prefer ext_info and ignore blank values', () {
    final names = MSXRwaCompanyNames.fromSymbolJson({
      'company_name_zh': '顶层中文',
      'company_name_en': 'Top English',
      'company_name': '顶层全称',
      'lang_company_name': '顶层语言名',
      'ext_info': {
        'company_name_zh': '苹果',
        'company_name_en': ' ',
        'company_name': '苹果公司',
        'lang_company_name': ' ',
      },
    });

    expect(names.zh, '苹果');
    expect(names.en, 'Top English');
    expect(names.name, '苹果公司');
    expect(names.langName, '顶层语言名');
  });

  test('chinese uses company_name_zh and other languages use company_name_en',
      () {
    expect(
      msxRwaCompanyLabel(
        chinese: true,
        companyNameZh: '苹果',
        companyNameEn: 'Apple',
        baseCurrency: 'aapl',
      ),
      '苹果',
    );
    expect(
      msxRwaCompanyLabel(
        chinese: false,
        companyNameZh: '苹果',
        companyNameEn: 'Apple',
        baseCurrency: 'aapl',
      ),
      'Apple',
    );
    expect(
      msxRwaCompanyLabel(
        chinese: true,
        companyNameZh: ' ',
        companyNameEn: 'Apple',
        baseCurrency: 'aapl',
      ),
      'AAPL',
    );
    expect(
      msxRwaCompanyLabel(
        chinese: false,
        companyNameZh: null,
        companyNameEn: null,
        baseCurrency: null,
      ),
      '--',
    );
  });

  test('RWA spot rows keep company names from the symbol config', () {
    final config = MSXSpotMarketConfig.fromJson({
      'symbol': 'aapl_usdt',
      'baseCurrency': 'aapl',
      'quoteCurrency': 'usdt',
      'state': 'ONLINE',
      'displayLevel': 'FULL',
      'ext_info': {
        'company_name_zh': '苹果',
        'company_name_en': 'Apple',
      },
    });
    final rows = msxRwaSpotQuotaRows(
      configs: [config],
      plateId: MSXRwaSpotPlateId.all,
      tickers: const [],
      openPrices: const [],
      now: 0,
      logoOf: (_) => null,
      currencyNameOf: (_) => null,
      convertOf: (_, __) => null,
    );

    expect(rows, hasLength(1));
    expect(rows.single.companyNameZh, '苹果');
    expect(rows.single.companyNameEn, 'Apple');
    expect(rows.single.baseCurrency, 'aapl');
  });

  test('RWA futures rows keep company names from the symbol list', () {
    final symbols = msxRwaFuturesSymbolsFromResponse([
      {
        'symbol': 'aapl_usdt',
        'baseCoin': 'aapl',
        'quoteCoin': 'usdt',
        'contractType': 'PERPETUAL',
        'isDisplay': true,
        'company_name_zh': '苹果',
        'company_name_en': 'Apple',
      },
    ]);
    final rows = msxRwaFuturesQuotaRows(
      symbols: symbols,
      plateId: msxRwaFuturesAllPlateId,
      tickers: const [],
      coinSpots: const {},
      logoOf: (_) => null,
      convertOf: (_, __) => null,
    );

    expect(rows, hasLength(1));
    expect(rows.single.companyNameZh, '苹果');
    expect(rows.single.companyNameEn, 'Apple');
    expect(rows.single.baseCurrency, 'aapl');
  });

  test('RWA spot detail keeps localized company names from ext_info', () {
    final snapshot = MSXRwaSpotSymbolSnapshot.parse(
      {
        'symbols': [
          {
            'symbol': 'aapl_usdt',
            'baseCurrency': 'aapl',
            'quoteCurrency': 'usdt',
            'state': 'ONLINE',
            'displayLevel': 'FULL',
            'ext_info': {
              'company_name_zh': '苹果公司',
              'company_name_en': 'Apple Inc.',
            },
          },
        ],
      },
      'aapl_usdt',
    );

    expect(snapshot?.ext?.companyNameZh, '苹果公司');
    expect(snapshot?.ext?.companyNameEn, 'Apple Inc.');
  });
}
