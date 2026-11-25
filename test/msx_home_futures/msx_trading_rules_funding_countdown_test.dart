import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_single_fund_rate_model.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_fund_rate_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

// 挂载两个真实页面的 State，替换非资金费率请求与表格布局；执行页面自身的定时、换周期和释放代码。
void main() {
  for (final information in [false, true]) {
    testWidgets('${information ? '信息页' : '规则列表'} 恢复独立计时且百分比保持十进制精度',
        (tester) async {
      final started = tester.binding.clock.now();
      Map<String, dynamic> snapshot() => {
            'symbol': 'btc_usdt',
            'fundingRate': '0.58',
            'nextCollectionTime': started.millisecondsSinceEpoch + 3000
          };
      late Widget page;
      if (information) {
        final key = GlobalKey<_InformationState>();
        page = _InformationPage(
            key: key,
            now: () => tester.binding.clock.now(),
            load: () async => MSXFundingSingleRatesModel.fromJson(snapshot()));
        await tester.pumpWidget(MaterialApp(home: page));
        await key.currentState!.getFundRate();
        await tester.pump();
        expect(find.text('58.0000%/00:00:03'), findsOneWidget);
      } else {
        page = _RulesPage(
            now: () => tester.binding.clock.now(),
            load: () async => MSXFuturesFundRateModel.fromMap(snapshot()));
        await tester.pumpWidget(ProviderScope(child: MaterialApp(home: page)));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('58.0000%/00:00:02'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('58.0000%/00:00:01'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      expect(tester.takeException(), isNull);
    });
  }

  for (final information in [false, true]) {
    for (final failure in ['empty', 'error', 'expired', 'wrong-symbol']) {
      testWidgets('独立页面 information=$information 在 $failure 后限速恢复且销毁后停止',
          (tester) async {
        var calls = 0;
        Map<String, dynamic> response() {
          calls++;
          if (calls == 1 && failure == 'error')
            throw StateError('fixture offline');
          final now = tester.binding.clock.now().millisecondsSinceEpoch;
          return {
            'symbol': calls == 1 && failure == 'wrong-symbol'
                ? 'eth_usdt'
                : 'btc_usdt',
            'fundingRate': '0.58',
            'nextCollectionTime': calls > 1 || failure == 'wrong-symbol'
                ? now + 10000
                : (failure == 'expired' ? now - 1000 : 0)
          };
        }

        if (information) {
          final key = GlobalKey<_InformationState>();
          await tester.pumpWidget(MaterialApp(
              home: _InformationPage(
                  key: key,
                  now: () => tester.binding.clock.now(),
                  load: () async =>
                      MSXFundingSingleRatesModel.fromJson(response()))));
          await key.currentState!.getFundRate();
        } else {
          await tester.pumpWidget(ProviderScope(
              child: MaterialApp(
                  home: _RulesPage(
                      now: () => tester.binding.clock.now(),
                      load: () async =>
                          MSXFuturesFundRateModel.fromMap(response())))));
        }
        await tester.pump(const Duration(milliseconds: 1999));
        expect(calls, 1);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        expect(calls, 2);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('58.0000%/00:00:09'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
        expect(calls, 2);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('信息页按毫秒结算边界补取新周期，销毁后不再请求', (tester) async {
    var calls = 0;
    final key = GlobalKey<_InformationState>();
    await tester.pumpWidget(MaterialApp(
        home: _InformationPage(
            key: key,
            now: () => tester.binding.clock.now(),
            load: () async {
              calls++;
              return MSXFundingSingleRatesModel.fromJson({
                'symbol': 'btc_usdt',
                'fundingRate': '-0.001234569',
                'nextCollectionTime':
                    tester.binding.clock.now().millisecondsSinceEpoch + 1000
              });
            })));
    await key.currentState!.getFundRate();
    await tester.pump();
    expect(find.text('-0.1234%/00:00:01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(calls, 2);
    expect(find.text('-0.1234%/00:00:01'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('信息页销毁后忽略在途资金费率结果', (tester) async {
    final response = Completer<MSXFundingSingleRatesModel?>();
    final key = GlobalKey<_InformationState>();
    await tester.pumpWidget(MaterialApp(
        home: _InformationPage(
            key: key,
            now: () => tester.binding.clock.now(),
            load: () => response.future)));
    final pending = key.currentState!.getFundRate();
    await tester.pumpWidget(const SizedBox());
    response.complete(MSXFundingSingleRatesModel.fromJson({
      'symbol': 'btc_usdt',
      'fundingRate': '0.01',
      'nextCollectionTime': 1800000000000
    }));
    await pending;
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}

class _InformationPage extends MSXFuturesInformationTabPageTradingRules {
  const _InformationPage({super.key, required this.now, required this.load})
      : super(
            showSelect: false, symbol: 'btc_usdt', futuresTypeApi: 'future-u');
  final DateTime Function() now;
  final Future<MSXFundingSingleRatesModel?> Function() load;
  @override
  _InformationState createState() => _InformationState();
}

class _InformationState extends MSX_FuturesInformationTabPageTradingRules {
  @override
  void loadRuleData() {}
  @override
  DateTime fundingNow() => (widget as _InformationPage).now();
  @override
  Future<MSXFundingSingleRatesModel?> requestFundingRate() =>
      (widget as _InformationPage).load();
  @override
  Widget build(BuildContext context) => Text(fundsRateTime);
}

class _RulesPage extends MSXJCFuturesTradingRulesList {
  const _RulesPage({required this.now, required this.load})
      : super(coinType: MSXKlineMarketType.uType, symbol: 'btc_usdt');
  final DateTime Function() now;
  final Future<MSXFuturesFundRateModel> Function() load;
  @override
  _RulesState createState() => _RulesState();
}

class _RulesState extends MSX_JCFuturesTradingRulesListState {
  String text = '--/--';
  @override
  void initializeRuleData() => unawaited(refreshFundingRate());
  @override
  bool get showsFunding => true;
  @override
  DateTime fundingNow() => (widget as _RulesPage).now();
  @override
  Future<MSXFuturesFundRateModel> requestFundingRate() =>
      (widget as _RulesPage).load();
  @override
  void updateFundingRow(String value) => setState(() => text = value);
  @override
  Widget build(BuildContext context) => Text(text);
}
