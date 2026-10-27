import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  final source = _FakeSource(
    symbols: msxRwaFuturesSymbolsFromResponse([
      {
        'symbol': 'nvda_usdt',
        'baseCoin': 'nvda',
        'quoteCoin': 'usdt',
        'contractType': 'RWA',
        'productType': 'rwa',
        'plates': [1, 11],
        'labels': ['HOT'],
        'pricePrecision': 2,
        'isDisplay': true,
      },
      {
        'symbol': 'aapl_usdt',
        'baseCoin': 'aapl',
        'quoteCoin': 'usdt',
        'contractType': 'RWA',
        'plates': [1, 11],
        'pricePrecision': 2,
      },
      {
        'symbol': 'tsla_usdt',
        'baseCoin': 'tsla',
        'quoteCoin': 'usdt',
        'contractType': 'RWA',
        'plates': [1],
        'pricePrecision': 2,
        'isDisplay': 1,
      },
      {
        'symbol': 'hidden_usdt',
        'baseCoin': 'hidden',
        'quoteCoin': 'usdt',
        'contractType': 'RWA',
        'plates': [1],
        'isDisplay': false,
      },
      {
        'symbol': 'nodata_usdt',
        'baseCoin': 'nodata',
        'spotCoin': 'aapl',
        'quoteCoin': 'usdt',
        'contractType': 'RWA',
        'plates': [2],
        'pricePrecision': 2,
      },
    ]),
    plates: [
      CexFuturesPlate(
        id: 1,
        parentId: 0,
        level: 1,
        plate: '美股',
        plateCode: 'US_STOCK',
        subPlates: [
          CexFuturesPlate(
            id: 11,
            parentId: 1,
            level: 2,
            plate: '科技',
            plateCode: 'TECH',
          ),
        ],
      ),
      CexFuturesPlate(
        id: 2,
        parentId: 0,
        level: 1,
        plate: '热门',
        plateCode: 'HOT',
      ),
    ],
    tickers: msxRwaFuturesTickersFromResponse([
      {'s': 'NVDA-USDT', 'c': '110.2', 'r': '0.0189', 'v': '238000'},
      {'s': 'aapl_usdt', 'c': '190.21', 'r': '0.01', 'v': '100'},
      {'s': 'tsla_usdt', 'c': '20', 'r': '-0.02', 'v': '50'},
      {
        's': 'nodata_usdt',
        'c': '',
        'r': '',
        'v': '',
        'ql': 'NO_DATA',
      },
    ]),
  );
  final repository = MSXRwaFuturesQuotaRepository(
    source: source,
    convertQuote: (quote, amount) => '$quote:$amount',
    logoOf: (currency) {
      if (currency == 'nvda' || currency == 'aapl') {
        return 'logo:$currency';
      }
      return null;
    },
  );

  test('builds parent plates and keeps only api child plates', () async {
    final plates = await repository.getPlates(allTabName: '全部');

    expect(plates.map((plate) => plate.name), ['美股', '热门']);
    expect(plates.first.subplates?.map((plate) => plate.name), ['科技']);
    expect(plates.first.subplates?.map((plate) => plate.id), ['11']);
    expect(plates.last.subplates, isNull);
  });

  test('all plate keeps RWA contracts and drops hidden ones', () async {
    final symbols =
        await repository.getSymbols(plateId: msxRwaFuturesAllPlateId);

    expect(
      symbols.map((item) => item.symbol),
      ['nvda_usdt', 'aapl_usdt', 'tsla_usdt', 'nodata_usdt'],
    );
    expect(symbols.every((item) => item.contractType == 'RWA'), isTrue);
    expect(symbols.first.labels, ['HOT']);
    expect(symbols.first.logo, 'logo:nvda');
    expect(symbols.first.close, '110.20');
    expect(symbols.first.cr, '+1.89%');
    expect(symbols.first.vol, '238000');
    expect(symbols.first.convert, 'usdt:110.2');
    expect(symbols.last.close, isNull);
    expect(symbols.last.cr, isNull);
    expect(symbols.last.logo, 'logo:aapl');
    expect(source.symbolCalls, 1);
  });

  test('parent plate includes its children and child plate is narrower',
      () async {
    final parent = await repository.getSymbols(plateId: '1');
    final tech = await repository.getSymbols(plateId: '11');
    final hot = await repository.getSymbols(plateId: '2');

    expect(
      parent.map((item) => item.symbol),
      ['nvda_usdt', 'aapl_usdt', 'tsla_usdt'],
    );
    expect(tech.map((item) => item.symbol), ['nvda_usdt', 'aapl_usdt']);
    expect(hot.map((item) => item.symbol), ['nodata_usdt']);
  });

  test('unknown plate returns an empty list', () async {
    final symbols = await repository.getSymbols(plateId: 'missing');

    expect(symbols, isEmpty);
  });

  // 回归线上响应：可见 SPCX 仅关联子板块 7，按父板块 id 查询时仍应包含它。
  // 二级 Tab 不再插入「全部」，第一个子板块是航空。隐藏 AAPL 不因板块展开而显示。
  test('parent all includes child-only symbols while preserving visibility',
      () async {
    final local = _FakeSource(
      symbols: msxRwaFuturesSymbolsFromResponse([
        {
          'symbol': 'aapl_usdt',
          'baseCoin': 'AAPL',
          'quoteCoin': 'usdt',
          'contractType': 'PERPETUAL',
          'productType': 'rwa',
          'plates': [1],
          'isDisplay': false,
        },
        {
          'symbol': 'spcx_usdt',
          'baseCoin': 'spcx',
          'quoteCoin': 'usdt',
          'contractType': 'PERPETUAL',
          'productType': 'rwa',
          'plates': [7],
          'isDisplay': true,
        },
      ]),
      plates: msxRwaFuturesPlatesFromResponse([
        {
          'id': 1,
          'parentId': 0,
          'level': 1,
          'plate': 'RWA',
          'plateCode': 'default',
          'subPlates': [
            {
              'id': 7,
              'parentId': 1,
              'level': 2,
              'plate': '航空',
              'plateCode': 'default',
              'subPlates': null,
            },
            {
              'id': 8,
              'parentId': 1,
              'level': 2,
              'plate': '其他',
              'plateCode': 'other',
              'subPlates': null,
            },
          ],
        },
      ]),
      tickers: const [],
    );
    final repo = MSXRwaFuturesQuotaRepository(
      source: local,
      logoOf: (_) => null,
      convertQuote: (quote, amount) => null,
    );
    final tabs = await repo.getPlates(allTabName: '全部');
    expect(tabs.single.subplates!.map((plate) => plate.id), ['7', '8']);
    for (final plate in ['1', '7', msxRwaFuturesAllPlateId]) {
      final rows = await repo.getSymbols(plateId: plate);
      expect(rows.map((row) => row.symbol), ['spcx_usdt'], reason: plate);
      expect(rows.single.close, isNull);
    }
    expect(await repo.getSymbols(plateId: '8'), isEmpty);
    expect(await repo.getSymbols(plateId: 'missing'), isEmpty);
    expect(local.symbols.last.plates, [7]);
  });

  test('parent matching includes nested descendants but not sibling branches',
      () async {
    final local = _FakeSource(
      symbols: msxRwaFuturesSymbolsFromResponse([
        {
          'symbol': 'nested_usdt',
          'plates': [71],
          'isDisplay': true
        },
        {
          'symbol': 'sibling_usdt',
          'plates': [8],
          'isDisplay': true
        },
      ]),
      plates: [
        CexFuturesPlate(
          id: 1,
          parentId: 0,
          level: 1,
          plate: 'RWA',
          plateCode: 'rwa',
          subPlates: [
            CexFuturesPlate(
              id: 7,
              parentId: 1,
              level: 2,
              plate: 'Child',
              plateCode: 'child',
              subPlates: [
                CexFuturesPlate(
                  id: 71,
                  parentId: 7,
                  level: 3,
                  plate: 'Nested',
                  plateCode: 'nested',
                )
              ],
            ),
            CexFuturesPlate(
              id: 8,
              parentId: 1,
              level: 2,
              plate: 'Sibling',
              plateCode: 'sibling',
            ),
          ],
        ),
      ],
      tickers: const [],
    );
    final repo = MSXRwaFuturesQuotaRepository(
      source: local,
      logoOf: (_) => null,
      convertQuote: (quote, amount) => null,
    );
    expect((await repo.getSymbols(plateId: '1')).map((row) => row.symbol),
        ['nested_usdt', 'sibling_usdt']);
    expect((await repo.getSymbols(plateId: '7')).map((row) => row.symbol),
        ['nested_usdt']);
    expect((await repo.getSymbols(plateId: '8')).map((row) => row.symbol),
        ['sibling_usdt']);
  });

  test('sorts by name, price and change rate, then restores index order',
      () async {
    final symbols =
        await repository.getSymbols(plateId: msxRwaFuturesAllPlateId);

    final byName =
        sortRwaFuturesQuotaList(symbols, MSXQuotaSortTypeEnum.nameUp);
    expect(byName.first.symbol, 'aapl_usdt');
    expect(byName.last.symbol, 'tsla_usdt');

    final byPrice =
        sortRwaFuturesQuotaList(symbols, MSXQuotaSortTypeEnum.lastDown);
    expect(byPrice.first.symbol, 'aapl_usdt');

    final byChange =
        sortRwaFuturesQuotaList(symbols, MSXQuotaSortTypeEnum.crUp);
    expect(byChange.first.symbol, 'tsla_usdt');

    final restored =
        sortRwaFuturesQuotaList(byChange, MSXQuotaSortTypeEnum.none);
    expect(restored.first.symbol, 'nvda_usdt');
  });

  test('list logo uses coin detail spotCoin when the base coin has no logo',
      () async {
    final local = _FakeSource(
      symbols: msxRwaFuturesSymbolsFromResponse([
        {
          'symbol': 'aapl_usdt',
          'baseCoin': 'aapl',
          'spotCoin': 'aapl',
          'quoteCoin': 'usdt',
          'contractType': 'RWA',
          'isDisplay': true,
        },
      ]),
      plates: const [],
      tickers: const [],
      coins: const [
        MSXRwaFuturesCoin(coin: 'AAPL', spotCoin: 'btc'),
      ],
      logos: const {'btc': 'https://spot/btc.png'},
    );
    final localRepository = MSXRwaFuturesQuotaRepository(source: local);
    final symbols = await localRepository.getSymbols(
      plateId: msxRwaFuturesAllPlateId,
    );

    expect(symbols.single.logo, 'https://spot/btc.png');
  });

  test('coin detail parser keeps spotCoin and skips empty coins', () {
    final coins = msxRwaFuturesCoinsFromResponse([
      {
        'coin': 'AAPL',
        'spotCoin': 'btc',
        'actualPrecision': 8,
        'displayPrecision': 2,
      },
      {'coin': ' ', 'spotCoin': 'eth'},
      'bad',
    ]);

    expect(coins, hasLength(1));
    expect(msxRwaFuturesCoinSpotMap(coins), {'aapl': 'btc'});
    expect(
      msxRwaFuturesLogosFromCurrencies({
        'currencies': [
          {'currency': 'BTC', 'logo': 'https://spot/btc.png'},
          {'currency': 'eth', 'logo': ' '},
        ],
      }),
      {'btc': 'https://spot/btc.png'},
    );
  });

  test('symbol list accepts both a raw array and a version wrapper', () {
    final wrapped = msxRwaFuturesSymbolsFromResponse({
      'version': '9',
      'symbols': [
        {'symbol': 'AAPL_USDT', 'contractType': 'RWA'},
      ],
    });

    expect(wrapped.single.symbol, 'AAPL_USDT');
    expect(wrapped.single.isDisplay, isTrue);
    expect(msxRwaFuturesSymbolsFromResponse({'version': '9'}), isEmpty);
  });
}

class _FakeSource implements MSXRwaFuturesMarketSource {
  _FakeSource({
    required this.symbols,
    required this.plates,
    required this.tickers,
    this.coins = const [],
    this.logos = const {},
  });

  final List<MSXFuturesSymbolModel> symbols;
  final List<CexFuturesPlate> plates;
  final List<MSXRwaFuturesTicker> tickers;
  final List<MSXRwaFuturesCoin> coins;
  final Map<String, String> logos;
  int symbolCalls = 0;

  @override
  Future<List<CexFuturesPlate>> fetchPlates() async => plates;

  @override
  Future<List<MSXFuturesSymbolModel>> fetchSymbols() async {
    symbolCalls++;
    return symbols;
  }

  @override
  Future<List<MSXRwaFuturesTicker>> fetchTickers() async => tickers;

  @override
  Future<List<MSXRwaFuturesCoin>> fetchCoins() async => coins;

  @override
  Future<Map<String, String>> fetchLogos() async => logos;
}
