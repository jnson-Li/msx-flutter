import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/services/msx_news_point_search_history_store.dart';

/// 内存存储，替代 MMKV
class _MemoryStorage implements MSXNewsPointHistoryStorage {
  final Map<String, String> values = {};
  bool failRead = false;
  bool failWrite = false;

  @override
  String? read(String key) {
    if (failRead) throw Exception('storage unavailable');
    return values[key];
  }

  @override
  void write(String key, String value) {
    if (failWrite) throw Exception('storage unavailable');
    values[key] = value;
  }
}

void main() {
  group('MSXNewsPointSearchHistoryStore', () {
    late _MemoryStorage storage;
    late MSXNewsPointSearchHistoryStore store;

    setUp(() {
      storage = _MemoryStorage();
      store = MSXNewsPointSearchHistoryStore(storage: storage);
    });

    test(
        'adds trimmed keyword to top and de-duplicates ignoring case like home search',
        () {
      store.add('BTC');
      store.add(' MSX ');
      // 忽略大小写去重并将最新词置顶，对齐首页搜索逻辑
      expect(store.add('btc'), ['btc', 'MSX']);
      expect(store.read(), ['btc', 'MSX']);
    });

    test('ignores empty keyword', () {
      store.add('BTC');
      expect(store.add('   '), ['BTC']);
    });

    test('keeps at most maxCount entries (20)', () {
      for (var i = 0; i < MSXNewsPointSearchHistoryStore.maxCount + 5; i++) {
        store.add('k$i');
      }
      final history = store.read();
      expect(history.length, MSXNewsPointSearchHistoryStore.maxCount);
      expect(history.length, 20);
      expect(history.first, 'k${MSXNewsPointSearchHistoryStore.maxCount + 4}');
    });

    test('trims previously stored history longer than maxCount on read', () {
      // 旧版本最多缓存 50 条，升级后读取时只展示最近 20 条
      storage.write(
        MSXNewsPointSearchHistoryStore.storageKey,
        jsonEncode([for (var i = 0; i < 50; i++) 'old$i']),
      );
      final history = store.read();
      expect(history.length, 20);
      expect(history.first, 'old0');
      expect(history.last, 'old19');
    });

    test('clear empties history and persists across instances', () {
      store.add('BTC');
      expect(MSXNewsPointSearchHistoryStore(storage: storage).read(), ['BTC']);
      store.clear();
      expect(store.read(), isEmpty);
    });

    test(
        'device-level preference persists across instances regardless of login state',
        () {
      store.add('BTC');
      store.add('ETH');
      final anotherInstance = MSXNewsPointSearchHistoryStore(storage: storage);
      expect(anotherInstance.read(), ['ETH', 'BTC']);
    });

    test('corrupted storage is treated as empty history', () {
      storage.values[MSXNewsPointSearchHistoryStore.storageKey] = '{bad json';
      expect(store.read(), isEmpty);
      storage.values[MSXNewsPointSearchHistoryStore.storageKey] = '{"a":1}';
      expect(store.read(), isEmpty);
    });

    test('storage read failure falls back to empty history', () {
      storage.failRead = true;
      expect(store.read(), isEmpty);
    });

    test('storage write failure still returns updated history', () {
      storage.failWrite = true;
      expect(store.add('BTC'), ['BTC']);
      store.clear();
    });
  });
}
