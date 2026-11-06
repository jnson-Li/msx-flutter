import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';

void main() {
  test('行情先拉取时交易首屏复用同一请求和配置', () async {
    final response = Completer<MSXSpotMarketConfigVersion>();
    var calls = 0;
    final config = MSXSpotMarketConfig(symbol: 'aapl_usdt');
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (_) {
        calls++;
        return response.future;
      },
    );
    final market = MSXRwaSpotHttpMarketSource(configRepository: directory);

    final home = market.fetchSymbols();
    final trade = directory.ensureMarketConfigReady();
    expect(calls, 1);
    response.complete(MSXSpotMarketConfigVersion(symbols: [config]));
    await trade;
    expect((await home).single, same(config));
    expect(directory.peekSpotMarketConfig(symbol: 'aapl_usdt'), same(config));
    await directory.ensureMarketConfigReady();
    expect(calls, 1);
  });

  test('交易预热可供行情复用，30 秒后带版本检查目录', () async {
    var now = DateTime(2026, 11, 6);
    final versions = <String?>[];
    final config = MSXSpotMarketConfig(symbol: 'aapl_usdt');
    final directory = MSXSpotMarketConfigRepository.rwa(
      clock: () => now,
      loader: (version) async {
        versions.add(version);
        return MSXSpotMarketConfigVersion(
          version: 'v1',
          symbols: version == null ? [config] : [],
        );
      },
    );
    final market = MSXRwaSpotHttpMarketSource(configRepository: directory);

    await directory.ensureMarketConfigReady();
    expect((await market.fetchSymbols()).single, same(config));
    now = now.add(const Duration(seconds: 30));
    expect((await market.fetchSymbols()).single, same(config));
    expect(versions, [null, 'v1']);
  });

  test('显式刷新期间首屏仍可读取有效缓存，刷新结果供两端使用', () async {
    final response = Completer<MSXSpotMarketConfigVersion>();
    final config = MSXSpotMarketConfig(symbol: 'aapl_usdt');
    final refreshed = MSXSpotMarketConfig(symbol: 'nvda_usdt');
    final versions = <String?>[];
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (version) async {
        versions.add(version);
        if (versions.length > 1) return response.future;
        return MSXSpotMarketConfigVersion(version: 'v1', symbols: [config]);
      },
    );
    final market = MSXRwaSpotHttpMarketSource(configRepository: directory);
    await market.fetchSymbols();

    final pull = market.fetchSymbols(refresh: true);
    await directory.ensureMarketConfigReady();
    expect(directory.peekAllMarketConfig().single, same(config));
    final retry = directory.getSpotMarketConfigFromApi();
    response.complete(MSXSpotMarketConfigVersion(symbols: [refreshed]));

    expect((await pull).single, same(refreshed));
    expect((await retry).single, same(refreshed));
    expect((await market.fetchSymbols()).single, same(refreshed));
    expect(versions, [null, null]);
  });

  test('刷新失败保留上次配置，后续刷新可以恢复', () async {
    var calls = 0;
    final config = MSXSpotMarketConfig(symbol: 'aapl_usdt');
    final recovered = MSXSpotMarketConfig(symbol: 'nvda_usdt');
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (_) async {
        calls++;
        if (calls == 2) throw StateError('offline');
        return MSXSpotMarketConfigVersion(
          symbols: [calls == 1 ? config : recovered],
        );
      },
    );
    final market = MSXRwaSpotHttpMarketSource(configRepository: directory);

    await market.fetchSymbols();
    await expectLater(market.fetchSymbols(refresh: true), throwsStateError);
    expect(directory.peekAllMarketConfig().single, same(config));
    expect(
        (await directory.getSpotMarketConfigFromApi()).single, same(recovered));
  });

  test('首页重读已有行情快照时使用交易侧更新的共享目录', () async {
    final old = _market('aapl');
    final current = _market('nvda');
    var calls = 0;
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (_) async => MSXSpotMarketConfigVersion(
        symbols: [++calls == 1 ? old : current],
      ),
    );
    final source = _HomeSource(directory);
    final home = MSXRwaSpotQuotaRepository(source: source);
    final first = await home.load();
    expect(first.symbols.single, same(old));

    await directory.getSpotMarketConfigFromApi();
    final reopened = await home.load();

    expect(reopened.symbols.single, same(current));
    expect(reopened.tickers, same(first.tickers));
    expect(source.tickerRequests, 1);
    expect(calls, 2);
  });

  test('交易首屏先用过期目录，同时合并后台刷新，失败后继续复用', () async {
    var now = DateTime(2026, 11, 6);
    final old = _market('aapl');
    final updated = _market('nvda');
    final failed = Completer<MSXSpotMarketConfigVersion>();
    final refresh = Completer<MSXSpotMarketConfigVersion>();
    final versions = <String?>[];
    final directory = MSXSpotMarketConfigRepository.rwa(
      clock: () => now,
      loader: (version) async {
        versions.add(version);
        if (versions.length == 1) {
          return MSXSpotMarketConfigVersion(version: 'v1', symbols: [old]);
        }
        return versions.length == 2 ? failed.future : refresh.future;
      },
    );
    await directory.ensureMarketConfigReady();
    now = now.add(const Duration(seconds: 30));

    var bound = false;
    final first = directory.ensureMarketConfigReady().then((_) => bound = true);
    await Future<void>.delayed(Duration.zero);
    expect(bound, isTrue);
    expect(directory.peekAllMarketConfig().single, same(old));
    await first;

    final firstRefresh = directory.loadRwaDirectory();
    final failure = expectLater(firstRefresh, throwsStateError);
    failed.completeError(StateError('offline'));
    await failure;
    expect(directory.peekAllMarketConfig().single, same(old));

    await Future.wait([
      directory.ensureMarketConfigReady(),
      directory.ensureMarketConfigReady(),
    ]);
    expect(versions, [null, 'v1', 'v1']);
    final joined = directory.loadRwaDirectory();
    refresh.complete(
        MSXSpotMarketConfigVersion(version: 'v2', symbols: [updated]));
    expect((await joined).single, same(updated));
    expect(directory.peekAllMarketConfig().single, same(updated));
  });
}

MSXSpotMarketConfig _market(String base) => MSXSpotMarketConfig(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

class _HomeSource extends MSXRwaSpotHttpMarketSource {
  _HomeSource(MSXSpotMarketConfigRepository directory)
      : super(configRepository: directory);

  int tickerRequests = 0;

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async {
    tickerRequests++;
    return [];
  }

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async => {};
}
