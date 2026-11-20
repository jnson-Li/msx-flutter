import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';

class _MemoryStorage implements MSXRwaDirectoryStorage {
  final values = <String, String>{};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;

  @override
  void remove(String key) => values.remove(key);
}

Map<String, dynamic> _currencies(String version, Map<String, String> logos) => {
      'time': 1,
      'version': version,
      'currencies': [
        for (final e in logos.entries)
          {'id': e.key.hashCode, 'currency': e.key, 'logo': e.value},
      ],
    };

MSXRwaFuturesHttpMarketSource _source(
  _MemoryStorage storage,
  Future<dynamic> Function(String? v) fetch,
) {
  final store = MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en');
  return MSXRwaFuturesHttpMarketSource(
    currencyCache: MSXRwaCurrencyCache(
      assetType: 3,
      store: store,
      fetch: fetch,
      scope: () => 'h|en',
    ),
  );
}

void _seed(_MemoryStorage storage, Map<String, String> logos) {
  MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en')
      .save(3, _currencies('v1', logos));
}

void main() {
  group('RWA 合约图标:冷启动用落盘币种兜底', () {
    test('版本校验失败且磁盘有币种：返回本地图标，不报错', () async {
      final storage = _MemoryStorage();
      _seed(
          storage, {'aapl': 'https://x/aapl.png', 'btc': 'https://x/btc.png'});
      final source = _source(storage, (_) async => throw StateError('offline'));

      final logos = await source.fetchLogos();

      expect(logos, {
        'aapl': 'https://x/aapl.png',
        'btc': 'https://x/btc.png',
      });
    });

    test('版本校验失败且没有本地币种：继续抛出，由上层沿用原有回退', () async {
      final storage = _MemoryStorage();
      final source = _source(storage, (_) async => throw StateError('offline'));

      await expectLater(source.fetchLogos(), throwsStateError);
    });

    test('新版本带空列表（异常响应）：沿用本地图标，不被清空', () async {
      final storage = _MemoryStorage();
      _seed(storage, {'aapl': 'https://x/aapl.png'});
      final source = _source(storage, (_) async => _currencies('v2', {}));

      final logos = await source.fetchLogos();

      expect(logos, {'aapl': 'https://x/aapl.png'});
    });

    test('校验成功且版本变化：使用新图标并更新落盘', () async {
      final storage = _MemoryStorage();
      _seed(storage, {'aapl': 'https://x/old.png'});
      final source = _source(
        storage,
        (_) async => _currencies('v2', {'aapl': 'https://x/new.png'}),
      );

      final logos = await source.fetchLogos();

      expect(logos, {'aapl': 'https://x/new.png'});
      expect(
          MSXRwaCurrencyStore(storage: storage, scope: () => 'h|en')
              .load(3)
              ?.version,
          'v2');
    });

    test('同版本省略币种：沿用本地图标', () async {
      final storage = _MemoryStorage();
      _seed(storage, {'aapl': 'https://x/aapl.png'});
      final source = _source(storage, (_) async => _currencies('v1', {}));

      final logos = await source.fetchLogos();

      expect(logos, {'aapl': 'https://x/aapl.png'});
    });

    test('没有 logo 的币种不占位，回退逻辑不被挡住', () async {
      final storage = _MemoryStorage();
      _seed(storage, {'aapl': 'https://x/aapl.png', 'nologo': ''});
      final source = _source(storage, (_) async => throw StateError('offline'));

      final logos = await source.fetchLogos();

      expect(logos.containsKey('nologo'), isFalse);
      expect(logos['aapl'], 'https://x/aapl.png');
    });

    test('兜底只读本地缓存，不额外发起网络请求', () async {
      final storage = _MemoryStorage();
      _seed(storage, {'aapl': 'https://x/aapl.png'});
      var calls = 0;
      final source = _source(storage, (_) async {
        calls++;
        throw StateError('offline');
      });

      await source.fetchLogos();

      expect(calls, 1);
    });
  });
}
