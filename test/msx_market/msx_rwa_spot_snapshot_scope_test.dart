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

class _MemoryStorage implements MSXRwaDirectoryStorage {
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

/// 按当前范围返回不同内容的行情源，用来区分快照里的数据属于哪个范围。
class _Source extends MSXRwaSpotHttpMarketSource {
  _Source(
      MSXSpotMarketConfigRepository directory, this.scopeOf, this.currencyBy)
      : super(configRepository: directory);

  final String Function() scopeOf;
  final Map<String, String> currencyBy;
  int plateCalls = 0;
  int currencyCalls = 0;

  @override
  Future<List<CexSpotPlate>> fetchPlates() async {
    plateCalls++;
    return [];
  }

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async {
    currencyCalls++;
    // 币种名称随语言变化：用显示名区分是哪个范围的币种。
    return {
      'aapl': MSXCurrencyConfig(
          currency: 'aapl', displayName: currencyBy[scopeOf()] ?? '?'),
    };
  }
}

void main() {
  late String scope;
  late _MemoryStorage storage;
  late MSXRwaDirectoryStore store;

  setUp(() {
    scope = 'h|en';
    storage = _MemoryStorage();
    store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
  });

  MSXSpotMarketConfigRepository directory(
    Future<MSXSpotMarketConfigVersion> Function(String? v) loader,
  ) =>
      MSXSpotMarketConfigRepository.rwa(
        loader: loader,
        store: store,
        scope: () => scope,
      );

  group('后发起的新范围请求还没完成时，旧范围请求先完成', () {
    test('旧范围的结果不能被返回：调用方拿到的是新范围的数据', () async {
      final enGate = Completer<List<MSXCurrencyConfig>>();
      final zhGate = Completer<List<MSXCurrencyConfig>>();
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
            version: 'v-$scope',
            symbols: [_market(scope == 'h|en' ? 'aapl' : 'zh')],
          ));
      final source = _GatedSource(dir, () => scope, enGate, zhGate);
      final repo = MSXRwaSpotQuotaRepository(source: source);

      // 范围 A（en）请求发出，币种这一路被挂起。
      final loadA = repo.load();
      await Future<void>.delayed(Duration.zero);

      // 用户切换语言：范围 B（zh_CN）请求发出，币种同样被挂起。
      scope = 'h|zh_CN';
      final loadB = repo.load();
      await Future<void>.delayed(Duration.zero);

      // 范围 A 先完成，此时范围 B 仍在途中。
      enGate.complete(
          [MSXCurrencyConfig(currency: 'aapl', displayName: 'Apple')]);
      MSXRwaSpotMarketSnapshot? a;
      loadA.then((v) => a = v);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      // A 的调用方不能拿到英文快照：要么等待范围 B 的结果，要么还没返回。
      if (a != null) {
        expect(a!.currencies['aapl']?.displayName, isNot('Apple'),
            reason: '范围 B 还在途中时，范围 A 的旧语言结果被当成兜底返回了');
      }

      // 范围 B 完成后，两个调用方都拿到新范围的数据。
      zhGate.complete([MSXCurrencyConfig(currency: 'aapl', displayName: '苹果')]);
      final resultB = await loadB;
      final resultA = await loadA;
      expect(resultB.currencies['aapl']?.displayName, '苹果');
      expect(resultA.currencies['aapl']?.displayName, '苹果');
    });

    test('同范围的并发刷新保持原有兜底：先完成的旧请求返回最新快照', () async {
      var round = 0;
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      final gates = <Completer<List<MSXCurrencyConfig>>>[];
      final source = _SeqSource(dir, () {
        final c = Completer<List<MSXCurrencyConfig>>();
        gates.add(c);
        round++;
        return c;
      });
      final repo = MSXRwaSpotQuotaRepository(source: source);

      final first = repo.load();
      await Future<void>.delayed(Duration.zero);
      final second = repo.load(force: true);
      await Future<void>.delayed(Duration.zero);
      expect(round, 2);

      // 后发起的刷新先完成，先发起的随后完成：先发起的不能盖住新数据。
      gates[1]
          .complete([MSXCurrencyConfig(currency: 'aapl', displayName: 'new')]);
      final newer = await second;
      gates[0]
          .complete([MSXCurrencyConfig(currency: 'aapl', displayName: 'old')]);
      final older = await first;

      expect(newer.currencies['aapl']?.displayName, 'new');
      expect(older.currencies['aapl']?.displayName, 'new',
          reason: '同范围内先发起的旧结果不能覆盖新结果');
    });
  });

  group('整个行情快照按同一个范围失效', () {
    test('已有完整快照 → 切换语言 → 普通读取：不复用旧语言的币种名称', () async {
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
            version: 'v-$scope',
            symbols: [_market(scope == 'h|en' ? 'aapl' : 'zh')],
          ));
      final source = _Source(dir, () => scope, {
        'h|en': 'Apple',
        'h|zh_CN': '苹果',
      });
      final repo = MSXRwaSpotQuotaRepository(source: source);

      final first = await repo.load();
      expect(first.currencies['aapl']?.displayName, 'Apple');

      scope = 'h|zh_CN';
      final second = await repo.load();

      expect(second.currencies['aapl']?.displayName, '苹果',
          reason: '切换语言后仍在使用旧语言的币种名称');
      expect(source.currencyCalls, 2, reason: '新范围首次读取应走正常加载');
    });

    test('切换语言后新范围没有本地目录：普通读取等待加载，而不是直接返回空目录', () async {
      final response = Completer<MSXSpotMarketConfigVersion>();
      var calls = 0;
      final dir = directory((_) {
        calls++;
        if (calls == 1) {
          return Future.value(MSXSpotMarketConfigVersion(
              version: 'v-en', symbols: [_market('aapl')]));
        }
        return response.future;
      });
      final source = _Source(dir, () => scope, {'h|en': 'A', 'h|zh_CN': '甲'});
      final repo = MSXRwaSpotQuotaRepository(source: source);
      await repo.load();

      scope = 'h|zh_CN';
      var done = false;
      MSXRwaSpotMarketSnapshot? result;
      final loading = repo.load().then((s) {
        done = true;
        result = s;
      });
      await Future<void>.delayed(Duration.zero);

      expect(done, isFalse, reason: '新范围的目录还没回来，不能提前返回');
      response.complete(MSXSpotMarketConfigVersion(
          version: 'v-zh', symbols: [_market('zh')]));
      await loading;

      expect(result!.symbols.map((e) => e.symbol), ['zh_usdt']);
    });

    test('范围没有变化：普通读取继续命中快照，不重复请求', () async {
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      final source = _Source(dir, () => scope, {'h|en': 'Apple'});
      final repo = MSXRwaSpotQuotaRepository(source: source);

      await repo.load();
      await repo.load();
      await repo.load();

      expect(source.currencyCalls, 1);
      expect(source.plateCalls, 1);
    });

    test('切换语言再切回：回到原范围时重新加载一次，得到原语言数据', () async {
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
            version: 'v-$scope',
            symbols: [_market('aapl')],
          ));
      final source = _Source(dir, () => scope, {
        'h|en': 'Apple',
        'h|zh_CN': '苹果',
      });
      final repo = MSXRwaSpotQuotaRepository(source: source);

      await repo.load();
      scope = 'h|zh_CN';
      await repo.load();
      scope = 'h|en';
      final back = await repo.load();

      expect(back.currencies['aapl']?.displayName, 'Apple');
    });

    test('openPrices 同样随范围失效，不返回旧范围的开盘价', () async {
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      final source = _Source(dir, () => scope, {'h|en': 'Apple'});
      final repo = MSXRwaSpotQuotaRepository(source: source);
      await repo.load();
      scope = 'h|zh_CN';

      expect(repo.openPrices, isEmpty, reason: '范围变了之后，旧范围快照里的开盘价不应继续被读取');
    });

    test('强制刷新不受影响：仍然重新加载', () async {
      final dir = directory((_) async => MSXSpotMarketConfigVersion(
          version: 'v1', symbols: [_market('aapl')]));
      final source = _Source(dir, () => scope, {'h|en': 'Apple'});
      final repo = MSXRwaSpotQuotaRepository(source: source);
      await repo.load();

      await repo.load(force: true);

      expect(source.currencyCalls, 2);
    });

    test('非 HTTP 数据源（无范围概念）行为不变，快照照常命中', () async {
      final source = _PlainSource();
      final repo = MSXRwaSpotQuotaRepository(source: source);

      await repo.load();
      await repo.load();

      expect(source.symbolCalls, 1);
    });
  });
}

