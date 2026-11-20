import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

/// 内存里的落盘实现，不依赖原生 MMKV。
class _MemoryStore implements MSXRwaDirectoryStorage {
  final values = <String, String>{};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;

  @override
  void remove(String key) => values.remove(key);
}

MSXSpotMarketConfig _market(String base) => MSXSpotMarketConfig(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

/// 可控的行情源：每一路都能单独挂起、完成或失败，用来验证"各路就绪先发"。
class _Source extends MSXRwaSpotHttpMarketSource {
  _Source(MSXSpotMarketConfigRepository directory)
      : super(configRepository: directory);

  Completer<List<CexSpotPlate>> plates = Completer();
  Completer<List<MSXRwaSpotTicker>> tickers = Completer();
  Completer<List<MSXOpenPriceBean>> openPrices = Completer();
  Completer<Map<String, MSXCurrencyConfig>> currencies = Completer();

  @override
  Future<List<CexSpotPlate>> fetchPlates() => plates.future;

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() => tickers.future;

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() => openPrices.future;

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() => currencies.future;

  void completeAll() {
    if (!plates.isCompleted) plates.complete([]);
    if (!tickers.isCompleted) tickers.complete([]);
    if (!openPrices.isCompleted) openPrices.complete([]);
    if (!currencies.isCompleted) currencies.complete({});
  }
}

/// 构造"本地已有目录"的仓库：先落盘一份旧目录，再创建仓库去恢复它。
MSXSpotMarketConfigRepository _directoryWithLocal(
  _MemoryStore storage,
  Future<MSXSpotMarketConfigVersion> Function(String? version) loader,
) {
  final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
  return MSXSpotMarketConfigRepository.rwa(loader: loader, store: store);
}

void _seedLocal(_MemoryStore storage, List<MSXSpotMarketConfig> symbols) {
  MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en')
      .save(MSXSpotMarketConfigVersion(version: 'v1', symbols: symbols));
}

void main() {
  group('RWA 现货行情：有本地目录时各路就绪先发', () {
    test('版本校验还没返回，其余四路到齐即可放出快照，列表先用本地目录', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final check = Completer<MSXSpotMarketConfigVersion>();
      final directory = _directoryWithLocal(storage, (_) => check.future);
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      final loading = repo.load();
      var done = false;
      loading.then((_) => done = true);
      source.completeAll();
      await Future<void>.delayed(Duration.zero);

      // 版本校验仍挂起，但快照已经可用。
      expect(done, isTrue);
      expect((await loading).symbols.map((e) => e.symbol), ['aapl_usdt']);
      check.complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
    });

    test('后台校验发现目录变化后，下次读取使用新目录', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final check = Completer<MSXSpotMarketConfigVersion>();
      final directory = _directoryWithLocal(storage, (_) => check.future);
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      source.completeAll();
      final first = await repo.load();
      expect(first.symbols.map((e) => e.symbol), ['aapl_usdt']);

      check.complete(MSXSpotMarketConfigVersion(
        version: 'v2',
        symbols: [_market('nvda')],
      ));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final second = await repo.load();
      expect(second.symbols.map((e) => e.symbol), ['nvda_usdt']);
    });

    test('后台校验发现目录变化时通知监听者，页面可据此重读', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final check = Completer<MSXSpotMarketConfigVersion>();
      final directory = _directoryWithLocal(storage, (_) => check.future);
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);
      var notified = 0;
      repo.addDirectoryChangedListener(() => notified++);

      source.completeAll();
      await repo.load();
      expect(notified, 0);
      check.complete(MSXSpotMarketConfigVersion(
        version: 'v2',
        symbols: [_market('nvda')],
      ));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(notified, 1);
    });

    test('版本一致时不通知监听者，避免无意义的整表刷新', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final directory = _directoryWithLocal(storage,
          (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);
      var notified = 0;
      repo.addDirectoryChangedListener(() => notified++);

      source.completeAll();
      await repo.load();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(notified, 0);
    });

    test('后台校验失败不影响已放出的快照，也不抛到调用方', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final directory = _directoryWithLocal(
          storage, (_) async => throw StateError('offline'));
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      source.completeAll();
      final snapshot = await repo.load();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(snapshot.symbols.map((e) => e.symbol), ['aapl_usdt']);
      expect((await repo.load()).symbols.map((e) => e.symbol), ['aapl_usdt']);
    });

    test('其余四路没到齐时仍然等待，不会提前放出缺行情的快照', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final directory = _directoryWithLocal(storage,
          (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      var done = false;
      repo.load().then((_) => done = true);
      source.plates.complete([]);
      source.openPrices.complete([]);
      source.currencies.complete({});
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      source.tickers.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(done, isTrue);
    });
  });

  group('RWA 现货行情：没有本地目录时行为不变', () {
    test('必须等目录返回才放出快照，校验失败时整体失败', () async {
      final storage = _MemoryStore();
      final check = Completer<MSXSpotMarketConfigVersion>();
      final directory = _directoryWithLocal(storage, (_) => check.future);
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      var done = false;
      final loading = repo.load();
      loading.then((_) => done = true, onError: (_) => done = true);
      source.completeAll();
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      check.completeError(StateError('offline'));
      await expectLater(loading, throwsStateError);
    });

    test('目录返回后快照带完整目录', () async {
      final storage = _MemoryStore();
      final directory = _directoryWithLocal(
        storage,
        (_) async => MSXSpotMarketConfigVersion(
          version: 'v1',
          symbols: [_market('aapl'), _market('tsla')],
        ),
      );
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      source.completeAll();
      final snapshot = await repo.load();

      expect(snapshot.symbols.map((e) => e.symbol),
          containsAll(['aapl_usdt', 'tsla_usdt']));
    });
  });

  group('RWA 现货行情：强制刷新仍然等完整目录', () {
    test('force=true 拉全量，不使用先发路径', () async {
      final storage = _MemoryStore();
      _seedLocal(storage, [_market('aapl')]);
      final versions = <String?>[];
      final full = Completer<MSXSpotMarketConfigVersion>();
      final directory = _directoryWithLocal(storage, (version) {
        versions.add(version);
        return full.future;
      });
      final source = _Source(directory);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      var done = false;
      final loading = repo.load(force: true);
      loading.then((_) => done = true);
      source.completeAll();
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      full.complete(MSXSpotMarketConfigVersion(
        version: 'v2',
        symbols: [_market('nvda')],
      ));
      expect((await loading).symbols.map((e) => e.symbol), ['nvda_usdt']);
      expect(versions, [null]);
    });
  });
}
