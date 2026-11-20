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
import 'package:msx/msx_futures/msx_dialog/msx_copytrade_close_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_copytrade_price_history_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_close_profit_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_current_tracking_cell.dart';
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

final _leader = MSXFuturesLeaderOrderModel.fromMap({
  'symbolName': 'aapl_usdt',
  'positionSide': 'LONG',
  'positionSize': '1000',
  'entryPrice': '300',
  'openLeverage': 20,
});

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  test('HTTP/WS 跟单数量经过缓存复制和模型转换后仍保留原始张数', () {
    const quantity = '9007199254740993';
    final model = MSXFuturesLeaderOrderModel.fromMap({
      'positionSize': quantity,
      'openLeverage': 0,
      'leverage': 20,
    });
    expect(model.positionContracts, quantity);
    expect(model.copyWith().positionContracts, quantity);
    expect(model.copyWith(positionSize: 12).positionContracts, '12.0');
    final restored = MSXFuturesLeaderOrderModel.fromMap(model.toMap());
    expect(restored.toPostionModel().positionSize, quantity);
    expect(restored.toPostionModel().leverage, 20);
    expect(
        MSXFuturesOrderQuantity.serialize(restored.positionContracts.decimal),
        quantity);
  });

  const ordinary = MSXKlineMarketType.uType;
  testWidgets('跟单持仓使用原始价格与保证金并精确显示收益率', (tester) async {
    MSXFuturesLeaderOrderModel orderWithPrice(String entryPrice) =>
        MSXFuturesLeaderOrderModel.fromMap({
          'symbolName': _symbol.symbol,
          'positionSide': 'LONG',
          'positionType': 'ISOLATED',
          'positionSize': '1000',
          'entryPrice': entryPrice,
          'isolatedMargin': '1.0000000000000000000000001',
          'openLeverage': 20,
        });
    final order = orderWithPrice('349.4199999999999999999999999');
    final position = order.toPostionModel();
    expect(position.entryPrice, '349.4199999999999999999999999');
    expect(position.isolatedMargin, '1.0000000000000000000000001');
    await _mount(
        tester,
        ordinary,
        MSXUnitType.costValue,
        MSXJCCurrentTrackingCell(
          coinType: ordinary,
          orderModel: order,
          listType: MSXJCCurrentTrackType.details,
          symbolChangeCallBack: (_) {},
          closeAllBlock: (_) {},
          closeOrderBlock: (_) {},
        ));
    expect(find.text('58.00%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _mount(
        tester,
        ordinary,
        MSXUnitType.costValue,
        MSXJCCurrentTrackingCell(
          coinType: ordinary,
          orderModel: orderWithPrice('349.4200000000000000000000001'),
          listType: MSXJCCurrentTrackType.details,
          symbolChangeCallBack: (_) {},
          closeAllBlock: (_) {},
          closeOrderBlock: (_) {},
        ));
    expect(find.text('57.99%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('跟单平仓预览用持仓杠杆及最新价，成本为 17.50 USDT', (tester) async {
    await _mount(
        tester,
        ordinary,
        MSXUnitType.costValue,
        MSX_FuturesCopyTradeCloseDialog(
          coinType: ordinary,
          copyTradeM: _leader,
          isAll: false,
          confirmTap: () {},
        ));
    expect(find.text('17.50 USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final unit in [
    MSXUnitType.cont,
    MSXUnitType.amount,
    MSXUnitType.costValue
  ]) {
    testWidgets('跟单账单 ${unit.name} 使用对应历史价格并保留小数张', (tester) async {
      await _mount(
          tester,
          ordinary,
          unit,
          MSX_FuturesCopyTradeOpenPriceHistoryDialog(
            coinType: ordinary,
            copyTradeM: _leader,
            billLoader: () async => [
              MSXFuturesPositionBillModel.fromMap({
                'positionSize': '1000.5',
                'closePositionSize': '500.5',
                'entryPrice': '350',
                'closePrice': '200',
                'leverage': '20',
              }),
              MSXFuturesPositionBillModel.fromMap({
                'positionSize': '1000',
                'closePositionSize': '500',
                'entryPrice': '350',
              }),
            ],
          ));
      if (unit == MSXUnitType.cont) {
        expect(find.text('1,000.5'), findsOneWidget);
        expect(find.text('500.5'), findsOneWidget);
      } else if (unit == MSXUnitType.amount) {
        expect(find.text('1.0005'), findsOneWidget);
        expect(find.text('0.5005'), findsOneWidget);
      } else {
        expect(find.text('17.50'), findsOneWidget);
        expect(find.text('5.00'), findsOneWidget);
        expect(find.text('--'), findsNWidgets(2));
      }
      expect(tester.takeException(), isNull);
    });
  }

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