/// 没有范围概念的数据源（例如测试桩）：行为必须与改动前一致。
class _PlainSource implements MSXRwaSpotMarketSource {
  int symbolCalls = 0;

  @override
  Future<List<MSXSpotMarketConfig>> fetchSymbols() async {
    symbolCalls++;
    return [_market('aapl')];
  }

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async => {};

  @override
  Future<Map<String, List<double>>> fetchMiniKlines(
          List<String> symbols) async =>
      {};
}

/// 币种这一路由外部放行，其余三路立即返回；按当前范围选择对应的闸门。
class _GatedSource extends MSXRwaSpotHttpMarketSource {
  _GatedSource(MSXSpotMarketConfigRepository directory, this.scopeOf,
      this.enGate, this.zhGate)
      : super(configRepository: directory);

  final String Function() scopeOf;
  final Completer<List<MSXCurrencyConfig>> enGate;
  final Completer<List<MSXCurrencyConfig>> zhGate;

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async {
    final list = await (scopeOf() == 'h|en' ? enGate : zhGate).future;
    return {for (final c in list) c.currency!: c};
  }
}

/// 每次调用 fetchCurrencies 都新建一个闸门，用来控制同范围多次加载的完成顺序。
class _SeqSource extends MSXRwaSpotHttpMarketSource {
  _SeqSource(MSXSpotMarketConfigRepository directory, this.next)
      : super(configRepository: directory);

  final Completer<List<MSXCurrencyConfig>> Function() next;

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async {
    final list = await next().future;
    return {for (final c in list) c.currency!: c};
  }
}
