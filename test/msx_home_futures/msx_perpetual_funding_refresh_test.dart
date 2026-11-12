import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_fund_rate_model.dart';
import 'package:msx/msx_home_futures/msx_services/msx_perpetual_funding_refresh.dart';

void main() {
  MSXFuturesFundRateModel rate(String symbol) =>
      MSXFuturesFundRateModel.fromMap({
        'symbol': symbol,
        'nextCollectionTime': 1800000000000,
        'collectionInternal': 8,
        'fundingRate': '0.001',
      });

  test('matching response is applied to the current market exactly once',
      () async {
    final result = rate('btc_usdt');
    final writes = <MSXFuturesFundRateModel>[];
    final requested = <String>[];
    await refreshCurrentPerpetualFundingRate(
      symbol: 'btc_usdt',
      isCurrent: () => true,
      fetch: (symbol) async {
        requested.add(symbol);
        return result;
      },
      apply: writes.add,
    );
    expect(requested, ['btc_usdt']);
    expect(writes, [same(result)]);
  });

  // 覆盖实际页面回调的请求门禁：接口未初始化、配置不可用、页面销毁。
  for (final scenario in ['no-api', 'no-config', 'disposed']) {
    test('$scenario does not issue a request or write state', () async {
      var calls = 0;
      var writes = 0;
      await refreshCurrentPerpetualFundingRate(
        symbol: 'btc_usdt',
        isCurrent: () => scenario == 'no-api',
        fetch: scenario == 'no-api'
            ? null
            : (_) async {
                calls++;
                return rate('btc_usdt');
              },
        apply: (_) => writes++,
      );
      expect(calls, 0);
      expect(writes, 0);
    });
  }

  for (final scenario in [
    'changed-symbol',
    'changed-generation',
    'disposed',
    'lost-config'
  ]) {
    test('$scenario while awaiting response discards the result', () async {
      var activeSymbol = 'btc_usdt';
      var generation = 1;
      var mounted = true;
      var configured = true;
      final response = Completer<MSXFuturesFundRateModel>();
      var writes = 0;
      final request = refreshCurrentPerpetualFundingRate(
        symbol: 'btc_usdt',
        isCurrent: () =>
            mounted &&
            configured &&
            generation == 1 &&
            activeSymbol == 'btc_usdt',
        fetch: (_) => response.future,
        apply: (_) => writes++,
      );
      switch (scenario) {
        case 'changed-symbol':
          activeSymbol = 'eth_usdt';
          break;
        case 'changed-generation':
          generation = 3;
          break;
        case 'disposed':
          mounted = false;
          break;
        case 'lost-config':
          configured = false;
          break;
      }
      response.complete(rate('btc_usdt'));
      await request;
      expect(writes, 0);
    });
  }

  test('response for another symbol leaves the current deadline untouched',
      () async {
    var writes = 0;
    await refreshCurrentPerpetualFundingRate(
      symbol: 'btc_usdt',
      isCurrent: () => true,
      fetch: (_) async => rate('eth_usdt'),
      apply: (_) => writes++,
    );
    expect(writes, 0);
  });

  test('API error reaches the countdown retry handler without a state write',
      () async {
    var writes = 0;
    await expectLater(
        refreshCurrentPerpetualFundingRate(
          symbol: 'btc_usdt',
          isCurrent: () => true,
          fetch: (_) async => throw StateError('offline'),
          apply: (_) => writes++,
        ),
        throwsStateError);
    expect(writes, 0);
  });
}
