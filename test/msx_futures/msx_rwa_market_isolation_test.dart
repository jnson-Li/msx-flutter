import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_favorites_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

const rwa = MSXKlineMarketType.rwaFutures;
const ordinary = MSXKlineMarketType.uType;
MSXFuturesSymbolModel symbol(String name,
        {int precision = 2, bool display = true}) =>
    MSXFuturesSymbolModel.fromMap({
      'symbol': name,
      'isDisplay': display,
      'pricePrecision': precision,
      'contractType': 'PERPETUAL'
    });

void main() {
  group('market configuration', () {
    test(
        'direct detail entry resolves RWA without initialising ordinary markets',
        () async {
      final calls = <MSXKlineMarketType>[];
      final repo = MSXFuturesMarketDataRepository(loader: (market) async {
        calls.add(market);
        return [symbol('nvda_usdt', precision: 3)];
      });
      expect(repo.peek(rwa), isEmpty);
      expect((await repo.resolve(rwa, 'nvda_usdt'))?.pricePrecision, 3);
      expect(await repo.resolve(rwa, 'unknown'), isNull);
      expect(calls, [rwa]);
      expect(MSXFuturesMarketDataRepository.marketForApi('rwa-futures'), rwa);
      expect(() => MSXFuturesMarketDataRepository.marketForApi('unknown'),
          throwsArgumentError);
    });
    test('same symbol retains separate RWA/U/C/demo precision and cache',
        () async {
      final calls = <MSXKlineMarketType>[];
      final repo = MSXFuturesMarketDataRepository(loader: (market) async {
        calls.add(market);
        return [symbol('same_usdt', precision: int.parse(market.value))];
      });
      for (final market in [
        ordinary,
        rwa,
        MSXKlineMarketType.cType,
        MSXKlineMarketType.simUType
      ]) {
        await repo.load(market);
        expect(repo.symbol(market, 'same_usdt')?.pricePrecision,
            int.parse(market.value));
        await repo.load(market);
      }
      expect(calls.length, 4);
      await repo.load(rwa, refresh: true);
      expect(calls.last, rwa);
      expect(calls.length, 5);
    });
    test('concurrent first loads merge; failure retries without U fallback',
        () async {
      final pending = Completer<List<MSXFuturesSymbolModel>>();
      var count = 0;
      final repo = MSXFuturesMarketDataRepository(loader: (_) {
        count++;
        return pending.future;
      });
      final first = repo.load(rwa);
      final second = repo.load(rwa);
      expect(identical(first, second), isTrue);
      pending.complete([symbol('nvda_usdt')]);
      await first;
      expect(count, 1);
      expect(repo.peek(ordinary), isEmpty);
      var failed = true;
      final retry = MSXFuturesMarketDataRepository(loader: (_) async {
        if (failed) throw StateError('offline');
        return [symbol('nvda_usdt')];
      });
      await expectLater(retry.load(rwa), throwsStateError);
      expect(retry.peek(rwa), isEmpty);
      failed = false;
      expect((await retry.load(rwa)).single.symbol, 'nvda_usdt');
    });
    test('refresh failure preserves last RWA snapshot', () async {
      var fail = false;
      final repo = MSXFuturesMarketDataRepository(loader: (_) async {
        if (fail) throw StateError('offline');
        return [symbol('nvda_usdt')];
      });
      await repo.load(rwa);
      fail = true;
      await expectLater(repo.load(rwa, refresh: true), throwsStateError);
      expect(repo.peek(rwa).single.symbol, 'nvda_usdt');
    });
  });
  group('market favorites', () {
    String? account;
    late MSXFuturesMarketDataRepository config;
    late Map<MSXKlineMarketType, List<MSXOptionalFuturesSymbol>> local;
    setUp(() {
      account = null;
      local = {};
      config = MSXFuturesMarketDataRepository(
          loader: (market) async => [
                symbol(market == rwa ? 'nvda_usdt' : 'btc_usdt'),
                symbol('shared_usdt'),
                symbol('hidden_usdt', display: false)
              ]);
    });
    MSXFuturesFavoritesRepository repository(
            {MSXFavoriteReader? read,
            MSXFavoriteWriter? write,
            MSXFavoriteMutation? mutate}) =>
        MSXFuturesFavoritesRepository(
            config: config,
            account: () => account,
            remoteRead: read ?? (_) async => [],
            remoteWrite: write ?? (_, __) async {},
            remoteMutation: mutate ?? (_, __, ___) async {},
            localRead: (m) => local[m] ?? [],
            localWrite: (m, list) => local[m] = list);
    test('anonymous add/remove/reorder/bulk preserve independent markets',
        () async {
      final repo =
          repository(read: (_) async => throw StateError('private request'));
      await repo.set(ordinary, 'btc_usdt', add: true);
      await repo.set(rwa, 'nvda_usdt', add: true);
      await repo.set(rwa, 'shared_usdt', add: true);
      expect((await repo.load(ordinary)).single.symbol, 'btc_usdt');
      expect((await repo.load(rwa)).map((e) => e.symbol),
          ['shared_usdt', 'nvda_usdt']);
      await repo.update(rwa,
          ['nvda_usdt', 'btc_usdt', 'hidden_usdt', 'nvda_usdt', 'shared_usdt']);
      expect(local[rwa]!.map((e) => e.symbol), ['nvda_usdt', 'shared_usdt']);
      await repo.set(rwa, 'nvda_usdt', add: false);
      await repo.set(rwa, 'absent', add: false);
      expect(local[rwa]!.single.symbol, 'shared_usdt');
      expect(local[ordinary]!.single.symbol, 'btc_usdt');
      await expectLater(
          repo.set(rwa, 'btc_usdt', add: true), throwsArgumentError);
    });
    test(
        'login loads server RWA; logout returns local; mutations retain market',
        () async {
      final calls = <String>[];
      local[rwa] = [MSXOptionalFuturesSymbol(symbol: 'shared_usdt')];
      final repo = repository(read: (m) async {
        calls.add('read:${m.name}');
        return ['nvda_usdt', 'btc_usdt', 'hidden_usdt'];
      }, write: (m, s) async {
        calls.add('write:${m.name}:${s.join(",")}');
      }, mutate: (m, s, add) async {
        calls.add('mutate:${m.name}:$s:$add');
      });
      account = 'test-account';
      expect((await repo.load(rwa)).single.symbol, 'nvda_usdt');
      await repo.set(rwa, 'nvda_usdt', add: false);
      await repo.set(rwa, 'nvda_usdt', add: true);
      await repo.update(rwa, ['nvda_usdt', 'btc_usdt']);
      expect(calls, [
        'read:rwaFutures',
        'mutate:rwaFutures:nvda_usdt:false',
        'mutate:rwaFutures:nvda_usdt:true',
        'write:rwaFutures:nvda_usdt'
      ]);
      account = null;
      expect((await repo.load(rwa)).single.symbol, 'shared_usdt');
      expect(calls.length, 4);
    });
    test('account change drops pending response; server failure stays visible',
        () async {
      final pending = Completer<List<String>>();
      account = 'account-a';
      final repo = repository(read: (_) => pending.future);
      final request = repo.load(rwa);
      await Future<void>.delayed(Duration.zero);
      account = 'account-b';
      pending.complete(['nvda_usdt']);
      expect(await request, isEmpty);
      expect(local, isEmpty);
      final failed = repository(read: (_) async => throw StateError('offline'));
      await expectLater(failed.load(rwa), throwsStateError);
    });

    test(
        'failed authenticated writes propagate without changing local favorites',
        () async {
      account = 'test-account';
      local[rwa] = [MSXOptionalFuturesSymbol(symbol: 'shared_usdt')];
      final repo = repository(
          write: (_, __) async => throw StateError('offline'),
          mutate: (_, __, ___) async => throw StateError('offline'));
      await expectLater(
          repo.set(rwa, 'nvda_usdt', add: true), throwsStateError);
      await expectLater(repo.update(rwa, ['nvda_usdt']), throwsStateError);
      expect(local[rwa]!.single.symbol, 'shared_usdt');
    });
    test('RWA uses shared favorites endpoints and independent persistent keys', () {
      for (final action in ['list', 'add', 'cancel', 'update']) {
        expect(MSXFuturesFavoritesRepository.collectionPath(rwa, action),
            '/ex/future-u/user/user/collection/$action');
      }
      expect(MSXFuturesQuotaPrefs.optionalKey(ordinary),
          'optionalSymbolListFutures');
      final keys = [
        ordinary,
        rwa,
        MSXKlineMarketType.cType,
        MSXKlineMarketType.simUType
      ].map(MSXFuturesQuotaPrefs.optionalKey).toSet();
      expect(keys.length, 4);
    });
  });
}
