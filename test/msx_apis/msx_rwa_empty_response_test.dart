import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

class _MemoryStorage implements MSXRwaDirectoryStorage {
  final values = <String, String>{};
  int writes = 0;

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) {
    writes++;
    values[key] = value;
  }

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

MSXRwaDirectoryStore _dirStore(_MemoryStorage s) =>
    MSXRwaDirectoryStore(storage: s, scope: () => 'h|en');

MSXRwaCurrencyStore _curStore(_MemoryStorage s) =>
    MSXRwaCurrencyStore(storage: s, scope: () => 'h|en');

void _seedDirectory(_MemoryStorage s) => _dirStore(s).save(
    MSXSpotMarketConfigVersion(version: 'v1', symbols: [_market('aapl')]));

void _seedCurrencies(_MemoryStorage s) =>
    _curStore(s).save(1, _currencies('v1', ['aapl']));

MSXSpotMarketConfigRepository _directory(
  _MemoryStorage s,
  Future<MSXSpotMarketConfigVersion> Function(String? v) loader,
) =>
    MSXSpotMarketConfigRepository.rwa(
      loader: loader,
      store: _dirStore(s),
      scope: () => 'h|en',
    );

MSXRwaCurrencyCache _cache(
  _MemoryStorage s,
  Future<dynamic> Function(String? v) fetch,
) =>
    MSXRwaCurrencyCache(
      assetType: 1,
      store: _curStore(s),
      fetch: fetch,
      scope: () => 'h|en',
    );

void main() {
  group('目录:异常空响应不能清掉有效缓存', () {
    test('新版本带空列表：内存、版本和磁盘保持旧目录，并向调用方报失败', () async {
      final storage = _MemoryStorage();
      _seedDirectory(storage);
      final directory = _directory(
        storage,
        (_) async => MSXSpotMarketConfigVersion(version: 'v2', symbols: []),
      );

      await expectLater(
          directory.loadRwaDirectory(refresh: true), throwsStateError);

      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
      expect(_dirStore(storage).load()?.version, 'v1');
    });

    test('新版本带空列表：不会被标成新鲜，下一次非强制读取仍会重新校验', () async {
      final storage = _MemoryStorage();
      _seedDirectory(storage);
      final versions = <String?>[];
      final directory = _directory(storage, (v) async {
        versions.add(v);
        return versions.length == 1
            ? MSXSpotMarketConfigVersion(version: 'v2', symbols: [])
            : MSXSpotMarketConfigVersion(version: 'v1', symbols: []);
      });

      await expectLater(directory.loadRwaDirectory(), throwsStateError);
      await directory.loadRwaDirectory();

      expect(versions.length, 2, reason: '失败那次不能让 30 秒新鲜期生效');
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
    });

    test('没有本地目录时，新版本带空列表同样报失败，不产生"成功但为空"', () async {
      final storage = _MemoryStorage();
      final directory = _directory(
        storage,
        (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []),
      );

      await expectLater(directory.loadRwaDirectory(), throwsStateError);

      expect(directory.peekAllMarketConfig(), isEmpty);
      expect(storage.writes, 0);
    });

    test('同版本省略目录仍是合法的"无更新"，保留本地目录且不报错', () async {
      final storage = _MemoryStorage();
      _seedDirectory(storage);
      final directory = _directory(
        storage,
        (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []),
      );

      final result = await directory.loadRwaDirectory();

      expect(result.map((e) => e.symbol), ['aapl_usdt']);
    });

    test('新版本带完整目录：正常替换内存并落盘', () async {
      final storage = _MemoryStorage();
      _seedDirectory(storage);
      final directory = _directory(
        storage,
        (_) async => MSXSpotMarketConfigVersion(
          version: 'v2',
          symbols: [_market('nvda')],
        ),
      );

      await directory.loadRwaDirectory(refresh: true);

      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['nvda_usdt']);
      expect(_dirStore(storage).load()?.version, 'v2');
    });

    test('新版本只带无效条目（全部缺 symbol）：当作异常，保留旧目录', () async {
      final storage = _MemoryStorage();
      _seedDirectory(storage);
      final directory = _directory(
        storage,
        (_) async => MSXSpotMarketConfigVersion(
          version: 'v2',
          symbols: [MSXSpotMarketConfig(baseCurrency: 'x')],
        ),
      );

      await expectLater(
          directory.loadRwaDirectory(refresh: true), throwsStateError);

      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
    });
  });

  group('币种:异常空响应不能清掉有效缓存', () {
    test('新版本带空列表：内存、版本和磁盘保持旧币种，并向调用方报失败', () async {
      final storage = _MemoryStorage();
      _seedCurrencies(storage);
      final cache = _cache(storage, (_) async => _currencies('v2', []));

      await expectLater(cache.load(), throwsStateError);

      expect(cache.peek().keys, ['aapl']);
      expect(_curStore(storage).load(1)?.version, 'v1');
    });

    test('新版本带空列表后，下一次请求仍带旧版本去校验', () async {
      final storage = _MemoryStorage();
      _seedCurrencies(storage);
      final versions = <String?>[];
      final cache = _cache(storage, (v) async {
        versions.add(v);
        return versions.length == 1
            ? _currencies('v2', [])
            : _currencies('v1', []);
      });

      await expectLater(cache.load(), throwsStateError);
      final second = await cache.load();

      expect(versions, ['v1', 'v1']);
      expect(second.keys, ['aapl']);
    });

    test('没有本地币种时，新版本带空列表报失败而不是返回空表', () async {
      final storage = _MemoryStorage();
      final cache = _cache(storage, (_) async => _currencies('v1', []));

      await expectLater(cache.load(), throwsStateError);

      expect(cache.peek(), isEmpty);
      expect(storage.writes, 0);
    });

    test('同版本省略币种仍是合法的"无更新"，保留本地币种', () async {
      final storage = _MemoryStorage();
      _seedCurrencies(storage);
      final cache = _cache(storage, (_) async => _currencies('v1', []));

      final result = await cache.load();

      expect(result.keys, ['aapl']);
    });

    test('新版本带完整币种：正常替换并落盘', () async {
      final storage = _MemoryStorage();
      _seedCurrencies(storage);
      final cache = _cache(storage, (_) async => _currencies('v2', ['nvda']));

      final result = await cache.load();

      expect(result.keys, ['nvda']);
      expect(_curStore(storage).load(1)?.version, 'v2');
    });

    test('币种全部缺名称的新版本：当作异常，保留旧币种', () async {
      final storage = _MemoryStorage();
      _seedCurrencies(storage);
      final cache = _cache(
          storage,
          (_) async => {
                'version': 'v2',
                'currencies': [
                  {'id': 1, 'logo': 'x'}
                ],
              });

      await expectLater(cache.load(), throwsStateError);

      expect(cache.peek().keys, ['aapl']);
    });
  });
}
