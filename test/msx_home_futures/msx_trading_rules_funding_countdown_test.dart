import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_single_fund_rate_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_fund_rate_model.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_trading_rules_funding_countdown.dart';

void main() {
  const epoch = 1800000000000;
  MSXTradingRulesFundingSnapshot snapshot(int deadline,
          {String symbol = 'btc_usdt', String rate = '0.58'}) =>
      MSXTradingRulesFundingSnapshot(
        symbol: symbol,
        fundingRate: rate,
        nextCollectionTime: deadline,
      );

  test('both repository models preserve raw decimal rates for display', () {
    for (final entry in {
      '0.58': '58.0000%',
      '0.000000000000000001': '0.0000%',
      '0': '0.0000%',
      '-0.001234569': '-0.1234%',
      '123456789012345678.123456': '12345678901234567812.3456%',
      'invalid': null,
    }.entries) {
      final json = <String, dynamic>{
        'symbol': 'btc_usdt',
        'fundingRate': entry.key,
        'nextCollectionTime': epoch,
      };
      final trade = MSXFuturesFundRateModel.fromMap(json);
      final kline = MSXFundingSingleRatesModel.fromJson(json);
      expect(
          snapshot(epoch, rate: trade.fundingRateText).percentage, entry.value);
      expect(
          snapshot(epoch, rate: kline.fundingRateText).percentage, entry.value);
    }
  });

  // 分别模拟两个入口的 Repository 响应模型，验证它们实际观察到的相同计时行为。
  for (final endpoint in ['trade-rules', 'kline-rules']) {
    testWidgets(
        '$endpoint changes cycle immediately with one in-flight request',
        (tester) async {
      final started = tester.binding.clock.now();
      int elapsed() =>
          tester.binding.clock.now().difference(started).inMilliseconds;
      var calls = 0;
      final next = Completer<MSXTradingRulesFundingSnapshot?>();
      await tester.pumpWidget(MaterialApp(
        home: MSXTradingRulesFundingCountdown(
          symbol: 'btc_usdt',
          market: endpoint,
          now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
          elapsedMilliseconds: elapsed,
          load: () async {
            calls++;
            if (calls > 1) return next.future;
            final json = <String, dynamic>{
              'symbol': 'btc_usdt',
              'fundingRate': '0.58',
              'nextCollectionTime': epoch + 1500,
            };
            if (endpoint == 'trade-rules') {
              final rate = MSXFuturesFundRateModel.fromMap(json);
              return snapshot(rate.nextCollectionTime,
                  rate: rate.fundingRateText);
            }
            final rate = MSXFundingSingleRatesModel.fromJson(json);
            return snapshot(rate.nextCollectionTime!,
                rate: rate.fundingRateText);
          },
          builder: (_, text) => Text(text),
        ),
      ));
      await tester.pump();
      expect(find.text('58.0000%/00:00:02'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('58.0000%/00:00:01'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('58.0000%/00:00:00'), findsOneWidget);
      expect(calls, 2);
      await tester.pump(const Duration(seconds: 3));
      expect(calls, 2);
      next.complete(snapshot(epoch + elapsed() + 3600000));
      await tester.pump();
      await tester.pump();
      expect(find.text('58.0000%/01:00:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('58.0000%/00:59:59'), findsOneWidget);
      expect(calls, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'empty invalid and failed initial responses retry every two seconds',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: MSXTradingRulesFundingCountdown(
        symbol: 'btc_usdt',
        market: 'rwa',
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch),
        load: () async {
          calls++;
          if (calls == 1) throw StateError('unavailable');
          if (calls == 2) return null;
          if (calls == 3) return snapshot(0);
          if (calls == 4) return snapshot(epoch + 1000, symbol: 'other');
          if (calls == 5) return snapshot(epoch + 1000, rate: 'invalid');
          return snapshot(epoch + 1000);
        },
        builder: (_, text) => Text(text),
      ),
    ));
    await tester.pump();
    expect(find.text('--/--'), findsOneWidget);
    for (var i = 1; i <= 5; i++) {
      await tester.pump(const Duration(milliseconds: 1999));
      expect(calls, i);
      await tester.pump(const Duration(milliseconds: 1));
      expect(calls, i + 1);
    }
    expect(find.text('58.0000%/00:00:01'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 6);
  });

  testWidgets('dispose cancels the initial empty-data retry timer',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: MSXTradingRulesFundingCountdown(
        symbol: 'btc_usdt',
        market: 'u',
        load: () async {
          calls++;
          return null;
        },
        builder: (_, text) => Text(text),
      ),
    ));
    await tester.pump();
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expired response and errors use the shared bounded retry',
      (tester) async {
    final started = tester.binding.clock.now();
    int elapsed() =>
        tester.binding.clock.now().difference(started).inMilliseconds;
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: MSXTradingRulesFundingCountdown(
        symbol: 'btc_usdt',
        market: 'sim',
        now: () => DateTime.fromMillisecondsSinceEpoch(epoch + elapsed()),
        elapsedMilliseconds: elapsed,
        load: () async {
          calls++;
          if (calls == 3) throw StateError('unavailable');
          return snapshot(epoch + 1000);
        },
        builder: (_, text) => Text(text),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    for (var i = 2; i <= 3; i++) {
      await tester.pump(const Duration(milliseconds: 1999));
      expect(calls, i);
      await tester.pump(const Duration(milliseconds: 1));
      expect(calls, i + 1);
      expect(find.text('58.0000%/00:00:00'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'market and symbol switches discard old responses and dispose timers',
      (tester) async {
    final requests = <Completer<MSXTradingRulesFundingSnapshot?>>[];
    Future<void> show(String market, String symbol) async {
      await tester.pumpWidget(MaterialApp(
        home: MSXTradingRulesFundingCountdown(
          symbol: symbol,
          market: market,
          now: () => DateTime.fromMillisecondsSinceEpoch(epoch),
          load: () {
            final request = Completer<MSXTradingRulesFundingSnapshot?>();
            requests.add(request);
            return request.future;
          },
          builder: (_, text) => Text(text),
        ),
      ));
    }

    await show('u', 'btc_usdt');
    await show('rwa', 'btc_usdt');
    await show('rwa', 'aapl_usdt');
    requests[0].complete(snapshot(epoch + 1000));
    requests[1].complete(snapshot(epoch + 2000));
    await tester.pump();
    expect(find.text('--/--'), findsOneWidget);
    requests[2].complete(snapshot(epoch + 3000, symbol: 'aapl_usdt'));
    await tester.pump();
    await tester.pump();
    expect(find.text('58.0000%/00:00:03'), findsOneWidget);
    await show('sim', 'btc_usdt');
    await tester.pumpWidget(const SizedBox.shrink());
    requests[3].complete(null);
    await tester.pump(const Duration(seconds: 10));
    expect(requests, hasLength(4));
    expect(tester.takeException(), isNull);
  });
}
