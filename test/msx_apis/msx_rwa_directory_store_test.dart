import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 内存里的落盘实现，记录写入次数，不依赖原生 MMKV。
class _MemoryStore implements MSXRwaDirectoryStorage {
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

MSXSpotMarketConfig _market(String base, {int? id}) => MSXSpotMarketConfig(
      id: id,
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

MSXRwaDirectoryStore _store(
  _MemoryStore storage, {
  String scope = 'host-a|en',
}) =>
    MSXRwaDirectoryStore(storage: storage, scope: () => scope);

MSXSpotMarketConfigRepository _repository(
  MSXRwaDirectoryStore store,
  Future<MSXSpotMarketConfigVersion> Function(String? version) loader,
) =>
    MSXSpotMarketConfigRepository.rwa(loader: loader, store: store);

void main() {
  group('MSXRwaDirectoryStore', () {
    test('保存后可按同一环境和语言读回目录与版本', () {
      final storage = _MemoryStore();
      final store = _store(storage);

      store.save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl', id: 7)],
      ));
      final restored = _store(storage).load();

      expect(restored?.version, 'v1');
      expect(restored?.symbols?.single.symbol, 'aapl_usdt');
      expect(restored?.symbols?.single.id, 7);
    });

    test('环境线路或语言不同则不读取，避免用到其他语言或环境的目录', () {
      final storage = _MemoryStore();
      _store(storage, scope: 'host-a|en').save(MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));

      expect(_store(storage, scope: 'host-a|zh_CN').load(), isNull);
      expect(_store(storage, scope: 'host-b|en').load(), isNull);
      expect(_store(storage, scope: 'host-a|en').load(), isNotNull);
    });

    test('损坏的缓存按未命中处理并清除，不抛出', () {
      final storage = _MemoryStore();
      final store = _store(storage);
      store.save(MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      storage.values.updateAll((_, __) => '{"version": "v1", "symbols": [');

      expect(store.load(), isNull);
      expect(storage.values, isEmpty);
    });

    test('缺少版本或目录为空的响应不落盘', () {
      final storage = _MemoryStore();
      final store = _store(storage);

      store.save(MSXSpotMarketConfigVersion(symbols: [_market('aapl')]));
      store.save(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      store.save(MSXSpotMarketConfigVersion(version: 'v1'));

      expect(storage.writes, 0);
      expect(store.load(), isNull);
    });
  });

  group('RWA 现货目录落盘', () {
    test('旧分类目录失效，即使服务端版本不变也重新获取两类交易对', () async {
      final storage = _MemoryStore();
      final store = _store(storage);
      store.save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      // 旧格式只有 assetType=1 的目录，其版本与完整目录可能完全相同。
      storage.values.updateAll((_, raw) {
        final snapshot = jsonDecode(raw) as Map<String, dynamic>;
        snapshot['format'] = 2;
        return jsonEncode(snapshot);
      });
      final versions = <String?>[];
      final directory = _repository(store, (version) async {
        versions.add(version);
        return MSXSpotMarketConfigVersion(
          version: 'v1',
          symbols: [_market('btc'), _market('aapl')],
        );
      });

      expect(directory.peekAllMarketConfig(), isEmpty);
      await directory.loadRwaDirectory();

      expect(versions, [null]);
      expect(directory.peekAllMarketConfig().map((e) => e.symbol),
          ['btc_usdt', 'aapl_usdt']);
      expect(store.load()?.symbols?.map((e) => e.symbol),
          ['btc_usdt', 'aapl_usdt']);
    });

    test('冷启动先用落盘目录，首次请求带上已保存的版本', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final versions = <String?>[];
      final directory = _repository(_store(storage), (version) async {
        versions.add(version);
        return MSXSpotMarketConfigVersion(version: 'v1', symbols: []);
      });

      // 请求尚未返回前，首屏已经可以读到本地目录。
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
      await directory.ensureMarketConfigReady();
      await directory.loadRwaDirectory(refresh: false);

      expect(versions, ['v1']);
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
    });

    test('版本一致不改写本地目录，也不重复落盘', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final writesBefore = storage.writes;
      final directory = _repository(_store(storage),
          (_) async => MSXSpotMarketConfigVersion(version: 'v1', symbols: []));

      await directory.loadRwaDirectory();

      expect(storage.writes, writesBefore);
    });

    test('版本变化后替换内存目录并落盘新版本', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final directory = _repository(
        _store(storage),
        (_) async => MSXSpotMarketConfigVersion(
          version: 'v2',
          symbols: [_market('nvda')],
        ),
      );

      final result = await directory.loadRwaDirectory();

      expect(result.map((e) => e.symbol), ['nvda_usdt']);
      final saved = _store(storage).load();
      expect(saved?.version, 'v2');
      expect(saved?.symbols?.map((e) => e.symbol), ['nvda_usdt']);
    });

    test('下拉刷新仍强制拉全量，成功后覆盖落盘', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final versions = <String?>[];
      final directory = _repository(_store(storage), (version) async {
        versions.add(version);
        return MSXSpotMarketConfigVersion(
          version: 'v1',
          symbols: [_market('aapl'), _market('tsla')],
        );
      });

      await directory.loadRwaDirectory(refresh: true);

      expect(versions, [null]);
      expect(_store(storage).load()?.symbols?.length, 2);
    });

    test('请求失败时保留落盘目录可用，不清除缓存', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final directory = _repository(
        _store(storage),
        (_) async => throw StateError('offline'),
      );

      await expectLater(directory.loadRwaDirectory(), throwsStateError);

      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
      expect(_store(storage).load()?.version, 'v1');
    });

    test('没有落盘数据时行为不变：首次请求不带版本且拉全量', () async {
      final storage = _MemoryStore();
      final versions = <String?>[];
      final directory = _repository(_store(storage), (version) async {
        versions.add(version);
        return MSXSpotMarketConfigVersion(
          version: 'v1',
          symbols: [_market('aapl')],
        );
      });

      expect(directory.peekAllMarketConfig(), isEmpty);
      await directory.ensureMarketConfigReady();

      expect(versions, [null]);
      expect(_store(storage).load()?.version, 'v1');
    });

    test('落盘目录可用时首屏不等待网络：请求未返回已绑定币对', () async {
      final storage = _MemoryStore();
      _store(storage).save(MSXSpotMarketConfigVersion(
        version: 'v1',
        symbols: [_market('aapl')],
      ));
      final response = Completer<MSXSpotMarketConfigVersion>();
      final directory = _repository(_store(storage), (_) => response.future);

      var bound = false;
      final ready =
          directory.ensureMarketConfigReady().then((_) => bound = true);
      await Future<void>.delayed(Duration.zero);

      expect(bound, isTrue);
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['aapl_usdt']);
      response.complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      await ready;
    });
  });
}
