import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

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

/// 可控的目录请求：每次调用登记版本，并由测试决定何时、如何返回。
class _Requests {
  final versions = <String?>[];
  final pending = <Completer<MSXSpotMarketConfigVersion>>[];

  Future<MSXSpotMarketConfigVersion> call(String? version) {
    versions.add(version);
    final c = Completer<MSXSpotMarketConfigVersion>();
    pending.add(c);
    return c.future;
  }
}

Future<void> _tick() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _MemoryStorage storage;
  late String scope;
  late MSXRwaDirectoryStore store;

  setUp(() {
    storage = _MemoryStorage();
    scope = 'h|en';
    store = MSXRwaDirectoryStore(storage: storage, scope: () => scope);
    store.save(
        MSXSpotMarketConfigVersion(version: 'v1', symbols: [_market('aapl')]));
  });

  MSXSpotMarketConfigRepository build(_Requests r) =>
      MSXSpotMarketConfigRepository.rwa(
        loader: r.call,
        store: store,
        scope: () => scope,
      );

  group('强制刷新必须发出不带版本的全量请求', () {
    test('后台带版本校验在途时强刷：至少再发出一次不带版本的请求', () async {
      final r = _Requests();
      final directory = build(r);

      // 后台校验：非强制，带上本地版本。
      final background = directory.loadRwaDirectory();
      await _tick();
      expect(r.versions, ['v1']);

      // 用户下拉刷新：必须拿到全量。
      final refresh = directory.loadRwaDirectory(refresh: true);
      await _tick();

      // 后台校验返回"版本一致"。
      r.pending[0]
          .complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      await _tick();
      // 强刷应当已经（或随后）发出全量请求。
      if (r.pending.length > 1) {
        r.pending[1].complete(MSXSpotMarketConfigVersion(
            version: 'v2', symbols: [_market('nvda')]));
      }
      await Future.wait([background, refresh]);

      expect(r.versions.contains(null), isTrue,
          reason: '强刷没有发出不带版本的全量请求，实际请求版本: ${r.versions}');
      expect(
          directory.peekAllMarketConfig().map((e) => e.symbol), ['nvda_usdt'],
          reason: '强刷应该拿到全量目录');
    });

    test('强刷返回时拿到的是它自己那次全量请求的结果', () async {
      final r = _Requests();
      final directory = build(r);
      final background = directory.loadRwaDirectory();
      await _tick();
      final refresh = directory.loadRwaDirectory(refresh: true);
      await _tick();

      r.pending[0]
          .complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      await _tick();
      for (var i = 1; i < r.pending.length; i++) {
        r.pending[i].complete(MSXSpotMarketConfigVersion(
            version: 'v3', symbols: [_market('tsla')]));
      }
      final result = await refresh;
      await background;

      expect(result.map((e) => e.symbol), ['tsla_usdt']);
    });

    test('没有后台校验在途时强刷：仍然只发一次不带版本的请求', () async {
      final r = _Requests();
      final directory = build(r);

      final refresh = directory.loadRwaDirectory(refresh: true);
      await _tick();
      r.pending[0].complete(MSXSpotMarketConfigVersion(
          version: 'v2', symbols: [_market('nvda')]));
      await refresh;

      expect(r.versions, [null]);
    });

    test('多个非强制调用并发：仍然共享同一次请求，不重复发', () async {
      final r = _Requests();
      final directory = build(r);

      final a = directory.loadRwaDirectory();
      final b = directory.loadRwaDirectory();
      await _tick();
      r.pending[0]
          .complete(MSXSpotMarketConfigVersion(version: 'v1', symbols: []));
      await Future.wait([a, b]);

      expect(r.versions.length, 1);
    });
  });

  group('后台校验与强刷遇到切换语言', () {
    test('后台请求因切换语言被丢弃：等待它的调用方不会提前返回空目录', () async {
      final r = _Requests();
      final directory = build(r);
      // 新语言下也有可恢复的快照，避免空目录掩盖问题。
      MSXRwaDirectoryStore(storage: storage, scope: () => 'h|zh_CN').save(
          MSXSpotMarketConfigVersion(version: 'zv1', symbols: [_market('zh')]));

      final first = directory.loadRwaDirectory();
      await _tick();
      final second = directory.loadRwaDirectory();
      await _tick();
      // 请求在途时用户切换语言：旧响应属于旧范围。
      scope = 'h|zh_CN';
      r.pending[0].complete(MSXSpotMarketConfigVersion(
          version: 'v-en', symbols: [_market('aapl')]));
      await _tick();
      // 重试为新语言发出的请求。
      for (var i = 1; i < r.pending.length; i++) {
        r.pending[i]
            .complete(MSXSpotMarketConfigVersion(version: 'zv1', symbols: []));
      }
      final results = await Future.wait([first, second]);

      for (final result in results) {
        expect(result.map((e) => e.symbol), ['zh_usdt'],
            reason: '两个调用方都应拿到新语言的目录，而不是空或旧语言');
      }
    });

    test('强刷等待期间切换语言：强刷对新语言发出全量请求', () async {
      final r = _Requests();
      final directory = build(r);

      final background = directory.loadRwaDirectory();
      await _tick();
      final refresh = directory.loadRwaDirectory(refresh: true);
      await _tick();
      scope = 'h|zh_CN';
      r.pending[0].complete(MSXSpotMarketConfigVersion(
          version: 'v-en', symbols: [_market('aapl')]));
      await _tick();
      for (var i = 1; i < r.pending.length; i++) {
        r.pending[i].complete(MSXSpotMarketConfigVersion(
            version: 'zv1', symbols: [_market('zh')]));
      }
      await Future.wait([background, refresh]);

      // 新语言下没有版本，请求必然不带版本；关键是最终得到新语言目录。
      expect(r.versions.last, isNull);
      expect(directory.peekAllMarketConfig().map((e) => e.symbol), ['zh_usdt']);
    });
  });
}
