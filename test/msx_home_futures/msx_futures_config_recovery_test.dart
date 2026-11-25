import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_futures_config_recovery.dart';

void main() {
  test('failed first load sends no symbol requests; retry loads config first',
      () async {
    final recovery = MSXFuturesConfigRecovery();
    var symbol = '';
    final calls = <String>[];
    var available = false;
    Future<void> refresh() => recovery.run(
          isActive: () => true,
          hasUsableConfig: () => symbol.isNotEmpty,
          loadConfig: () async {
            calls.add('config');
            if (available) symbol = 'aapl_usdt';
          },
          onReady: () => calls.add('market:$symbol'),
        );
    await refresh();
    expect(calls, ['config']);
    available = true;
    await refresh();
    expect(calls, ['config', 'config', 'market:aapl_usdt']);
  });

  test(
      'network recovery and pull to refresh share configuration and market load',
      () async {
    final recovery = MSXFuturesConfigRecovery();
    final response = Completer<void>();
    var loads = 0;
    var marketLoads = 0;
    var ready = false;
    Future<void> refresh() => recovery.run(
          isActive: () => true,
          hasUsableConfig: () => ready,
          loadConfig: () async {
            loads++;
            await response.future;
            ready = true;
          },
          onReady: () => marketLoads++,
        );
    final network = refresh();
    final pull = refresh();
    expect(identical(network, pull), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(loads, 1);
    expect(marketLoads, 0);
    response.complete();
    await Future.wait([network, pull]);
    expect(loads, 1);
    expect(marketLoads, 1);
  });

  test('a thrown load failure allows the next recovery attempt', () async {
    final recovery = MSXFuturesConfigRecovery();
    var fail = true;
    var marketLoads = 0;
    Future<void> refresh() => recovery.run(
          isActive: () => true,
          hasUsableConfig: () => true,
          loadConfig: () async {
            if (fail) throw TimeoutException('offline');
          },
          onReady: () => marketLoads++,
        );
    await expectLater(refresh(), throwsA(isA<TimeoutException>()));
    expect(marketLoads, 0);
    fail = false;
    await refresh();
    expect(marketLoads, 1);
  });

  test('leaving during configuration loading prevents market requests',
      () async {
    final recovery = MSXFuturesConfigRecovery();
    final response = Completer<void>();
    var active = true;
    var marketLoads = 0;
    final pending = recovery.run(
      isActive: () => active,
      hasUsableConfig: () => true,
      loadConfig: () => response.future,
      onReady: () => marketLoads++,
    );
    await Future<void>.delayed(Duration.zero);
    active = false;
    response.complete();
    await pending;
    expect(marketLoads, 0);
  });

  test('disposed pages do not start configuration or symbol requests',
      () async {
    final recovery = MSXFuturesConfigRecovery();
    var loads = 0;
    await recovery.run(
      isActive: () => false,
      hasUsableConfig: () => true,
      loadConfig: () async => loads++,
      onReady: () => loads++,
    );
    expect(loads, 0);
  });

  for (final symbol in ['btc_usdt', 'aapl_usdt']) {
    test('only complete configuration releases market requests for $symbol',
        () async {
      final recovery = MSXFuturesConfigRecovery();
      MSXFuturesSymbolModel? config;
      var complete = false;
      final requests = <String>[];
      Future<void> refresh() => recovery.run(
            isActive: () => true,
            hasUsableConfig: () => isUsableFuturesConfig(config),
            loadConfig: () async {
              config = MSXFuturesSymbolModel.fromMap({
                'symbol': symbol,
                if (complete) ...{
                  'baseCoin': symbol.split('_').first,
                  'quoteCoin': 'usdt',
                  'contractSize': 0.001,
                  'minQty': 1,
                },
              });
            },
            onReady: () => requests.add(config!.symbol),
          );
      await refresh();
      expect(requests, isEmpty);
      complete = true;
      await refresh();
      expect(requests, [symbol]);
    });
  }

  test(
      'page gates symbol requests, retries config and releases network listener',
      () {
    // 补充接线检查；时序、失败重试和并发行为由上面的实际恢复器测试覆盖。
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    expect(source, contains('await refreshTradingData();'));
    expect(source, contains('_connectivitySubscription?.cancel()'));
    for (final chart in ['_buildDuoChart', '_buildBottomMiniKline']) {
      final chartStart = source.indexOf('Widget $chart(');
      final chartEnd = source.indexOf('\n  }\n', chartStart);
      expect(
        source.substring(chartStart, chartEnd),
        matches(RegExp(
          r'if\s*\(!_hasUsableConfig\)\s*return const SizedBox\.shrink\(\);'
          r'\s*return MSXTradeKlineSlot\(',
        )),
        reason: chart,
      );
    }
    final fundingStart = source.indexOf('void _fetchFundRate()');
    final fundingEnd = source.indexOf('\n  }\n', fundingStart);
    expect(source.substring(fundingStart, fundingEnd),
        contains('_refreshFundRate().catchError'));
    for (final method in [
      '_refreshFundRate',
      'fetchIndexPrice',
      '_fetchMarkPrice',
      '_fetchSymbolLeverList',
      '_fetchMarketTipsConfig',
    ]) {
      final type = method == '_refreshFundRate' ? 'Future<void>' : 'void';
      final start = source.indexOf('$type $method()');
      final end = source.indexOf('\n  }\n', start);
      expect(source.substring(start, end), contains('!_hasUsableConfig'),
          reason: method);
    }
  });
}
