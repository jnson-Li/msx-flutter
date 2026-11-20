import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 内存里的落盘实现，不依赖原生 MMKV。
class _MemoryStorage implements MSXRwaDirectoryStorage {
  final values = <String, String>{};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;

  @override
  void remove(String key) => values.remove(key);
}

/// 一条带集合竞价、状态切换和公司名的完整交易对，用来验证落盘往返不丢字段。
Map<String, dynamic> _fullSymbolJson(String base) => {
      'id': 7,
      'symbol': '${base}_usdt',
      'state': 'ONLINE',
      'stateTime': 1111,
      'tradingEnabled': true,
      'openapiEnabled': false,
      'nextState': 'ONLINE',
      'nextStateTime': 3000,
      'depthMergePrecision': 2,
      'baseCurrency': base,
      'baseCurrencyPrecision': 6,
      'baseCurrencyId': 11,
      'quoteCurrency': 'usdt',
      'quoteCurrencyPrecision': 4,
      'quoteCurrencyId': 12,
      'pricePrecision': 2,
      'quantityPrecision': 3,
      'orderTypes': ['LIMIT', 'MARKET'],
      'timeInForces': ['GTC'],
      'displayWeight': 9,
      'displayLevel': 'FULL',
      'plates': [1, 2],
      'filters': [
        {'filter': 'PRICE', 'min': '0.01', 'tickSize': '0.01'}
      ],
      'type': 'RWA',
      'market': 'US',
      'displayName': '${base.toUpperCase()}.M/USDT',
      // 集合竞价四个字段：原来的 toJson 一个都不写。
      'isListing': 1,
      'listingAllowCancel': 1,
      'listingStartTime': 1000,
      'listingEndTime': 2000,
      'ext_info': {
        'company_name_zh': '苹果',
        'company_name_en': 'Apple',
        'company_name': 'Apple Inc',
        'lang_company_name': '苹果公司',
      },
    };

MSXSpotMarketConfigVersion _directory(List<Map<String, dynamic>> symbols) =>
    MSXSpotMarketConfigVersion.fromJson({
      'version': 'v1',
      'time': 5,
      'symbols': symbols,
    });

MSXRwaDirectoryStore _store(_MemoryStorage storage) =>
    MSXRwaDirectoryStore(storage: storage, scope: () => 'host-a|zh_CN');

