import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_single_fund_rate_model.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_k_line_information.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

MSXFuturesSymbolModel _config(String symbol, String type) =>
    MSXFuturesSymbolModel.fromMap({
      'symbol': symbol,
      'contractType': type,
      'underlyingType': 'U_BASED',
      'baseCoin': 'btc',
      'quoteCoin': 'usdt',
      'multiplierUp': '0.58',
      'multiplierDown': '0.001',
      'marketTakeBound': '0.58',
      'latestPriceDeviation': '0.58',
      'liquidationFee': '0.58',
    });

void main() {
  setUp(() async => Lokalise.initMock());

  for (final type in ['PERPETUAL', 'DELIVERY']) {
    testWidgets('$type 配置返回前隐藏资金费行，确认永续后才请求和逐秒计时', (tester) async {
      final h = _Harness(tester);
      await h.mount();
      h.expectHidden();
      h.configs['btc_usdt']!.complete(_config('btc_usdt', type));
      await tester.pump();
      await tester.pump();
      if (type == 'PERPETUAL') {
        expect(find.text('资金费率/倒计时'), findsOneWidget);
        expect(find.text('58.0000%/00:00:10'), findsOneWidget);
        expect(h.requests, ['btc_usdt']);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('58.0000%/00:00:09'), findsOneWidget);
        final state = h.key.currentState!;
        expect(state.limitOrderPriceRate, '58% / 0.1%');
        expect(state.priceProtectionThreshold, '58%');
        expect(state.priceDifferenceProtectionThreshold, '58%');
        expect(state.liquidationFees, '58%');
      } else {
        h.expectHidden();
        expect(h.requests, isEmpty);
      }
      await h.dispose();
    });
  }

  for (final result in ['PERPETUAL', 'DELIVERY', 'null', 'error']) {
    testWidgets('永续切币立即隐藏，目标配置 $result 不继承旧资金费行', (tester) async {
      final h = _Harness(tester);
      await h.mount();
      h.configs['btc_usdt']!.complete(_config('btc_usdt', 'PERPETUAL'));
      await tester.pump();
      await tester.pump();
      expect(find.text('58.0000%/00:00:10'), findsOneWidget);
      h.controller.updateSymbol(data: 'eth_usdt', api: 'future-u');
      await tester.pump();
      await tester.pump();
      h.expectHidden();
      expect(h.key.currentState!.fundsRateTime, '--/--');
      await tester.pump(const Duration(seconds: 12));
      expect(h.requests, ['btc_usdt']);
      if (result == 'error') {
        h.configs['eth_usdt']!.completeError(StateError('fixture unavailable'));
      } else {
        h.configs['eth_usdt']!.complete(
          result == 'null' ? null : _config('eth_usdt', result),
        );
      }
      await tester.pump();
      await tester.pump();
      if (result == 'PERPETUAL') {
        expect(find.text('资金费率/倒计时'), findsOneWidget);
        expect(h.requests, ['btc_usdt', 'eth_usdt']);
        expect(find.text('58.0000%/00:00:10'), findsOneWidget);
      } else {
        h.expectHidden();
        expect(h.requests, ['btc_usdt']);
      }
      await h.dispose();
    });
  }

  testWidgets('同一币对重复刷新合并在途请求，完成后允许再次刷新', (tester) async {
    final h = _Harness(tester);
    final response = Completer<MSXFundingSingleRatesModel?>();
    h.fundingResponse = response.future;
    await h.mount();
    h.configs['btc_usdt']!.complete(_config('btc_usdt', 'PERPETUAL'));
    await tester.pump();
    await tester.pump();
    final first = h.key.currentState!.getFundRate();
    final second = h.key.currentState!.getFundRate();
    expect(identical(first, second), isTrue);
    expect(h.requests, ['btc_usdt']);
    response.complete(h.rate('btc_usdt'));
    await Future.wait([first, second]);
    await tester.pump();
    expect(find.text('58.0000%/00:00:10'), findsOneWidget);
    h.fundingResponse = null;
    await h.key.currentState!.getFundRate();
    expect(h.requests, ['btc_usdt', 'btc_usdt']);
    await h.dispose();
  });

  testWidgets('切到交割后旧永续配置返回不能显示资金费行或请求', (tester) async {
    final h = _Harness(tester);
    await h.mount();
    h.controller.updateSymbol(data: 'delivery_usdt', api: 'future-u');
    await tester.pump();
    await tester.pump();
    h.configs['delivery_usdt']!.complete(_config('delivery_usdt', 'DELIVERY'));
    await tester.pump();
    await tester.pump();
    h.configs['btc_usdt']!.complete(_config('btc_usdt', 'PERPETUAL'));
    await tester.pump();
    await tester.pump();
    h.expectHidden();
    expect(h.requests, isEmpty);
    await h.dispose();
  });

  testWidgets('旧永续资金费请求在切币后返回不再写入或补查', (tester) async {
    final h = _Harness(tester);
    final response = Completer<MSXFundingSingleRatesModel?>();
    h.fundingResponse = response.future;
    await h.mount();
    h.configs['btc_usdt']!.complete(_config('btc_usdt', 'PERPETUAL'));
    await tester.pump();
    await tester.pump();
    h.controller.updateSymbol(data: 'delivery_usdt', api: 'future-u');
    await tester.pump();
    await tester.pump();
    h.configs['delivery_usdt']!.complete(_config('delivery_usdt', 'DELIVERY'));
    await tester.pump();
    await tester.pump();
    response.complete(h.rate('btc_usdt'));
    await tester.pump(const Duration(seconds: 3));
    h.expectHidden();
    expect(h.key.currentState!.fundsRateTime, '--/--');
    expect(h.requests, ['btc_usdt']);
    await h.dispose();
  });
}

