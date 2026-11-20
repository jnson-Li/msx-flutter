import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';

void main() {
  // 固定 Web 公式样例：1000 张 × 0.001 面值，按 350 报价和 20 倍杠杆展示。
  final expected = {
    MSXUnitType.cont: '1000',
    MSXUnitType.amount: '1',
    MSXUnitType.nominalValue: '350',
    MSXUnitType.costValue: '17.5',
  };
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final entry in expected.entries) {
      test('${market.name} ${entry.key.name} follows Web contract-size formula',
          () {
        final result = MSXContractQuantityDisplay.convert(
          contracts: '1000',
          contractSize: '0.001',
          unit: entry.key,
          isUBased: market.isUBased,
          price: '350',
          leverage: 20,
        );
        expect(result, Decimal.parse(entry.value));
        // 回填值再次提交必须还原为张，不得把币数量直接提交或重复乘面值。
        expect(
            MSXUnitConverter.getDecimalZhang(
                unitType: entry.key,
                sideType: MSXLongShortDirection.LONG,
                isUBased: true,
                par: '0.001',
                amounts: result.toString(),
                inputPrice: '350',
                newestPrice: '350',
                leverage: BigInt.from(20)),
            Decimal.fromInt(1000));
      });
    }
    test('${market.name} HTTP/WS depth use raw contracts and per-level prices',
        () async {
      final bid =
          MSXDepthItemModel(price: '350', amount: '0', amountDecimal: '1000');
      final ask =
          MSXDepthItemModel(price: '360', amount: '0', amountDecimal: '1000');
      final input = MSXJCDepthComputeMessage(
        marketType: market,
        currentPrice: '999',
        bids: [bid],
        asks: [ask],
        futuresMarketConfig: MSXFuturesSymbolModel.fromMap({
          'symbol': 'aapl_usdt',
          'contractSize': '0.001',
          'quoteCoinDisplayPrecision': 2,
          'minQty': '1',
        }),
        futuresUnitType: MSXUnitType.costValue,
        bidLeverage: 20,
        askLeverage: 10,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );
      final home = await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
      final kline = await MSXKlineDataRepository.recalculateDepthAmount(input);
      expect((home[0] as List<MSXDepthItemModel>).single.showAmount, '17.5');
      expect((home[1] as List<MSXDepthItemModel>).single.showAmount, '36');
      expect(kline.single.bid!.showAmount, '17.5');
      expect(kline.single.ask!.showAmount, '36');
      expect(bid.amountDecimal, '1000');
      expect(ask.amountDecimal, '1000');
      final repeated =
          await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
      expect((repeated[0] as List<MSXDepthItemModel>).single.amountDecimal,
          '17.5');
      // 切换单位重算原始张数，不能对上次成本金额重复换算。
      input.futuresUnitType = MSXUnitType.amount;
      input.currentPrice = null;
      expect(
          (await MSXKlineDataRepository.recalculateDepthAmount(input))
              .single
              .bid!
              .showAmount,
          '1');
    });
  }

  test('contracts and coin quantities work without any market price', () {
    for (final unit in [MSXUnitType.cont, MSXUnitType.amount]) {
      expect(
          MSXContractQuantityDisplay.convert(
              contracts: '0.75',
              contractSize: '0.001',
              unit: unit,
              isUBased: true),
          Decimal.parse(unit == MSXUnitType.cont ? '0.75' : '0.00075'));
    }
  });

  test('missing prices, leverage and invalid quantities stay unknown', () {
    for (final value in ['', 'invalid', '-1', 'NaN']) {
      expect(
          MSXContractQuantityDisplay.convert(
              contracts: value,
              contractSize: '0.001',
              unit: MSXUnitType.amount,
              isUBased: true),
          isNull);
    }
    expect(
        MSXContractQuantityDisplay.convert(
            contracts: '1000',
            contractSize: '0',
            unit: MSXUnitType.amount,
            isUBased: true),
        isNull);
    for (final unit in [MSXUnitType.nominalValue, MSXUnitType.costValue]) {
      expect(
          MSXContractQuantityDisplay.convert(
              contracts: '1000',
              contractSize: '0.001',
              unit: unit,
              isUBased: true,
              price: '0',
              leverage: 20),
          isNull);
    }
    for (final leverage in [null, 0, -1]) {
      expect(
          MSXContractQuantityDisplay.convert(
              contracts: '1000',
              contractSize: '0.001',
              unit: MSXUnitType.costValue,
              isUBased: true,
              price: '350',
              leverage: leverage),
          isNull);
    }
    expect('--'.quantityFormat(digits: 2), '--');
  });

  test('coin-based value preserves inverse formula and decimal precision', () {
    expect(
        MSXContractQuantityDisplay.convert(
            contracts: '10',
            contractSize: '100',
            unit: MSXUnitType.costValue,
            isUBased: false,
            price: '2000',
            leverage: 10),
        Decimal.parse('0.05'));
  });

  test('historical order valuation uses its own price and actual leverage', () {
    final order = MSXFuturesOrderModel.fromMap({
      'price': '350',
      'avgPrice': '351',
      'leverage': 20,
      'origQty': '1000',
      'executedQty': '1000',
    });
    expect(order.quantityDisplayPrice, '351');
    expect(
        MSXUnitConverter.getShowDecimalAmounts(
            unitType: MSXUnitType.costValue,
            isUBased: true,
            zhang: order.executedQty.decimal,
            par: '0.001',
            price: order.quantityDisplayPrice,
            lever: order.leverage),
        '17.55');
  });
  test('inverse input refill keeps existing whole-contract validation', () {
    final value = MSXUnitConverter.getShowDecimalAmounts(
      unitType: MSXUnitType.costValue,
      isUBased: false,
      zhang: Decimal.fromInt(8),
      par: '100',
      price: '54000',
      lever: 10,
    );
    final count = MSXUnitConverter.getDecimalZhang(
      unitType: MSXUnitType.costValue,
      sideType: MSXLongShortDirection.LONG,
      isUBased: false,
      par: '100',
      amounts: value,
      inputPrice: '54000',
      newestPrice: '54000',
      leverage: BigInt.from(10),
    );
    expect(MSXFuturesOrderQuantity.floor(count), Decimal.fromInt(8));
  });

  // 真正的 K 线委托标记入口：小数张先减已成交，再换币；不能原值透传。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('${market.name} K 线查看另一币对时使用该持仓的杠杆',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: Consumer(builder: (_, ref, __) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ));
      final provider = futuresStateProvider(type: market);
      final tradingSymbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'other_usdt',
        'underlyingType': 'U_BASED',
        'initLeverage': 5,
      });
      final chartSymbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'aapl_usdt',
        'underlyingType': 'U_BASED',
        'contractSize': '0.001',
        'initLeverage': 10,
      });
      kGlobalRef.read(provider.notifier)
        ..updateSymbol(tradingSymbol)
        ..updateAllPositionList([
          MSXFuturesPositionModel.fromMap({
            'symbol': chartSymbol.symbol,
            'positionSide': 'LONG',
            'positionSize': '1000',
            'leverage': 20,
          }),
        ]);
      final state = kGlobalRef.read(provider);
      final chartState = MSXKlineDataRepository.quantityLeverageState(
          state, symbol: chartSymbol.symbol, config: chartSymbol);
      expect(chartState!.getLeverage(MSXLongShortDirection.LONG), BigInt.from(20));
      expect(state.getLeverage(MSXLongShortDirection.LONG), BigInt.from(5));
      expect(MSXKlineDataRepository.quantityLeverageState(
        state, symbol: chartSymbol.symbol, config: tradingSymbol,
      ), isNull);
      String tradeAmount(int? leverage, {
        String quantity = '1000',
        MSXUnitType unit = MSXUnitType.costValue,
      }) =>
          MSXKlineDataRepository.tradeRecordQuantity(
            MSXTradeModel(amount: quantity, price: '350'),
            unit: unit,
            market: market,
            config: chartSymbol,
            leverage: leverage,
            precision: 2,
          );
      expect(tradeAmount(20), '17.5');
      expect(tradeAmount(null), '--');
      expect(tradeAmount(null,
          quantity: '1.0000000000000001', unit: MSXUnitType.amount),
          '0.0010000000000000001');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} chart order preserves fractional contracts',
        (tester) async {
      await Lokalise.initMock();
      late BuildContext context;
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Consumer(builder: (ctx, ref, child) {
          context = ctx;
          kGlobalRef = ref;
          return const SizedBox();
        }),
      )));
      await tester.pumpAndSettle();
      final notifier =
          kGlobalRef.read(futuresStateProvider(type: market).notifier);
      notifier.updateAllSymbolList([
        MSXFuturesSymbolModel.fromMap({
          'symbol': 'aapl_usdt',
          'underlyingType': 'U_BASED',
          'contractSize': '0.001',
          'quoteCoinDisplayPrecision': 2,
          'baseCoinDisplayPrecision': 8,
        })
      ]);
      final order = MSXFuturesOrderModel.fromMap({
        'symbol': 'aapl_usdt',
        'origQty': '0.75',
        'executedQty': '0.25',
        'price': '350',
        'leverage': 20,
        'orderSide': 'BUY',
      });
      String amount(MSXUnitType unit) {
        notifier.updateUnitType(unit);
        return MSXFuturesChartCurrentOrderEntity.fromModel(context, order,
                type: MSXFuturesEntrustTabType.limit, marketType: market)
            .entity
            .single
            .amount;
      }

      expect(amount(MSXUnitType.amount), '0.0005');
      order.origQty = '1000';
      order.executedQty = '0';
      expect(amount(MSXUnitType.costValue), '17.50');
      order.price = '';
      // 无有效委托价时，不应在图上绘制没有价格坐标的标记。
      expect(
          MSXFuturesChartCurrentOrderEntity.fromModel(context, order,
                  type: MSXFuturesEntrustTabType.limit, marketType: market)
              .entity,
          isEmpty);
    });
  }
}
