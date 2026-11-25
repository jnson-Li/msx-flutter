import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_futures_symbol_parser.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';

const _rwa = MSXKlineMarketType.rwaFutures;
const _ordinary = MSXKlineMarketType.uType;

MSXFuturesSymbolModel _symbol({int precision = 2}) =>
    MSXFuturesSymbolModel.fromMap({
      'symbol': 'aapl_usdt',
      'contractType': 'PERPETUAL',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'pricePrecision': precision,
    });

void main() {
  // 真实 Repository 配合内存加载器验证跨入口共享行为，不访问网络或原生缓存。
  // 行情源、交易页 load 与独立详情 resolve 应复用同一个市场请求和模型快照。
  test('market, trade and detail entries share one in-flight RWA load',
      () async {
    final pending = Completer<List<MSXFuturesSymbolModel>>();
    var calls = 0;
    final repository = MSXFuturesMarketDataRepository(loader: (market) {
      expect(market, _rwa);
      calls++;
      return pending.future;
    });
    final source = MSXRwaFuturesHttpMarketSource(configRepository: repository);
    final market = source.fetchSymbols();
    final trade = repository.load(_rwa, refresh: true);
    final detail = repository.resolve(_rwa, 'aapl_usdt');
    final config = _symbol();
    expect(calls, 1);
    pending.complete([config]);

    expect((await market).single, same(config));
    expect((await trade).single, same(config));
    expect(await detail, same(config));
    expect(repository.symbol(_rwa, 'aapl_usdt'), same(config));
    expect(repository.peek(_ordinary), isEmpty);
    await repository.load(_rwa);
    expect(calls, 1);
  });

  for (final market in [_ordinary, MSXKlineMarketType.cType, _rwa]) {
    test(
        'directory ${market.name} shares TTL, replaces removed symbols and retries',
        () async {
      var now = DateTime(2026);
      var calls = 0;
      var fail = false;
      var symbols = [_symbol()];
      final repository = MSXFuturesMarketDataRepository(
          clock: () => now,
          loader: (_) async {
            calls++;
            if (fail) throw StateError('offline');
            return symbols;
          });
      await repository.load(market);
      await repository.resolve(market, 'aapl_usdt');
      expect(calls, 1);
      now = now.add(const Duration(seconds: 30));
      fail = true;
      await expectLater(repository.load(market), throwsStateError);
      expect(repository.peek(market).single.symbol, 'aapl_usdt');
      fail = false;
      symbols = [];
      expect(await repository.load(market), isEmpty);
      expect(repository.peek(market), isEmpty);
      expect(calls, 3);
    });
  }

  test('market refresh replaces the configuration visible to trade and detail',
      () async {
    var calls = 0;
    final repository = MSXFuturesMarketDataRepository(loader: (_) async {
      calls++;
      return [_symbol(precision: calls)];
    });
    final source = MSXRwaFuturesHttpMarketSource(configRepository: repository);
    await repository.load(_rwa);
    expect(repository.symbol(_rwa, 'aapl_usdt')!.pricePrecision, 1);
    await source.fetchSymbols(refresh: true);
    expect((await repository.resolve(_rwa, 'aapl_usdt'))!.pricePrecision, 2);
    expect(calls, 2);
  });

  test('failed refresh preserves shared snapshot and can be retried', () async {
    var fail = false;
    final config = _symbol();
    final repository = MSXFuturesMarketDataRepository(loader: (_) async {
      if (fail) throw StateError('offline');
      return [config];
    });
    final source = MSXRwaFuturesHttpMarketSource(configRepository: repository);
    await source.fetchSymbols();
    fail = true;
    await expectLater(source.fetchSymbols(refresh: true), throwsStateError);
    expect(repository.symbol(_rwa, 'aapl_usdt'), same(config));
    expect(await repository.resolve(_rwa, 'aapl_usdt'), same(config));
    fail = false;
    expect((await source.fetchSymbols()).single, same(config));
  });

  test('shared source never overwrites ordinary or demo configuration',
      () async {
    final repository = MSXFuturesMarketDataRepository(loader: (market) async {
      return [_symbol(precision: market == _rwa ? 3 : 8)];
    });
    const demo = MSXKlineMarketType.simUType;
    await repository.load(_ordinary);
    await repository.load(demo);
    final source = MSXRwaFuturesHttpMarketSource(configRepository: repository);
    await source.fetchSymbols();
    expect(repository.symbol(_rwa, 'aapl_usdt')!.pricePrecision, 3);
    expect(repository.symbol(_ordinary, 'aapl_usdt')!.pricePrecision, 8);
    expect(repository.symbol(demo, 'aapl_usdt')!.pricePrecision, 8);
  });

  for (final wrapped in [false, true]) {
    test(
        'shared parser preserves RWA switch and precision rules wrapped=$wrapped',
        () {
      final raw = [
        {
          'symbol': 'aapl_usdt',
          'contractType': 'PERPETUAL',
          'contractSize': '0.001',
          'tradeSwitch': 1,
          'openSwitch': 'true',
          'isCollection': '0',
          'isOpenApi': false,
        },
        {'symbol': 'hidden_usdt', 'isDisplay': '0'},
        null,
      ];
      final configs = msxRwaFuturesSymbolsFromResponse(
          wrapped ? {'symbols': raw, 'version': '1'} : raw);
      expect(configs, hasLength(2));
      final config = configs.first;
      expect(config.symbol, 'aapl_usdt');
      expect(config.contractSizeString, '0.001');
      expect(config.contractType, 'PERPETUAL');
      expect(config.tradeSwitch, isTrue);
      expect(config.openSwitch, isTrue);
      expect(config.isCollection, isFalse);
      expect(config.isOpenApi, isFalse);
      expect(config.isDisplay, isTrue);
      expect(configs.last.isDisplay, isFalse);
    });
  }
}