class _Harness {
  _Harness(this.tester);
  final WidgetTester tester;
  final key = GlobalKey<_State>();
  final controller = MSXFuturesInformationController();
  final configs = <String, Completer<MSXFuturesSymbolModel?>>{};
  final requests = <String>[];
  String selectedSymbol = 'btc_usdt';
  Future<MSXFundingSingleRatesModel?>? fundingResponse;

  MSXFundingSingleRatesModel rate(String symbol) =>
      MSXFundingSingleRatesModel.fromJson({
        'symbol': symbol,
        'fundingRate': '0.58',
        'nextCollectionTime':
            tester.binding.clock.now().millisecondsSinceEpoch + 10000,
      });

  Future<void> mount() async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: _Page(key: key, harness: this)),
      ),
    ));
    await tester.pumpAndSettle();
  }

  void expectHidden() => expect(find.text('资金费率/倒计时'), findsNothing);

  Future<void> dispose() async {
    final callsAfterDispose = requests.length;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
    expect(requests.length, callsAfterDispose);
    expect(tester.takeException(), isNull);
    controller.dispose();
  }
}

class _Page extends MSXFuturesInformationTabPageTradingRules {
  _Page({super.key, required this.harness})
      : super(
            showSelect: false,
            symbol: 'btc_usdt',
            futuresTypeApi: 'future-u',
            controller: harness.controller);
  final _Harness harness;
  @override
  _State createState() => _State();
}

// 保留真实 initState、控制器监听、异步配置应用、表格 build 和定时器，只隔离外部请求和时钟。
class _State extends MSX_FuturesInformationTabPageTradingRules {
  _Harness get h => (widget as _Page).harness;
  @override
  void loadRiskFund() {}
  @override
  Future<MSXFuturesSymbolModel?> requestSymbolInfo(String symbol, String api) {
    h.selectedSymbol = symbol;
    return (h.configs[symbol] = Completer<MSXFuturesSymbolModel?>()).future;
  }

  @override
  DateTime fundingNow() => h.tester.binding.clock.now();
  @override
  Future<MSXFundingSingleRatesModel?> requestFundingRate() {
    h.requests.add(h.selectedSymbol);
    return h.fundingResponse ?? Future.value(h.rate(h.selectedSymbol));
  }
}
