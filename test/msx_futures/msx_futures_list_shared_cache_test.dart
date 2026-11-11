import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_common/msx_string_extension.dart';

MSXFuturesTicker _quote(String value) => MSXFuturesTicker.fromJson(
    {'s': 'aapl_usdt', 'c': value, 'r': '0.58', 'v': '100'},
    applyOpenPrice: false);

// 使用真实 RWA HTTP 源和列表仓库，只隔离网络加载器及与本次无关的板块、图标接口。
class _Source extends MSXRwaFuturesHttpMarketSource {
  _Source(MSXFuturesMarketDataRepository configs, MSXFuturesTickerStore tickers)
      : super(configRepository: configs, tickerStore: tickers);

  int plateCalls = 0;
  @override
  Future<List<CexFuturesPlate>> fetchPlates() async {
    plateCalls++;
    return [];
  }

  @override
  Future<List<MSXRwaFuturesCoin>> fetchCoins() async => [];
  @override
  Future<Map<String, String>> fetchLogos() async => {};
}

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  // 普通/RWA 币对排序允许近似相等；可区分的排序键遵守升降序，模型原值不能被改写。
  for (final values in [
    ['0.58', '0.59'],
    ['0.000000000000000000000000000001', '0.000000000000000000000000000002'],
    ['100000000000000000000000000001', '100000000000000000000000000002'],
    ['0.58', '0.580000000000000001'],
  ]) {
    for (final type in [
      MSXQuotaSortTypeEnum.volUp,
      MSXQuotaSortTypeEnum.volDown,
      MSXQuotaSortTypeEnum.lastUp,
      MSXQuotaSortTypeEnum.lastDown,
      MSXQuotaSortTypeEnum.crUp,
      MSXQuotaSortTypeEnum.crDown
    ]) {
      test('普通/RWA 近似展示排序 ${values.first} ${type.name}', () async {
        MSXFuturesQuotaListBean row(String id, String value) =>
            MSXFuturesQuotaListBean(
                symbol: id,
                realClose: value,
                realCr: value,
                vol: value,
                deliveryDate: 0,
                labels: []);
        final ascending = [
          MSXQuotaSortTypeEnum.volUp,
          MSXQuotaSortTypeEnum.lastUp,
          MSXQuotaSortTypeEnum.crUp
        ].contains(type);
        final input = [row('high', values.last), row('low', values.first)];
        final expected = ascending ? ['low', 'high'] : ['high', 'low'];
        final ordinary = await MSXFuturesQuotaRepo()
            .sortFuturesQuotaList(List.of(input), type, false);
        final rwa = sortRwaFuturesQuotaList(input, type);
        final tied = double.parse(values.first) == double.parse(values.last);
        for (final result in [ordinary, rwa]) {
          expect(
              result.map((row) => row.symbol),
              tied
                  ? unorderedEquals(['low', 'high'])
                  : orderedEquals(expected));
          expect({for (final row in result) row.symbol: row.realClose},
              {'low': values.first, 'high': values.last});
          expect({for (final row in result) row.symbol: row.realCr},
              {'low': values.first, 'high': values.last});
          expect({for (final row in result) row.symbol: row.vol},
              {'low': values.first, 'high': values.last});
        }
      });
    }
  }
  for (final raw in ['', 'bad', 'NaN', 'Infinity', '-Infinity', '1e999']) {
    for (final type in [
      MSXQuotaSortTypeEnum.volUp,
      MSXQuotaSortTypeEnum.volDown,
      MSXQuotaSortTypeEnum.lastUp,
      MSXQuotaSortTypeEnum.lastDown,
      MSXQuotaSortTypeEnum.crUp,
      MSXQuotaSortTypeEnum.crDown
    ]) {
      test('普通/RWA 非有限及非法排序键按零值处理 $raw ${type.name}', () async {
        MSXFuturesQuotaListBean row(String id, String value) =>
            MSXFuturesQuotaListBean(
                symbol: id,
                realClose: value,
                realCr: value,
                vol: value,
                deliveryDate: 0,
                labels: []);
        final input = [row('invalid', raw), row('negative', '-0.1')];
        final ascending = [
          MSXQuotaSortTypeEnum.volUp,
          MSXQuotaSortTypeEnum.lastUp,
          MSXQuotaSortTypeEnum.crUp
        ].contains(type);
        final expected =
            ascending ? ['negative', 'invalid'] : ['invalid', 'negative'];
        final ordinary = await MSXFuturesQuotaRepo()
            .sortFuturesQuotaList(List.of(input), type, false);
        for (final rows in [ordinary, sortRwaFuturesQuotaList(input, type)]) {
          expect(rows.map((row) => row.symbol), expected);
          expect(
              rows.firstWhere((row) => row.symbol == 'invalid').realClose, raw);
        }
      });
    }
  }

  test('涨跌幅展示保持 Decimal 百分比规则', () {
    expect('0.58'.getPercentValue(), '58.00');
    expect(msxRwaFuturesFormatChange('0.58'), '+58.00%');
  });

  test('普通合约两个 Repository 入口复用同一 HTTP 并读取 WS 最新值', () async {
    var calls = 0;
    final pending = Completer<List<MSXFuturesTicker>>();
    final store = MSXFuturesTickerStore(loader: (_) {
      calls++;
      return pending.future;
    });
    final home = MSXFuturesQuotaRepo(tickerStore: store);
    final market = MSXFuturesQuotaRepo(tickerStore: store);
    final first = home.obtainFuturesTickersFromCache(typeApi: 'future-u');
    final second = market.obtainFuturesTickers(typeApi: 'future-u');
    expect(calls, 1);
    pending.complete([_quote('100.000000000000000001')]);
    expect((await first)!.single.close, '100.000000000000000001');
    expect((await second)!.single.close, '100.000000000000000001');
    store.update(MSXKlineMarketType.uType, [_quote('110')]);
    expect(
        (await market.obtainFuturesTickers(typeApi: 'future-u'))!.single.close,
        '110');
    expect(calls, 1);
  });

  test('RWA 首页、行情与交易目录顺序访问不重复 HTTP，强制刷新更新共同快照', () async {
    var configCalls = 0;
    var tickerCalls = 0;
    final configs = MSXFuturesMarketDataRepository(loader: (_) async {
      configCalls++;
      return [
        MSXFuturesSymbolModel.fromMap({
          'symbol': 'aapl_usdt',
          'contractType': 'RWA',
          'isDisplay': true,
          'baseCoin': 'aapl',
          'quoteCoin': 'usdt',
          'pricePrecision': 2,
        })
      ];
    });
    final store = MSXFuturesTickerStore(loader: (_) async {
      tickerCalls++;
      return [_quote('$tickerCalls')];
    });
    final source = _Source(configs, store);
    final repository = MSXRwaFuturesQuotaRepository(
        source: source, convertQuote: (_, value) => value);
    await configs.load(MSXKlineMarketType.rwaFutures);
    final home = await repository.getSymbols(plateId: msxRwaFuturesAllPlateId);
    await repository.getPlates(allTabName: '全部');
    await source.fetchSymbols();
    expect(home.single.realClose, '1');
    expect(configCalls, 1);
    expect(tickerCalls, 1);
    store.update(MSXKlineMarketType.rwaFutures, [_quote('110')]);
    final drawer =
        await repository.getSymbols(plateId: msxRwaFuturesAllPlateId);
    expect(drawer.single.realClose, '110');
    expect(tickerCalls, 1);
    await repository.load(force: true);
    expect(configCalls, 2);
    expect(tickerCalls, 2);
    expect(source.latestTickers.single.close, '2');
  });

  test('RWA 同时下拉刷新合并目录、行情和板块请求，返回后允许再次刷新', () async {
    var calls = 0;
    final pending = Completer<List<MSXFuturesTicker>>();
    final configs = MSXFuturesMarketDataRepository(loader: (_) async => []);
    final store = MSXFuturesTickerStore(loader: (_) {
      calls++;
      return pending.future;
    });
    final source = _Source(configs, store);
    final repository = MSXRwaFuturesQuotaRepository(source: source);
    final first = repository.load(force: true);
    final second = repository.load(force: true);
    final third = repository.load();
    pending.complete([_quote('1')]);
    await Future.wait([first, second, third]);
    expect(calls, 1);
    expect(source.plateCalls, 1);
    await repository.load(force: true);
    expect(calls, 2);
    expect(source.plateCalls, 2);
  });

  test('RWA 快照到期重新请求目录与行情', () async {
    var now = DateTime(2026);
    var calls = 0;
    final configs = MSXFuturesMarketDataRepository(
        clock: () => now, loader: (_) async => []);
    final store = MSXFuturesTickerStore(
        clock: () => now,
        loader: (_) async {
          calls++;
          return [];
        });
    final source = _Source(configs, store);
    final repository =
        MSXRwaFuturesQuotaRepository(source: source, clock: () => now);
    await repository.load();
    await repository.load();
    expect(calls, 1);
    now = now.add(const Duration(seconds: 30));
    await repository.load();
    expect(calls, 2);
    expect(source.plateCalls, 2);
  });
}
