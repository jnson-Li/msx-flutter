import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_deleverage_cell.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_position_history_cell.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_close_profit_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

final _symbol = MSXFuturesSymbolModel.fromMap({
  'symbol': 'aapl_usdt',
  'baseCoin': 'AAPL',
  'quoteCoin': 'USDT',
  'underlyingType': 'U_BASED',
  'contractType': 'PERPETUAL',
  'contractSize': '0.001',
  'minQty': '1',
  'quoteCoinDisplayPrecision': 2,
  'pricePrecision': 2,
});

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  const ordinary = MSXKlineMarketType.uType;
  for (final market in [ordinary, MSXKlineMarketType.rwaFutures]) {
    testWidgets('${market.name} 历史减仓按成交均价和委托杠杆估算成本', (tester) async {
      await _mount(
          tester,
          market,
          MSXUnitType.costValue,
          MSXJCFuturesHistoryDeleverageCell(
            coinType: market,
            orderModel: MSXFuturesOrderModel.fromMap({
              'symbol': _symbol.symbol,
              'positionSide': 'LONG',
              'quantity': '1000',
              'avgPrice': '500',
              'realizedProfit': '0',
              'leverage': 20,
            }),
          ));
      expect(find.text('25.00 USDT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final leverage in [null, 20]) {
      testWidgets('${market.name} 仓位历史成本价值使用历史杠杆 $leverage', (tester) async {
        final repository =
            MSXFuturesMarketDataRepository(loader: (_) async => [_symbol]);
        await repository.load(market);
        final history = MSXJCPositionHistoryModel.fromJson({
          'symbol': _symbol.symbol,
          'positionSide': 'LONG',
          'positionType': 2,
          'closeOpenPrice': '350',
          'closePrice': '400',
          'closeProfit': '0',
          'closePositionSize': '1000',
          'normalClosePositionSize': '1000',
          'maxPositionSize': '1000',
          'startLeverage': leverage,
        });
        await _mount(
            tester,
            market,
            MSXUnitType.costValue,
            MSXJCFuturesPositionHistoryCell(
              coinType: market,
              model: history,
              marketDataRepository: repository,
            ));
        expect(
            find.text(leverage == null ? '-- USDT' : '17.50 USDT',
                findRichText: true),
            findsNWidgets(2));
        await tester.pumpWidget(const SizedBox());
        await _mount(
            tester,
            market,
            MSXUnitType.costValue,
            MSXFuturesCloseProfitDialog(
              coinType: market,
              historyModel: history,
              marketDataRepository: repository,
            ));
        expect(find.text(leverage == null ? '-- USDT' : '17.50 USDT'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Future<void> _mount(WidgetTester tester, MSXKlineMarketType market,
    MSXUnitType unit, Widget child) async {
  tester.view.physicalSize = const Size(700, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(futuresStateProvider(type: market).notifier)
    ..updateAllSymbolList([_symbol])
    ..updateSymbol(_symbol)
    ..updateUnitType(unit)
    ..updateTicker(MSXFuturesTickertModel.fromMap({
      's': _symbol.symbol,
      'c': '350',
    }))
    ..updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': _symbol.symbol,
      'p': '350',
    }));
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return SingleChildScrollView(child: child);
        })),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}
