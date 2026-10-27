import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  // 真实改单弹窗覆盖普通 U 本位、币本位与 RWA；内存配置和偏好替代外部服务。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final unit in MSXUnitType.values) {
      testWidgets(
          '${market.name} ${unit.name} validates each input before submit',
          (tester) async {
        await _pumpDialog(tester, market, unit: unit);
        final price = find.byType(TextField).at(0);
        final quantity = find.byType(TextField).at(1);
        expect(_confirm(tester).enable, isTrue);
        if (!market.isCoinMode) {
          // 同一份 1000 张委托按 0.001 面值、350 价格和实际 20 倍杠杆回填。
          final expected = {
            MSXUnitType.cont: '1000',
            MSXUnitType.amount: '1',
            MSXUnitType.nominalValue: '350',
            MSXUnitType.costValue: '17.5',
          };
          expect(tester.widget<TextField>(quantity).controller?.text.decimal,
              expected[unit]!.decimal);
        }

        // 清空与零值立即显示相同提示，禁用确认；修正一个字段不能放行另一个。
        for (final value in ['', '0']) {
          await tester.enterText(price, value);
          await tester.enterText(quantity, value);
          await tester.pump();
          expect(find.text('价格必须大于0'), findsOneWidget);
          expect(find.text('数量必须大于0'), findsOneWidget);
          expect(_confirm(tester).enable, isFalse);
          _confirm(tester).onTap?.call();
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        await tester.enterText(price, '350');
        await tester.pump();
        expect(find.text('价格必须大于0'), findsNothing);
        expect(find.text('数量必须大于0'), findsOneWidget);
        expect(_confirm(tester).enable, isFalse);

        await tester.enterText(quantity, '1');
        await tester.pump();
        expect(find.text('数量必须大于0'), findsNothing);
        expect(_confirm(tester).enable, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        '${market.name} decimal zero and initial empty values stay invalid',
        (tester) async {
      await _pumpDialog(tester, market,
          unit: MSXUnitType.amount, initialPrice: '0', initialQuantity: '0');
      expect(find.text('价格必须大于0'), findsOneWidget);
      expect(find.text('数量必须大于0'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '0.00');
      await tester.enterText(
          find.byType(TextField).at(1), market.isCoinMode ? '0' : '0.000');
      await tester.pump();
      expect(find.text('价格必须大于0'), findsOneWidget);
      expect(find.text('数量必须大于0'), findsOneWidget);
      expect(_confirm(tester).enable, isFalse);

      await tester.enterText(find.byType(TextField).at(0), '0.01');
      await tester.enterText(
          find.byType(TextField).at(1), market.isCoinMode ? '100' : '0.001');
      await tester.pump();
      expect(find.text('价格必须大于0'), findsNothing);
      expect(find.text('数量必须大于0'), findsNothing);
      expect(_confirm(tester).enable, isTrue);
    });
  }
}

MSXCommonButton _confirm(WidgetTester tester) =>
    tester.widget<MSXCommonButton>(find.byType(MSXCommonButton).last);

// 缺少实时行情时仍能校验张/币数量；使用非 1 面值和 20 倍杠杆回填已有委托。
Future<void> _pumpDialog(WidgetTester tester, MSXKlineMarketType market,
    {required MSXUnitType unit,
    String initialPrice = '350',
    String initialQuantity = '1000'}) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final symbol = MSXFuturesSymbolModel.fromMap({
    'symbol': 'aapl_usdt',
    'baseCoin': 'aapl',
    'quoteCoin': 'usdt',
    'underlyingType': market.isCoinMode ? 'C_BASED' : 'U_BASED',
    'contractType': 'PERPETUAL',
    'contractSize': market.isCoinMode ? '100' : '0.001',
    'minQty': '1',
    'pricePrecision': 2,
    'minStepPrice': '0.01',
    'baseCoinDisplayPrecision': 8,
    'quoteCoinDisplayPrecision': 2,
  });
  final repository =
      MSXFuturesMarketDataRepository(loader: (_) async => [symbol]);
  await repository.load(market);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(futuresStateProvider(type: market).notifier)
    ..updateAllSymbolList([symbol])
    ..updateSymbol(symbol)
    ..updateUnitType(unit);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return MSXJCFuturesOrderModifyDialog(
            coinType: market,
            orderModel: MSXFuturesOrderModel.fromMap({
              'id': 1,
              'symbol': symbol.symbol,
              'positionSide': 'LONG',
              'orderSide': 'SELL',
              'orderType': 'LIMIT',
              'price': initialPrice,
              'origQty': initialQuantity,
              'leverage': 20,
            }),
            reloadDataBlcok: null,
            marketDataRepository: repository,
            selectedPriceLoader: () => null,
          );
        })),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}
