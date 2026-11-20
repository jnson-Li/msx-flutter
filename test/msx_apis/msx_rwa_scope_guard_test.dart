import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 内存落盘实现，可让 remove 抛错，模拟存储异常。
class _MemoryStorage implements MSXRwaDirectoryStorage {
  final values = <String, String>{};
  int writes = 0;
  bool removeThrows = false;

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) {
    writes++;
    values[key] = value;
  }

  @override
  void remove(String key) {
    if (removeThrows) throw StateError('remove failed');
    values.remove(key);
  }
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

void main() {
  group('目录请求范围校验', () {
    test('请求中途切换语言：旧响应不写入内存也不落盘，范围变化后缓存失效', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
      final response = Completer<MSXSpotMarketConfigVersion>();
      var calls = 0;
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (_) {
          calls++;
          if (calls == 1) return response.future;
          // 重试为新语言发出的请求，返回新语言目录。
          return Future.value(MSXSpotMarketConfigVersion(
              version: 'v-zh', symbols: [_market('nvda')]));
        },
        store: store,
        scope: () => scope,
      );

      final loading = directory.loadRwaDirectory(refresh: true);
      await Future<void>.delayed(Duration.zero);
      // 请求发出后用户切换了语言，范围已经不同。
      scope = 'host|zh_CN';
      response.complete(MSXSpotMarketConfigVersion(
          version: 'v-en', symbols: [_market('aapl')]));
      await loading;

      // 旧语言的目录既不进入内存，也不落盘；内存和落盘里只有新语言的目录。
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['nvda_usdt'],
          reason: '旧语言的目录不能进入新语言的内存缓存');
      expect(storage.writes, 1, reason: '只有新语言目录被持久化一次');
      expect(
          MSXRwaDirectoryStore(storage: storage, scope: () => 'host|en').load(),
          isNull);
    });

    test('请求中途切语言：丢弃旧响应后为新语言重试，最终得到新语言目录而不是空', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
      final first = Completer<MSXSpotMarketConfigVersion>();
      final requestedScopes = <String>[];
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (_) {
          requestedScopes.add(scope);
          if (requestedScopes.length == 1) return first.future;
          return Future.value(MSXSpotMarketConfigVersion(
              version: 'v-zh', symbols: [_market('nvda')]));
        },
        store: store,
        scope: () => scope,
      );

      final loading = directory.loadRwaDirectory(refresh: true);
      await Future<void>.delayed(Duration.zero);
      scope = 'host|zh_CN';
      first.complete(MSXSpotMarketConfigVersion(
          version: 'v-en', symbols: [_market('aapl')]));
      final result = await loading;

      // 旧语言响应被丢弃，并且为新语言重新请求了一次。
      expect(requestedScopes, ['host|en', 'host|zh_CN']);
      expect(result.map((e) => e.symbol), ['nvda_usdt']);
      expect(
          MSXRwaDirectoryStore(storage: storage, scope: () => 'host|zh_CN')
              .load()
              ?.version,
          'v-zh');
      expect(
          MSXRwaDirectoryStore(storage: storage, scope: () => 'host|en').load(),
          isNull,
          reason: '旧语言目录不能落盘');
    });

    test('同步读取入口在范围变化后不会读到旧范围的内存目录', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (_) async => MSXSpotMarketConfigVersion(
            version: 'v-en', symbols: [_market('aapl')]),
        store: store,
        scope: () => scope,
      );
      await directory.loadRwaDirectory(refresh: true);
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);

      // 切换语言后立刻同步读取（不经过 loadRwaDirectory）。
      scope = 'host|zh_CN';

      expect(directory.peekAllMarketConfig(), isEmpty);
      expect(directory.peekSpotMarketConfig(symbol: 'aapl_usdt'), isNull);
    });

    test('范围变化后原有内存目录与版本失效，下一次请求不带旧版本', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
      final versions = <String?>[];
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (version) async {
          versions.add(version);
          return MSXSpotMarketConfigVersion(
              version: 'v-$scope', symbols: [_market('aapl')]);
        },
        store: store,
        scope: () => scope,
      );
      await directory.loadRwaDirectory(refresh: true);
      expect(directory.peekAllMarketConfig(), isNotEmpty);

      scope = 'host|zh_CN';
      await directory.loadRwaDirectory(refresh: true);

      // 切换后的请求不能再带英文版本号，否则会误判为"版本一致"而沿用英文目录。
      expect(versions, [null, null]);
    });

    test('范围不变时仍正常更新并落盘', () async {
      final storage = _MemoryStorage();
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (_) async => MSXSpotMarketConfigVersion(
            version: 'v1', symbols: [_market('aapl')]),
        store: store,
        scope: () => 'h|en',
      );

      await directory.loadRwaDirectory(refresh: true);

      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
      expect(storage.writes, 1);
      expect(store.load()?.version, 'v1');
    });
  });

  group('币种请求范围校验', () {
    test('请求中途切换语言：旧响应不落盘也不进入内存', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => scope);
      final response = Completer<dynamic>();
      var calls = 0;
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: store,
        scope: () => scope,
        fetch: (_) {
          calls++;
          if (calls == 1) return response.future;
          return Future.value(_currencies('v-zh', ['nvda']));
        },
      );

      final loading = cache.load();
      await Future<void>.delayed(Duration.zero);
      scope = 'host|zh_CN';
      response.complete(_currencies('v-en', ['aapl']));
      await loading;

      // 旧语言的币种不能进入内存，也不能落盘；只剩新语言的。
      expect(cache.peek().keys, ['nvda'], reason: '旧语言的币种名称不能进入新语言的内存缓存');
      expect(storage.writes, 1);
      expect(
          MSXRwaCurrencyStore(storage: storage, scope: () => 'host|en').load(1),
          isNull);
    });

    test('请求中途切语言：丢弃旧响应后为新语言重试，调用方拿到新语言币种', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => scope);
      final first = Completer<dynamic>();
      final requestedScopes = <String>[];
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: store,
        scope: () => scope,
        fetch: (_) {
          requestedScopes.add(scope);
          if (requestedScopes.length == 1) return first.future;
          return Future.value(_currencies('v-zh', ['nvda']));
        },
      );

      final loading = cache.load();
      await Future<void>.delayed(Duration.zero);
      scope = 'host|zh_CN';
      first.complete(_currencies('v-en', ['aapl']));
      final result = await loading;

      expect(requestedScopes, ['host|en', 'host|zh_CN']);
      expect(result.keys, ['nvda']);
      expect(cache.peek().keys, ['nvda']);
      expect(
          MSXRwaCurrencyStore(storage: storage, scope: () => 'host|zh_CN')
              .load(1)
              ?.version,
          'v-zh');
      expect(
          MSXRwaCurrencyStore(storage: storage, scope: () => 'host|en').load(1),
          isNull);
    });

    test('并发调用方共享同一次重试结果，重试不会等待自己', () async {
      var scope = 'host|en';
      final first = Completer<dynamic>();
      var calls = 0;
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store:
            MSXRwaCurrencyStore(storage: _MemoryStorage(), scope: () => scope),
        scope: () => scope,
        fetch: (_) {
          calls++;
          if (calls == 1) return first.future;
          return Future.value(_currencies('v-zh', ['nvda']));
        },
      );

      final a = cache.load();
      final b = cache.load();
      await Future<void>.delayed(Duration.zero);
      scope = 'host|zh_CN';
      first.complete(_currencies('v-en', ['aapl']));
      final results = await Future.wait([a, b]).timeout(
          const Duration(seconds: 2),
          onTimeout: () => fail('重试发生死锁：等待了自己的在途请求'));

      expect(results[0].keys, ['nvda']);
      expect(results[1].keys, ['nvda']);
      expect(calls, 2, reason: '两个并发调用方只触发一次旧请求和一次重试');
    });

    test('范围不变时仍正常更新并落盘', () async {
      final storage = _MemoryStorage();
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en');
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: store,
        scope: () => 'h|en',
        fetch: (_) async => _currencies('v1', ['aapl']),
      );

      final loaded = await cache.load();

      expect(loaded.keys, ['aapl']);
      expect(store.load(1)?.version, 'v1');
    });
  });

  group('仅版本响应必须有基线才能被接受', () {
    test('目录：请求期间基线被清空，仅版本响应不能把空目录标为新鲜，要拉完整目录', () async {
      final storage = _MemoryStorage();
      var scope = 'host|en';
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
      store.save(MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      final first = Completer<MSXSpotMarketConfigVersion>();
      final requested = <String?>[];
      final directory = MSXSpotMarketConfigRepository.rwa(
        loader: (version) {
          requested.add(version);
          if (requested.length == 1) return first.future;
          return Future.value(MSXSpotMarketConfigVersion(
              version: 'v1', symbols: [_market('aapl')]));
        },
        store: store,
        scope: () => scope,
      );
      // 先从快照恢复出基线，请求带上版本 v1。
      expect(directory.peekAllMarketConfig(), isNotEmpty);

      final loading = directory.loadRwaDirectory();
      await Future<void>.delayed(Duration.zero);
      // 请求期间发生了会清空内存目录的失效（模拟其他路径清掉了基线），
      // 随后服务端回"版本一致、不带目录"。
      directory.debugClearDirectoryForTest();
      first.complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      final result = await loading;

      // 没有基线就不能接受"版本一致"：必须不带版本再拉一次完整目录。
      expect(requested, ['v1', null]);
      expect(result.map((e) => e.symbol), ['aapl_usdt']);
    });

    test('币种：请求期间基线被清空，仅版本响应不能被接受，要不带版本重试', () async {
      final storage = _MemoryStorage();
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en');
      store.save(1, _currencies('v1', ['aapl']));
      final first = Completer<dynamic>();
      final requested = <String?>[];
      late final MSXRwaCurrencyCache cache;
      cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: store,
        scope: () => 'h|en',
        fetch: (version) {
          requested.add(version);
          if (requested.length == 1) return first.future;
          return Future.value(_currencies('v1', ['aapl']));
        },
      );
      expect(cache.peek(), isNotEmpty);

      final loading = cache.load();
      await Future<void>.delayed(Duration.zero);
      cache.debugClearCurrenciesForTest();
      first.complete({'time': 1, 'version': 'v1'});
      final result = await loading;

      expect(requested, ['v1', null]);
      expect(result.keys, ['aapl']);
    });

    test('基线完好时仍接受仅版本响应，不重复拉全量', () async {
      final storage = _MemoryStorage();
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en');
      store.save(1, _currencies('v1', ['aapl']));
      final requested = <String?>[];
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: store,
        scope: () => 'h|en',
        fetch: (version) async {
          requested.add(version);
          return {'time': 1, 'version': 'v1'};
        },
      );

      final result = await cache.load();

      expect(requested, ['v1']);
      expect(result.keys, ['aapl']);
    });
  });

  group('快照损坏时清理失败不影响加载', () {
    test('币种快照：remove 抛错仍返回 null', () {
      final storage = _MemoryStorage();
      final store = MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en');
      store.save(1, _currencies('v1', ['aapl']));
      storage.values.updateAll((_, __) => '{"scope": "h|en", "data": [');
      storage.removeThrows = true;

      expect(store.load(1), isNull);
    });

    test('目录快照：remove 抛错仍返回 null', () {
      final storage = _MemoryStorage();
      final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
      store.save(MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      storage.values.updateAll((_, __) => '{"scope": "h|en", "directory": [');
      storage.removeThrows = true;

      expect(store.load(), isNull);
    });
  });
}
