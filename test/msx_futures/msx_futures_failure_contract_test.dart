import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_price_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

class _Request implements MSXRequest {
  dynamic result;
  bool fails = false;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    // RWA 行情走 getGzipJson，其余仍走 get，两者对调用方的返回契约一致。
    if (invocation.memberName == #get ||
        invocation.memberName == #getGzipJson) {
      return fails
          ? Future<dynamic>.error(StateError('offline'))
          : Future<dynamic>.value(result);
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  const markets = [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.cType
  ];
  // 走真实旧 Repository/缓存调用链，覆盖生产网络层可能返回 null 的错误契约。
  for (final market in markets) {
    for (final fails in [false, true]) {
      test('${market.name} 请求失败或返回 null 时旧入口安全降级 fails=$fails', () async {
        final request = _Request()..fails = fails;
        final store =
            MSXFuturesTickerStore(request: request, maxAge: Duration.zero);
        final repo = MSXFuturesQuotaRepo(tickerStore: store);
        final cache = MSXFuturesTickersCacheManager(tickerStore: store);
        final api = market.futuresMarketKey();
        expect(await repo.obtainFuturesTickers(typeApi: api), isNull);
        expect(await repo.obtainFuturesTickersFromCache(typeApi: api), isNull);
        expect(await cache.getTickersFromCache(typeApi: api), isNull);
        expect(
            await repo.obtainTabSymbolTickers(
                tabList: [], typeApi: api, isOptional: false),
            isEmpty);
        request.fails = false;
        request.result = [
          {'s': 'AAPL-USDT', 'c': '0.580000000000000001'}
        ];
        expect((await repo.obtainFuturesTickers(typeApi: api))!.single.symbol,
            'AAPL-USDT');
        request.fails = fails;
        request.result = null;
        final old = (await cache.getTickersFromCache(typeApi: api))!.single;
        expect(old.symbol, 'AAPL-USDT');
        expect(old.close, '0.580000000000000001');
        expect((await repo.obtainFuturesTickers(typeApi: api))!.single.close,
            old.close);
        expect(
            cache.getTickerFromCache(symbol: 'aapl_usdt', typeApi: api)!.symbol,
            'AAPL-USDT');
      });
    }
  }

  // 六个刷新任务逐一失败时，其余任务都必须执行，且调用方不收到未捕获异常。
  for (var failedTask = 0; failedTask < 6; failedTask++) {
    test('全局刷新隔离第 $failedTask 个任务的失败', () async {
      final calls = <String>[];
      final store = MSXFuturesTickerStore(loader: (market) async {
        final index = markets.indexOf(market);
        calls.add('ticker:${market.name}');
        if (index == failedTask) throw StateError('offline');
        return [
          MSXFuturesTicker.fromJson({'s': 'AAPL-USDT', 'c': '350'},
              applyOpenPrice: false)
        ];
      });
      final cache = MSXFuturesTickersCacheManager(
          tickerStore: store,
          markPriceLoader: (market) async {
            calls.add('mark:${market.name}');
            if (markets.indexOf(market) + 3 == failedTask) {
              throw StateError('offline');
            }
            return <MSXFuturesPriceModel>[];
          });
      await cache.refreshTickers();
      expect(calls, [
        for (final market in markets) 'ticker:${market.name}',
        for (final market in markets) 'mark:${market.name}'
      ]);
      calls.clear();
      await cache.refreshTickers();
      expect(calls, hasLength(6));
    });
  }
}
