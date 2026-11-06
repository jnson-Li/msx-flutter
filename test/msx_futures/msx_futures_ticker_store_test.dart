import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

MSXFuturesTicker quote(String symbol, String price, {int? time}) =>
    MSXFuturesTicker.fromJson({'s': symbol, 'c': price, 't': time},
        applyOpenPrice: false);

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  // 用可控 HTTP 完成时序和时钟验证跨入口复用，不依赖网络或原生插件。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures
  ]) {
    group(market.name, () {
      test('首页、行情和交易弹层并发及连续加载只请求一次', () async {
        final pending = Completer<List<MSXFuturesTicker>>();
        var calls = 0;
        final store = MSXFuturesTickerStore(loader: (_) {
          calls++;
          return pending.future;
        });
        final home = store.load(market);
        final list = store.load(market);
        final drawer = store.load(market, refresh: true);
        expect(calls, 1);
        pending.complete([quote('BTC-USDT', '0.580000000000000001')]);
        for (final request in [home, list, drawer]) {
          expect((await request).single.close, '0.580000000000000001');
        }
        await store.load(market);
        expect(calls, 1);
      });

      test('过期和显式刷新重拉 HTTP，WS 不延长完整快照有效期', () async {
        var now = DateTime(2026);
        var calls = 0;
        final store = MSXFuturesTickerStore(
            clock: () => now,
            loader: (_) async {
              calls++;
              return [quote('btc_usdt', '$calls')];
            });
        await store.load(market);
        now = now.add(const Duration(seconds: 29));
        store.update(market, [quote('btc_usdt', '9')]);
        expect((await store.load(market)).single.close, '9');
        expect(calls, 1);
        now = now.add(const Duration(seconds: 1));
        expect((await store.load(market)).single.close, '2');
        await store.load(market, refresh: true);
        expect(calls, 3);
      });

      test('HTTP 更新通知所有监听者，完整快照移除已下架数据', () async {
        var rows = [quote('btc_usdt', '1'), quote('old_usdt', '2')];
        final store = MSXFuturesTickerStore(loader: (_) async => rows);
        final first = <List<MSXFuturesTicker>>[];
        final second = <List<MSXFuturesTicker>>[];
        final sub1 = store.changes(market).listen(first.add);
        final sub2 = store.changes(market).listen(second.add);
        addTearDown(sub1.cancel);
        addTearDown(sub2.cancel);
        await store.load(market);
        rows = [quote('btc_usdt', '3')];
        await store.load(market, refresh: true);
        expect(first.last.single.close, '3');
        expect(second.last.single.close, '3');
        expect(store.peek(market).map((e) => e.symbol), ['btc_usdt']);
      });

      test('慢 HTTP 不覆盖请求期间的 WS，其他币对正常更新', () async {
        final pending = Completer<List<MSXFuturesTicker>>();
        final store = MSXFuturesTickerStore(loader: (_) => pending.future);
        final request = store.load(market);
        store.update(market, [quote('BTC-USDT', '110')]);
        pending.complete([quote('btc_usdt', '100'), quote('eth_usdt', '200')]);
        expect((await request).map((e) => e.close), ['110', '200']);
        expect(MSXFuturesTickerStore.legacy(store.peek(market).first).symbol,
            'BTC-USDT');
      });

      test('已有较新时间行情时拒绝旧 HTTP，取消监听不影响其他消费者', () async {
        final store = MSXFuturesTickerStore(
            loader: (_) async => [quote('btc_usdt', '100', time: 1700000000)]);
        var first = 0;
        var second = 0;
        final sub1 = store.changes(market).listen((_) => first++);
        final sub2 = store.changes(market).listen((_) => second++);
        addTearDown(sub2.cancel);
        store.update(market, [quote('btc_usdt', '110', time: 1700000001000)]);
        await sub1.cancel();
        expect((await store.load(market)).single.close, '110');
        expect(first, 1);
        expect(second, 2);
      });

      test('失败保留 WS 和旧快照，错误可观察且允许重试', () async {
        var fail = false;
        final store = MSXFuturesTickerStore(loader: (_) async {
          if (fail) throw StateError('offline');
          return [quote('btc_usdt', '1')];
        });
        await store.load(market);
        fail = true;
        await expectLater(store.load(market, refresh: true), throwsStateError);
        expect(store.peek(market).single.close, '1');
        store.update(market, [quote('btc_usdt', '2')]);
        expect((await store.load(market)).single.close, '2');
        fail = false;
        expect((await store.load(market, refresh: true)).single.close, '1');
      });

      test('空快照可缓存，WS 增量不清空其他交易对，旧时间推送被拒绝', () async {
        var calls = 0;
        final store = MSXFuturesTickerStore(loader: (_) async {
          calls++;
          return [];
        });
        expect(await store.load(market), isEmpty);
        expect(await store.load(market), isEmpty);
        expect(calls, 1);
        store.update(market, [
          quote('btc_usdt', '2', time: 1700000001000),
          quote('eth_usdt', '3')
        ]);
        store.update(market, [quote('BTC-USDT', '1', time: 1700000000)]);
        expect(store.peek(market).map((e) => e.close), ['2', '3']);
      });
    });
  }

  test('相同 symbol 的普通、币本位、RWA 和模拟盘行情互不污染', () async {
    final store = MSXFuturesTickerStore(
        loader: (market) async => [quote('same_usdt', market.name)]);
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.rwaFutures,
      MSXKlineMarketType.simUType
    ]) {
      await store.load(market);
      expect(store.peek(market).single.close, market.name);
    }
    store.update(MSXKlineMarketType.rwaFutures, [quote('same_usdt', 'new')]);
    expect(store.peek(MSXKlineMarketType.uType).single.close, 'uType');
  });
}
