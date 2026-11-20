import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';

/// 内存里的落盘实现，记录写入次数，不依赖原生 MMKV。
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

Map<String, dynamic> _response(String version, List<String> coins) => {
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

MSXRwaCurrencyStore _store(
  _MemoryStorage storage, {
  String scope = 'host-a|en',
}) =>
    MSXRwaCurrencyStore(storage: storage, scope: () => scope);

void main() {
  group('MSXRwaCurrencyStore', () {
    test('保存后可按同一环境、语言和资产类型读回版本与币种', () {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl', 'tsla']));

      final restored = _store(storage).load(1);

      expect(restored?.version, 'v1');
      expect(restored?.currencies?.map((e) => e.currency), ['aapl', 'tsla']);
      expect(restored?.currencies?.first.logo, 'https://x/aapl.png');
    });

    test('不同 assetType 各存一份，互不覆盖', () {
      final storage = _MemoryStorage();
      final store = _store(storage);
      store.save(1, _response('v-spot', ['aapl']));
      store.save(3, _response('v-all', ['aapl', 'btc', 'eth']));

      expect(store.load(1)?.version, 'v-spot');
      expect(store.load(1)?.currencies, hasLength(1));
      expect(store.load(3)?.version, 'v-all');
      expect(store.load(3)?.currencies, hasLength(3));
    });

    test('线路或语言不同则不读取，避免用到其他语言或环境的名称', () {
      final storage = _MemoryStorage();
      _store(storage, scope: 'host-a|en').save(1, _response('v1', ['aapl']));

      expect(_store(storage, scope: 'host-a|zh_CN').load(1), isNull);
      expect(_store(storage, scope: 'host-b|en').load(1), isNull);
      expect(_store(storage, scope: 'host-a|en').load(1), isNotNull);
    });

    test('损坏的缓存按未命中处理并清除，不抛出', () {
      final storage = _MemoryStorage();
      final store = _store(storage);
      store.save(1, _response('v1', ['aapl']));
      storage.values.updateAll((_, __) => '{"scope": "host-a|en", "data": [');

      expect(store.load(1), isNull);
      expect(storage.values, isEmpty);
    });

    test('缺少版本或币种为空的响应不落盘', () {
      final storage = _MemoryStorage();
      final store = _store(storage);

      store.save(1, {'currencies': []});
      store.save(1, _response('v1', []));
      store.save(1, {'version': 'v1'});

      expect(storage.writes, 0);
      expect(store.load(1), isNull);
    });

    test('没有保存过时返回 null', () {
      expect(_store(_MemoryStorage()).load(1), isNull);
    });
  });

  group('MSXRwaCurrencyCache 版本校验', () {
    test('冷启动先用落盘币种，请求带上已保存的版本', () async {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl', 'tsla']));
      final versions = <String?>[];
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (version) async {
          versions.add(version);
          // 同版本：服务端只返回版本，币种为空。
          return _response('v1', []);
        },
      );

      final restored = cache.peek();
      final loaded = await cache.load();

      expect(restored.keys, containsAll(['aapl', 'tsla']));
      expect(versions, ['v1']);
      expect(loaded.keys, containsAll(['aapl', 'tsla']));
    });

    test('同版本空响应不覆盖本地，也不重复落盘', () async {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl']));
      final writesBefore = storage.writes;
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (_) async => _response('v1', []),
      );

      final loaded = await cache.load();

      expect(loaded.keys, ['aapl']);
      expect(storage.writes, writesBefore);
    });

    test('版本变化后替换内存币种并落盘新版本', () async {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl']));
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (_) async => _response('v2', ['nvda', 'tsla']),
      );

      final loaded = await cache.load();

      expect(loaded.keys, containsAll(['nvda', 'tsla']));
      expect(loaded.keys, isNot(contains('aapl')));
      expect(_store(storage).load(1)?.version, 'v2');
    });

    test('没有落盘数据时首次请求不带版本且拉全量', () async {
      final storage = _MemoryStorage();
      final versions = <String?>[];
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (version) async {
          versions.add(version);
          return _response('v1', ['aapl']);
        },
      );

      expect(cache.peek(), isEmpty);
      final loaded = await cache.load();

      expect(versions, [null]);
      expect(loaded.keys, ['aapl']);
      expect(_store(storage).load(1)?.version, 'v1');
    });

    test('请求失败时保留落盘币种可用，并向调用方抛出', () async {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl']));
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (_) async => throw StateError('offline'),
      );

      await expectLater(cache.load(), throwsStateError);

      expect(cache.peek().keys, ['aapl']);
      expect(_store(storage).load(1)?.version, 'v1');
    });

    test('响应不是 Map 时抛出，不改动本地', () async {
      final storage = _MemoryStorage();
      _store(storage).save(1, _response('v1', ['aapl']));
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (_) async => <dynamic>[],
      );

      await expectLater(cache.load(), throwsStateError);

      expect(cache.peek().keys, ['aapl']);
    });

    test('币种名按小写键保存，便于列表按币种查询', () async {
      final cache = MSXRwaCurrencyCache(
        assetType: 3,
        store: _store(_MemoryStorage()),
        fetch: (_) async => _response('v1', ['BTC', 'Eth']),
      );

      final loaded = await cache.load();

      expect(loaded.keys, containsAll(['btc', 'eth']));
    });

    test('两种 assetType 的缓存互不影响', () async {
      final storage = _MemoryStorage();
      final spot = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(storage),
        fetch: (_) async => _response('v-spot', ['aapl']),
      );
      final all = MSXRwaCurrencyCache(
        assetType: 3,
        store: _store(storage),
        fetch: (_) async => _response('v-all', ['aapl', 'btc']),
      );

      await spot.load();
      await all.load();

      expect(spot.peek().keys, ['aapl']);
      expect(all.peek().keys, containsAll(['aapl', 'btc']));
    });

    test('并发加载共享同一次请求，只请求一次', () async {
      var calls = 0;
      final cache = MSXRwaCurrencyCache(
        assetType: 1,
        store: _store(_MemoryStorage()),
        fetch: (_) async {
          calls++;
          return _response('v1', ['aapl']);
        },
      );

      final results = await Future.wait([cache.load(), cache.load()]);

      expect(calls, 1);
      expect(results[0].keys, results[1].keys);
    });
  });
}
