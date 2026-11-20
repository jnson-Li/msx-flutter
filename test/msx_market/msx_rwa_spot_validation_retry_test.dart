
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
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

Map<String, dynamic> _currencies(String version, List<String> coins) => {
      'time': 1,
      'version': version,
      'currencies': [
        for (var i = 0; i < coins.length; i++)
          {
            'id': i + 1,
            'currency': coins[i],
            'logo': 'https://x/${coins[i]}.png'
          },
      ],
    };

/// 板块、24h、开盘价立即返回；目录与币种走真实实现，覆盖被修复的代码路径。
class _Source extends MSXRwaSpotHttpMarketSource {
  _Source(MSXSpotMarketConfigRepository directory, MSXRwaCurrencyCache cache)
      : super(configRepository: directory, currencyCache: cache);

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];
}

MSXSpotMarketConfigRepository _directory(
  _MemoryStore storage,
  Future<MSXSpotMarketConfigVersion> Function(String? version) loader,
) {
  final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
  store.save(
      MSXSpotMarketConfigVersion(version: 'v1', symbols: [_market('aapl')]));
  return MSXSpotMarketConfigRepository.rwa(
      loader: loader, store: store, scope: () => 'h|en');
}

MSXRwaCurrencyCache _currencyCache(
  _MemoryStore storage,
  Future<dynamic> Function(String? version) fetch,
) =>
    MSXRwaCurrencyCache(
      assetType: 1,
      store: MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en'),
      scope: () => 'h|en',
      fetch: fetch,
    );

Future<void> _settle() async {
  for (var i = 0; i < 4; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('后台目录校验失败后重试', () {
    test('第一次后台校验失败：之后的非强制加载会重新校验，成功后不再重复', () async {
      final storage = _MemoryStore();
      var calls = 0;
      final directory = _directory(storage, (version) async {
        calls++;
        if (calls == 1) throw StateError('offline');
        return MSXSpotMarketConfigVersion(
            version: 'v2', symbols: [_market('nvda')]);
      });
      final cache = _currencyCache(
          _MemoryStore(), (_) async => _currencies('v1', ['aapl']));
      final repo = MSXRwaSpotQuotaRepository(source: _Source(directory, cache));

      // 首次：本地目录先放出快照，后台校验失败。
      final first = await repo.load();
      await _settle();
      expect(first.symbols.map((e) => e.symbol), ['aapl_usdt']);
      expect(calls, 1);

      // 第二次非强制加载：快照已存在，但上次校验没成功，必须重试。
      final second = await repo.load();
      await _settle();
      expect(calls, 2, reason: '校验失败后下一次加载应当重新校验');
      // 重试在后台进行：这一次放出的仍是已安装的旧快照，不会因此阻塞。
      expect(second.symbols.map((e) => e.symbol), ['aapl_usdt']);
      // 重试成功后目录变化，下一次读取使用新目录。
      expect((await repo.load()).symbols.map((e) => e.symbol), ['nvda_usdt']);

      // 校验成功后不再重复请求。
      final callsAfterSuccess = calls;
      await repo.load();
      await _settle();
      expect(calls, callsAfterSuccess);
    });

    test('校验一直成功时不会额外重试', () async {
      final storage = _MemoryStore();
      var calls = 0;
      final directory = _directory(storage, (version) async {
        calls++;
        return MSXSpotMarketConfigVersion(version: 'v1', symbols: []);
      });
      final cache = _currencyCache(
          _MemoryStore(), (_) async => _currencies('v1', ['aapl']));
      final repo = MSXRwaSpotQuotaRepository(source: _Source(directory, cache));

      await repo.load();
      await _settle();
      await repo.load();
      await _settle();
      await repo.load();
      await _settle();

      expect(calls, 1);
    });
  });

  group('币种版本校验失败时用本地币种兜底', () {
    test('校验请求失败但本地有落盘币种：返回本地币种而不是整体失败', () async {
      final coinStorage = _MemoryStore();
      MSXRwaCurrencyStore(storage: coinStorage, scope: () => 'h|en')
          .save(1, _currencies('v1', ['aapl', 'tsla']));
      final cache =
          _currencyCache(coinStorage, (_) async => throw StateError('offline'));
      final directory = _directory(_MemoryStore(),
          (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      final source = _Source(directory, cache);

      final currencies = await source.fetchCurrencies();

      expect(currencies.keys, containsAll(['aapl', 'tsla']));
    });

    test('校验失败且本地没有币种：继续抛出，保留原有回退路径', () async {
      final cache = _currencyCache(
          _MemoryStore(), (_) async => throw StateError('offline'));
      final directory = _directory(_MemoryStore(),
          (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      final source = _Source(directory, cache);

      await expectLater(source.fetchCurrencies(), throwsStateError);
    });
  });
}
