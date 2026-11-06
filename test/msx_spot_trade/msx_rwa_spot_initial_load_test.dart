import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_rwa_spot_initial_load.dart';

void main() {
  late MSXRwaSpotInitialLoad loader;
  late List<bool> refreshes;
  late List<String> marketData;
  late bool active;
  late bool ready;
  late Completer<void> config;

  setUp(() {
    loader = MSXRwaSpotInitialLoad();
    refreshes = [];
    marketData = [];
    active = true;
    ready = false;
    config = Completer<void>();
  });

  Future<void> load({bool forceRefresh = false}) => loader.run(
        forceRefresh: forceRefresh,
        isActive: () => active,
        hasUsableConfig: () => ready,
        bindConfig: (refresh) async {
          refreshes.add(refresh);
          await config.future;
          if (refresh) ready = true;
        },
        startMarketData: () {
          marketData.add('ticker');
          marketData.add('subscriptions');
        },
      );

  test('首轮绑定完成后才发起行情和订阅，并发触发复用成功结果', () async {
    final initial = load();
    await Future<void>.delayed(Duration.zero);
    final retry = load(forceRefresh: true);
    expect(marketData, isEmpty);
    ready = true;
    config.complete();
    await Future.wait([initial, retry]);

    expect(refreshes, [false]);
    expect(marketData, ['ticker', 'subscriptions']);
  });

  test('首轮缺配置时合并在途重试，并强制补拉一次', () async {
    final initial = load();
    await Future<void>.delayed(Duration.zero);
    final reconnect = load(forceRefresh: true);
    final pull = load(forceRefresh: true);
    config.complete();
    await Future.wait([initial, reconnect, pull]);

    expect(refreshes, [false, true]);
    expect(marketData, ['ticker', 'subscriptions']);
  });

  test('失败后保持无行情，下拉可以启动新一轮强制拉取', () async {
    final initial = load();
    config.complete();
    await initial;
    expect(marketData, isEmpty);

    await load(forceRefresh: true);
    expect(refreshes, [false, true]);
    expect(marketData, ['ticker', 'subscriptions']);
  });

  test('页面销毁时忽略迟到的配置和已排队的重试', () async {
    final initial = load();
    await Future<void>.delayed(Duration.zero);
    final retry = load(forceRefresh: true);
    active = false;
    ready = true;
    config.complete();
    await Future.wait([initial, retry]);

    expect(refreshes, [false]);
    expect(marketData, isEmpty);
  });
}