void main() {
  group('RWA 目录快照保留完整字段', () {
    test('集合竞价四个字段落盘后恢复不丢', () {
      final storage = _MemoryStorage();
      _store(storage).save(_directory([_fullSymbolJson('aapl')]));

      final restored = _store(storage).load()!.symbols!.single;

      expect(restored.isListing, 1);
      expect(restored.listingAllowCancel, 1);
      expect(restored.listingStartTime, 1000);
      expect(restored.listingEndTime, 2000);
      expect(restored.isListingAllowCancel, isTrue);
    });

    test('落盘 → 冷启动 → 同版本校验后字段仍然保留', () {
      final storage = _MemoryStorage();
      _store(storage).save(_directory([_fullSymbolJson('aapl')]));

      // 冷启动：新建存储对象，只能从磁盘恢复。
      final afterColdStart = _store(storage).load()!;
      // 同版本校验：服务端只回版本，不带目录，本地目录原样沿用。
      final versionOnly = MSXSpotMarketConfigVersion.fromJson(
          {'version': afterColdStart.version, 'symbols': []});

      expect(versionOnly.symbols, isEmpty);
      final kept = afterColdStart.symbols!.single;
      expect([
        kept.isListing,
        kept.listingAllowCancel,
        kept.listingStartTime,
        kept.listingEndTime
      ], [
        1,
        1,
        1000,
        2000
      ]);
    });

    test('其余字段同样往返一致：状态、公司名、过滤器、精度、可选类型', () {
      final storage = _MemoryStorage();
      final original = _directory([_fullSymbolJson('aapl')]).symbols!.single;
      _store(storage).save(_directory([_fullSymbolJson('aapl')]));

      final restored = _store(storage).load()!.symbols!.single;

      expect(restored.symbol, original.symbol);
      expect(restored.state, original.state);
      expect(restored.stateTime, 1111);
      expect(restored.nextState, MSXSpotMarketState.online);
      expect(restored.nextStateTime, 3000);
      expect(restored.displayLevel, MSXSpotMarketDisplayLevel.full);
      expect(restored.companyNameZh, '苹果');
      expect(restored.companyNameEn, 'Apple');
      expect(restored.companyName, 'Apple Inc');
      expect(restored.langCompanyName, '苹果公司');
      expect(restored.filters?.single.tickSize, '0.01');
      expect(restored.pricePrecision, 2);
      expect(restored.plates, [1, 2]);
      expect(restored.orderTypes?.length, 2);
      expect(restored.tradingEnabled, isTrue);
      expect(restored.openapiEnabled, isFalse);
    });

    test('没有集合竞价字段的交易对恢复后仍为空，不被补成默认值', () {
      final storage = _MemoryStorage();
      final plain = _fullSymbolJson('tsla')
        ..remove('isListing')
        ..remove('listingAllowCancel')
        ..remove('listingStartTime')
        ..remove('listingEndTime');
      _store(storage).save(_directory([plain]));

      final restored = _store(storage).load()!.symbols!.single;

      expect(restored.isListing, isNull);
      expect(restored.listingStartTime, isNull);
      expect(restored.listingEndTime, isNull);
    });

    test('全局模型 toJson 的行为不变：本修复不改共享序列化', () {
      final model = _directory([_fullSymbolJson('aapl')]).symbols!.single;

      expect(model.toJson().containsKey('isListing'), isFalse);
    });
  });

  group('旧版有损快照失效', () {
    /// 旧版本写入的快照：没有格式版本号，且集合竞价字段已经丢失。
    String legacySnapshot() {
      final lossy = _fullSymbolJson('aapl')
        ..remove('isListing')
        ..remove('listingAllowCancel')
        ..remove('listingStartTime')
        ..remove('listingEndTime');
      return '{"scope":"host-a|zh_CN","directory":'
          '{"version":"v1","symbols":[${_jsonOf(lossy)}]}}';
    }

    test('旧键下的有损快照按未命中处理并被清除', () {
      final storage = _MemoryStorage();
      storage.values['rwaSpotDirectorySnapshot'] = legacySnapshot();

      final restored = _store(storage).load();

      expect(restored, isNull);
      expect(storage.values.containsKey('rwaSpotDirectorySnapshot'), isFalse);
    });

    test('新键下格式号不匹配的快照同样失效并被清除', () {
      final storage = _MemoryStorage();
      _store(storage).save(_directory([_fullSymbolJson('aapl')]));
      final key = storage.values.keys.single;
      storage.values[key] = storage.values[key]!
          .replaceFirst(RegExp(r'"format":\d+'), '"format":0');

      expect(_store(storage).load(), isNull);
      expect(storage.values, isEmpty);
    });

    test('新键下缺少格式号的快照失效', () {
      final storage = _MemoryStorage();
      _store(storage).save(_directory([_fullSymbolJson('aapl')]));
      final key = storage.values.keys.single;
      storage.values[key] =
          storage.values[key]!.replaceFirst(RegExp(r'"format":\d+,'), '');

      expect(_store(storage).load(), isNull);
    });

    test('旧快照失效后重新保存，新快照可正常恢复', () {
      final storage = _MemoryStorage();
      storage.values['rwaSpotDirectorySnapshot'] = legacySnapshot();
      expect(_store(storage).load(), isNull);

      _store(storage).save(_directory([_fullSymbolJson('aapl')]));

      expect(_store(storage).load()!.symbols!.single.listingEndTime, 2000);
      expect(storage.values.containsKey('rwaSpotDirectorySnapshot'), isFalse);
    });
  });
}

String _jsonOf(Map<String, dynamic> value) {
  // 手写最小 JSON 序列化，避免依赖被测对象。
  String enc(Object? v) {
    if (v == null) return 'null';
    if (v is String) return '"${v.replaceAll('"', '\\"')}"';
    if (v is num || v is bool) return '$v';
    if (v is List) return '[${v.map(enc).join(',')}]';
    if (v is Map) {
      return '{${v.entries.map((e) => '"${e.key}":${enc(e.value)}').join(',')}}';
    }
    return '"$v"';
  }

  return enc(value);
}
