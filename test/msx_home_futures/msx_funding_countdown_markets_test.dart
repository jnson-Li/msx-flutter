import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_services/msx_perpetual_funding_refresh.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

void main() {
  const markets = [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.simUType,
    MSXKlineMarketType.simCType,
    MSXKlineMarketType.forceType,
    MSXKlineMarketType.rwaFutures,
  ];

  // 使用各市场真实 Provider 与共用倒计时/刷新方法，接口以可控 Future 隔离。
  // 所有市场走相同的最后一秒与切周期时序，响应仅写入所属市场。
  for (final market in markets) {
    testWidgets(
        '${market.name} shares local countdown and keeps market data isolated',
        (tester) async {
      const epoch = 1800000000000;
      final started = tester.binding.clock.now();
      int elapsed() =>
          tester.binding.clock.now().difference(started).inMilliseconds;
      final container = ProviderContainer();
      addTearDown(container.dispose);
      MSXFuturesFundRateModel rate(int deadline) =>
          MSXFuturesFundRateModel.fromMap({
            'symbol': 'btc_usdt',
            'nextCollectionTime': deadline,
            'collectionInternal': 8,
            'fundingRate': '0.001',
          });
      final provider = futuresStateProvider(type: market);
      container.read(provider.notifier).updateFundRateM(rate(epoch + 1500));
      final others = {
        for (final other in markets.where((other) => other != market))
          other: container.read(futuresStateProvider(type: other)).fundRateM,
      };
      final response = Completer<MSXFuturesFundRateModel>();
      var requests = 0;
      expect(usesFuturesFundingCountdown(market, isDelivery: false), isTrue);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Consumer(builder: (context, ref, child) {
          final current =
              ref.watch(provider.select((state) => state.fundRateM));
          return MSXPerpetualFundingCountdown(
            symbol: current.symbol,
            nextCollectionTime: current.nextCollectionTime,
            now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
            elapsedMilliseconds: elapsed,
            refresh: () => refreshCurrentPerpetualFundingRate(
              symbol: current.symbol,
              isCurrent: () => true,
              fetch: (_) {
                requests++;
                return response.future;
              },
              apply: container.read(provider.notifier).updateFundRateM,
            ),
            builder: (context, text) => Text(text),
          );
        })),
      ));
      expect(find.text('00:00:01'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('00:00:01'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('00:00:00'), findsOneWidget);
      expect(requests, 0);
      await tester.pump(const Duration(milliseconds: 998));
      expect(requests, 0);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('00:00:00'), findsOneWidget);
      expect(requests, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(requests, 1);
      response.complete(rate(epoch + elapsed() + 3600000));
      await tester.pump(Duration.zero);
      expect(find.text('01:00:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:59:59'), findsOneWidget);
      expect(requests, 1);
      // 预测和普通 U 本位沿用现有共享状态；RWA、模拟盘和币本位保持独立。
      for (final entry in others.entries) {
        final otherProvider = futuresStateProvider(type: entry.key);
        final expected = identical(otherProvider, provider)
            ? container.read(provider).fundRateM
            : entry.value;
        expect(container.read(otherProvider).fundRateM, same(expected),
            reason: 'preserve provider boundary: ${entry.key.name}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
