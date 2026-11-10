import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_futures_config_recovery.dart';
import 'package:msx/msx_home_futures/msx_futures_symbol_selector.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

const market = MSXKlineMarketType.rwaFutures;
MSXFuturesSymbolModel config(String symbol) => MSXFuturesSymbolModel.fromMap({
      'symbol': symbol,
      'isDisplay': true,
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'minQty': 1,
      'pricePrecision': 2,
      'quantityPrecision': 0,
    });

void main() {
  // 直接驱动交易页实际使用的配置恢复器、默认币对选择和共享 Repository，
  // 区分“首页已就绪”与“后台刷新未返回”的完成时序，所有 HTTP 都用 Completer 隔离。
  test('首页目录已就绪，交易初始化不再重复发请求', () async {
    var calls = 0;
    final repository = MSXFuturesMarketDataRepository(loader: (_) async {
      calls++;
      return [config('aapl_usdt')];
    });
    await repository.load(market); // 首页加载目录。
    final recovery = MSXFuturesConfigRecovery();
    MSXFuturesSymbolModel? selected;
    var ready = false;
    await recovery.run(
      isActive: () => true,
      hasUsableConfig: () => isUsableFuturesConfig(selected),
      loadConfig: () async {
        selected = selectDefaultRwaFuturesSymbol(await repository.load(market));
      },
      onReady: () => ready = true,
    );
    expect(calls, 1);
    expect(selected?.symbol, 'aapl_usdt');
    expect(ready, isTrue);
  });

  for (final fail in [false, true]) {
    test('后台刷新未结束时，交易仍立即读取有效缓存 fail=$fail', () async {
      final refreshResponse = Completer<List<MSXFuturesSymbolModel>>();
      var calls = 0;
      final repository = MSXFuturesMarketDataRepository(loader: (_) {
        calls++;
        if (calls == 1) return Future.value([config('aapl_usdt')]);
        return refreshResponse.future;
      });
      await repository.load(market);
      final refresh = repository.load(market, refresh: true);
      final refreshFailure =
          fail ? expectLater(refresh, throwsStateError) : null;
      MSXFuturesSymbolModel? selected;
      var ready = false;
      final trade = MSXFuturesConfigRecovery().run(
        isActive: () => true,
        hasUsableConfig: () => isUsableFuturesConfig(selected),
        loadConfig: () async {
          selected =
              selectDefaultRwaFuturesSymbol(await repository.load(market));
        },
        onReady: () => ready = true,
      );
      await Future<void>.delayed(Duration.zero);
      expect(ready, isTrue, reason: '后台 HTTP 还未完成，首屏也应完成币对绑定');
      expect(selected?.symbol, 'aapl_usdt');
      expect(calls, 2);
      if (fail) {
        refreshResponse.completeError(StateError('offline'));
        await refreshFailure;
        expect(repository.peek(market).single.symbol, 'aapl_usdt');
      } else {
        refreshResponse.complete([config('tsla_usdt')]);
        await refresh;
        expect(repository.peek(market).single.symbol, 'tsla_usdt');
      }
      await trade;
    });
  }

  test('目录过期后不跳过重新校验，冷启动或显式重试仍等待请求', () async {
    var now = DateTime(2026);
    var calls = 0;
    final pending = Completer<List<MSXFuturesSymbolModel>>();
    final repository = MSXFuturesMarketDataRepository(
        clock: () => now,
        loader: (_) {
          calls++;
          return calls == 1
              ? Future.value([config('aapl_usdt')])
              : pending.future;
        });
    await repository.load(market);
    now = now.add(const Duration(seconds: 30));
    final stale = repository.load(market);
    final retry = repository.load(market, refresh: true);
    expect(identical(stale, retry), isTrue);
    expect(calls, 2);
    pending.complete([config('tsla_usdt')]);
    expect((await stale).single.symbol, 'tsla_usdt');
    expect((await retry).single.symbol, 'tsla_usdt');
  });

  test('RWA 暖目录首开复用，显式重试绕过缓存，失败保留旧目录', () async {
    var calls = 0;
    final repository = MSXFuturesMarketDataRepository(loader: (_) async {
      if (++calls == 1) return [config('aapl_usdt')];
      throw StateError('offline');
    });
    Future<List<MSXFuturesSymbolModel>> load(bool force) => repository.load(
          market,
          refresh: shouldRefreshFuturesDirectory(market, forceRefresh: force),
        );

    await load(false);
    expect((await load(false)).single.symbol, 'aapl_usdt');
    expect(calls, 1);
    await expectLater(load(true), throwsStateError);
    expect(calls, 2);
    expect(repository.peek(market).single.symbol, 'aapl_usdt');
    expect(shouldRefreshFuturesDirectory(MSXKlineMarketType.uType,
        forceRefresh: false), isTrue);
  });
}
