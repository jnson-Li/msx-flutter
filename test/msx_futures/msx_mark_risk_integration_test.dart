import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart' show MSXFuturesOrder;
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_liquidate_price_math.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';

void main() {
  test('保本价沿用原始费用和面值，只在价格档位按方向舍入', () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'aapl_usdt', 'contractSize': '0.001', 'pricePrecision': 2,
    });
    const type = MSXKlineMarketType.rwaFutures;
    for (final side in ['LONG', 'SHORT']) {
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': symbol.symbol,
        'positionSide': side,
        'positionSize': '1000',
        'entryPrice': '100',
        'totalFee': '9007199254740992.010000000000000001',
        'totalFundFee': '9007199254740992',
      });
      final restored = MSXFuturesPositionModel.fromMap(position.toMap());
      expect(restored.totalFee, Decimal.parse('9007199254740992.010000000000000001'));
      final math = MSXFuturesPositionMath(coinType: type, position: restored, symbolM: symbol);
      expect(math.mathBreaevenPrice('0.00'), side == 'LONG' ? '100.02' : '99.98');
    }
  });

  test('止盈止损从订单回填时保留触发价和委托价原始精度', () {
    const price = '9007199254740992.010000000000000001';
    const fields = {
      'triggerProfitPrice': price,
      'profitDelegatePrice': price,
      'triggerStopPrice': price,
      'stopDelegatePrice': price,
    };
    for (final order in [
      MSXFuturesOrderModel.fromMap(fields),
      MSXFuturesOrderModel.fromOrder(MSXFuturesOrder.fromWsJson(fields)),
    ]) {
      final restored = MSXFuturesPositionModel.fromMap(order.toPostionModel().toMap());
      for (final value in [
        restored.triggerProfitPrice,
        restored.triggerStopPrice,
        restored.profitDelegatePrice,
        restored.stopDelegatePrice,
      ]) {
        expect(value, Decimal.parse(price));
      }
    }
  });

  testWidgets('币本位循环小数余额能恰好支付两张合约的保证金', (tester) async {
    await tester.pumpWidget(ProviderScope(child: Consumer(builder: (_, ref, __) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    const type = MSXKlineMarketType.cType;
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'btc_usd',
      'underlyingType': 'C_BASED',
      'baseCoin': 'btc',
      'quoteCoin': 'USD',
      'contractSize': '1',
      'initPositionType': 'CROSSED',
      'initLeverage': 1,
    });
    final provider = futuresStateProvider(type: type);
    kGlobalRef.read(provider.notifier)
      ..updateSymbol(symbol)
      ..updateAllSymbolList([symbol])
      ..updateTicker(MSXFuturesTickertModel.fromMap({'s': symbol.symbol, 'c': '3'}))
      ..updateMarkPrice(MSXFuturesPriceModel.fromMap({'s': symbol.symbol, 'p': '3'}))
      ..updateAllPositionList([
        MSXFuturesPositionModel.fromMap({
          'symbol': symbol.symbol,
          'positionSide': 'LONG',
          'positionType': 'CROSSED',
          'positionSize': '1',
          'entryPrice': '1',
          'leverage': 1,
        }),
      ])
      ..updateBalanceM(MSXFuturesBalanceModel.fromMap({
        'coin': 'BTC',
        'availableBalanceBase': '0',
      }))
      ..updateOrderType(MSXFuturesOrderType.LIMIT)
      ..updateUnitType(MSXUnitType.cont)
      ..updatePriceInputValue('3')
      ..updateCountInputValue('2');

    final state = kGlobalRef.read(provider);
    const direction = MSXLongShortDirection.LONG;
    final available = MSXFuturesDataCenter.tryGetAvailableBalanceRatio(
        coinType: type, symbolM: symbol);
    expect(available, Decimal.fromInt(2) / Decimal.fromInt(3));
    expect(state.getMathPrice(direction), '3');
    expect(state.getMaxOpenOrCloseMath(direction).longLever, Decimal.one);
    expect(state.getMaxOpenOrCloseZhang(direction), Decimal.fromInt(2));
    expect(state.hasOpeningMargin(direction), isTrue);
    kGlobalRef.read(provider.notifier).updateCountInputValue('3');
    expect(kGlobalRef.read(provider).hasOpeningMargin(direction), isFalse);
  });

  for (final side in ['LONG', 'SHORT']) {
    testWidgets('inverse position margin and liquidation remain exact for $side',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ));
      const type = MSXKlineMarketType.cType;
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'btc_usd', 'underlyingType': 'C_BASED',
        'baseCoin': 'BTC', 'quoteCoin': 'USD', 'contractSize': '100',
        'pricePrecision': 8, 'liquidationFee': '0',
      });
      kGlobalRef.read(futuresStateProvider(type: type).notifier)
        ..updateSymbol(symbol)
        ..updateAllSymbolList([symbol])
        ..updateAllLeverList([
          MSXFuturesLeverageResult(symbol: symbol.symbol, leverageBrackets: [
            MSXFuturesLeverageModel(
              maxLeverage: '100', maxNominalValue: '1000000', maintMarginRate: '0.005',
            ),
          ]),
        ])
        ..updateMarkPrice(MSXFuturesPriceModel.fromMap({
          's': symbol.symbol, 'p': '100', 'type': MSXJCCoinSelectedPrice.MARK.name,
        }));
      MSXFuturesPositionModel position([int? leverage]) =>
          MSXFuturesPositionModel.fromMap({
            'symbol': symbol.symbol, 'positionSide': side,
            'positionType': 'ISOLATED', 'positionSize': '10',
            'entryPrice': '100', 'isolatedMargin': '2',
            if (leverage != null) 'leverage': leverage,
          });
      MSXFuturesPositionMath math(MSXFuturesPositionModel value) =>
          MSXFuturesPositionMath(coinType: type, position: value, symbolM: symbol);
      final current = position(10);
      final risk = math(current);
      expect(current.startMargins(isUBased: false, par: '100'), '1');
      expect(risk.mathIsolatedCanReducedMargins(), '1');
      final liquidation = side == 'LONG' ? '83.75000000' : '124.37500000';
      expect(risk.mathForcePrice(), liquidation);
      expect(risk.mathFloatProfit_isolated(inputPrice: '125'.decimal),
          side == 'LONG' ? '2' : '-2');
      expect(risk.mathFloatProfit_isolated(inputPrice: Decimal.zero), '--');
      for (final invalid in [position(0), position()]) {
        final invalidRisk = math(invalid);
        expect(invalidRisk.mathIsolatedCanReducedMargins(), '0');
        // 逐仓强平价以已有保证金和仓位求解，不依赖初始杠杆。
        expect(invalidRisk.mathForcePrice(), liquidation);
      }
    });
  }

  // 注入 Provider 快照，不调用网络；验证真实持仓和下单入口的价格、账户边界。
  for (final linear in [true, false]) {
    testWidgets(
        'position risk uses mark data and ignores PnL selection ($linear)',
        (tester) async {
      await tester.pumpWidget(
          ProviderScope(child: Consumer(builder: (context, ref, child) {
        kGlobalRef = ref;
        return const SizedBox();
      })));
      final type = linear ? MSXKlineMarketType.uType : MSXKlineMarketType.cType;
      final notifier =
          kGlobalRef.read(futuresStateProvider(type: type).notifier);
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'underlyingType': linear ? 'U_BASED' : 'C_BASED',
        'baseCoin': 'BTC',
        'quoteCoin': 'USDT',
        'contractSize': linear ? 1 : 100,
        'pricePrecision': 8,
        'initPositionType': 'ISOLATED',
        'initLeverage': 10,
      });
      notifier.updateSymbol(symbol);
      notifier.updateAllSymbolList([symbol]);
      notifier.updateAllLeverList([
        MSXFuturesLeverageResult(symbol: 'BTCUSDT', leverageBrackets: [
          MSXFuturesLeverageModel(
              maxLeverage: '100',
              maxNominalValue: '1000000',
              maintMarginRate: '0.005'),
        ])
      ]);
      notifier.updateTicker(
          MSXFuturesTickertModel.fromMap({'s': 'BTCUSDT', 'c': '150'}));
      void mark(String value) =>
          notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
            's': 'BTCUSDT',
            'p': value,
            'type': MSXJCCoinSelectedPrice.MARK.name,
          }));
      MSXFuturesPositionModel position(
              {String mode = 'ISOLATED', bool welfare = false}) =>
          MSXFuturesPositionModel.fromMap({
            'symbol': 'BTCUSDT',
            'positionSide': 'LONG',
            'positionType': mode,
            'positionSize': '10',
            'entryPrice': '100',
            'isolatedMargin': linear ? '100' : '1',
            'welfareAccount': welfare,
            'leverage': 10,
          });
      final isolated = position();
      final math = MSXFuturesPositionMath(
          coinType: type, position: isolated, symbolM: symbol);
      mark('0');
      expect(math.mathForcePrice(), '--');
      expect(math.mathMaintainMargins(), '--');
      expect(math.mathMarginsRate(), '--');
      expect(math.mathIsolatedCanReducedMargins(), '0');
      mark('100');
      final expected = linear ? '90.45226131' : '91.36363637';
      expect(math.mathForcePrice(), expected);
      expect(math.mathMaintainMargins(), linear ? '5' : '0.05');
      expect(math.mathMarginsRate(), '0.05');
      isolated.isolatedMargin = linear
          ? '99.99999999999999999999'
          : '0.9999999999999999999999';
      expect(formatFuturesRiskRate(math.mathMarginsRate(exact: true)), '5.01%');
      isolated.isolatedMargin = linear ? '100' : '1';
      // 切换盈亏显示后，风控值不变；更新标记价才会改变当前维持保证金。
      kGlobalRef.read(priceTypeProvider.notifier).state =
          MSXJCCoinSelectedPrice.NEW;
      expect(math.mathMarginsRate(), '0.05');
      expect(math.mathForcePrice(), expected);
      mark('125');
      expect(math.mathMaintainMargins(), linear ? '6.25' : '0.04');
      expect(math.mathForcePrice(), expected);
      expect(math.mathForcePrice(margins: (linear ? '200' : '2').decimal),
          linear ? '80.40201006' : '83.75000000');

      final cross = position(mode: 'CROSSED');
      final delisted = MSXFuturesPositionModel.fromMap({
        'symbol': linear ? 'DELISTEDUSDT' : 'DELISTEDBTC',
        'positionSide': 'LONG',
        'positionType': 'CROSSED',
        'positionSize': '5',
        'entryPrice': '100',
        'leverage': 5,
      });
      final balance = MSXFuturesBalanceModel.fromMap({
        'coin': linear ? 'USDT' : 'BTC',
        'availableBalanceBase': '100',
        'walletBalance': linear ? '100' : '1',
        'crossedMargin': '0',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '0',
      });
      final crossMath = MSXFuturesPositionMath(
          coinType: type,
          position: cross,
          symbolM: symbol,
          balance: balance,
          allPositionList: [
            cross,
            delisted,
            isolated,
            position(mode: 'CROSSED', welfare: true)
          ]);
      // 未知仓位仍让强平估算保持未知，只可用余额路径会跳过它。
      expect(crossMath.mathForcePrice(), '--');
      expect(crossMath.mathMaintainMargins_cross(), '--');
      expect(
          crossMath.mathMaintainMargins_cross(skipUnconfiguredPositions: true),
          linear ? '6.25' : '0.04');
      expect(crossMath.mathMinPNL_cross(), '--');
      expect(crossMath.mathMinPNL_cross(skipUnconfiguredPositions: true),
          linear ? '250' : '2');
      notifier.updateAllPositionList([cross, delisted]);
      notifier.updateBalanceModelList([balance]);
      Decimal available() => MSXFuturesDataCenter.getRealAvailableBalanceValue(
          coinType: type, symbolM: symbol);
      // 配置不是网络完整加载时，无法区分「未加载」与「已下架」，保持未知并按 0 保守处理。
      expect(available(), Decimal.zero);
      // 配置完整后，列表外的仓位视为已下架并跳过，其余全仓仓位照常计入。
      notifier.updateAllSymbolList([symbol], complete: true);
      if (linear) {
        kGlobalRef.read(futuresStateProvider(type: MSXKlineMarketType.rwaFutures).notifier)
            .updateAllSymbolList([MSXFuturesSymbolModel.fromMap({
              ...symbol.toMap(), 'symbol': 'AAPLUSDT', 'baseCoin': 'AAPL',
            })], complete: true);
      }
      final skippedValue = available();
      expect(skippedValue, (linear ? '93.75' : '0.96').decimal);
      // 跳过结果与「只持有已知仓位」完全一致，说明只剔除了下架仓位。
      notifier.updateAllPositionList([cross]);
      expect(available(), skippedValue);
      notifier.updateAllPositionList([cross, delisted]);
      // 缓存配置覆盖后恢复保守处理。
      notifier.updateAllSymbolList([symbol], complete: false);
      expect(available(), Decimal.zero);
      notifier.updateAllPositionList([]);
      mark('80');
      expect(math.mathMarginsRate(), '1');
      mark('100');
      final highLever = MSXFuturesPositionModel.fromMap({
        ...isolated.toMap(),
        'leverage': 100,
      });
      final reduceMath = MSXFuturesPositionMath(
          coinType: type, position: highLever, symbolM: symbol);
      final reduced = reduceMath.mathIsolatedCanReducedMargins().decimal;
      expect(reduced.toDouble(),
          closeTo(linear ? 75.1 : 0.7448979591836735, 1e-12));
      expect(
          double.parse(reduceMath.mathForcePrice(
              margins: highLever.isolatedMargin.decimal - reduced)),
          closeTo(98, 1e-7));
      final availableToReduce = math.mathIsolatedCanReducedMargins();
      // 已有有效标记价时，后续无效报价不能覆盖缓存或改变风险结果。
      mark('0');
      expect(math.mathForcePrice(), expected);
      expect(math.mathMaintainMargins(), linear ? '5' : '0.05');
      expect(math.mathMarginsRate(), '0.05');
      expect(math.mathIsolatedCanReducedMargins(), availableToReduce);
      notifier.updateAllLeverList([]);
      expect(math.mathForcePrice(), '--');
      expect(crossMath.mathForcePrice(), '--');
    });
  }

  // RWA shares the U-based solver but must use its own config, margin and market state.
  testWidgets('RWA futures cross liquidation estimate uses local risk inputs',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(child: Consumer(builder: (context, ref, child) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    const type = MSXKlineMarketType.rwaFutures;
    final notifier = kGlobalRef.read(futuresStateProvider(type: type).notifier);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'SPCXUSDT',
      'underlyingType': 'U_BASED',
      'baseCoin': 'SPCX',
      'quoteCoin': 'USDT',
      'contractSize': 0.01,
      'pricePrecision': 4,
    });
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'SPCXUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: '100',
            maxNominalValue: '1000000',
            maintMarginRate: '0.005'),
      ])
    ]);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'SPCXUSDT',
      'p': '155.0567',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    final position = MSXFuturesPositionModel.fromMap({
      'symbol': 'SPCXUSDT',
      'positionSide': 'LONG',
      'positionType': 'CROSSED',
      'positionSize': '1640',
      'entryPrice': '147.74390244',
      'isolatedMargin': '12.115',
      'leverage': 20,
    });
    notifier.updateAllPositionList([position]);
    notifier.updateBalanceModelList([
      MSXFuturesBalanceModel.fromMap({
        'coin': 'USDT',
        'walletBalance': '12.115',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '0',
      })
    ]);

    final math = MSXFuturesPositionMath(coinType: type, position: position);
    expect(math.mathForcePrice(), isNot('--'));
  });

  // 配置完整标记：只有网络完整加载才允许可用余额跳过下架仓位，RWA 与普通合约共用规则。
  testWidgets('RWA available skips delisted positions only after complete config',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(child: Consumer(builder: (context, ref, child) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    const type = MSXKlineMarketType.rwaFutures;
    final notifier = kGlobalRef.read(futuresStateProvider(type: type).notifier);
    MSXFuturesState state() => kGlobalRef.read(futuresStateProvider(type: type));
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'AAPLUSDT',
      'underlyingType': 'U_BASED',
      'baseCoin': 'AAPL',
      'quoteCoin': 'USDT',
      'contractSize': 0.01,
      'pricePrecision': 4,
    });
    notifier.updateSymbol(symbol);

    // 标记规则：默认不完整；显式完整后，不传参的写入沿用；缓存写入或空列表重置。
    notifier.updateAllSymbolList([symbol]);
    expect(state().allSymbolListComplete, isFalse);
    notifier.updateAllSymbolList([symbol], complete: true);
    expect(state().allSymbolListComplete, isTrue);
    notifier.updateAllSymbolList([symbol]);
    expect(state().allSymbolListComplete, isTrue);
    notifier.updateAllSymbolList([symbol], complete: false);
    expect(state().allSymbolListComplete, isFalse);
    notifier.updateAllSymbolList([], complete: true);
    expect(state().allSymbolListComplete, isFalse);
    expect(MSXFuturesDataCenter.canSkipUnconfiguredPositions(state()), isFalse);

    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'AAPLUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: '100',
            maxNominalValue: '1000000',
            maintMarginRate: '0.005'),
      ])
    ]);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'AAPLUSDT',
      'p': '350',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    final known = MSXFuturesPositionModel.fromMap({
      'symbol': 'AAPLUSDT',
      'positionSide': 'LONG',
      'positionType': 'CROSSED',
      'positionSize': '1000',
      'entryPrice': '340',
      'leverage': 20,
    });
    final delisted = MSXFuturesPositionModel.fromMap({
      'symbol': 'OLDXUSDT',
      'positionSide': 'LONG',
      'positionType': 'CROSSED',
      'positionSize': '500',
      'entryPrice': '100',
      'leverage': 10,
    });
    notifier.updateBalanceModelList([
      MSXFuturesBalanceModel.fromMap({
        'coin': 'USDT',
        'availableBalanceBase': '500',
        'walletBalance': '500',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '0',
      })
    ]);
    Decimal available() => MSXFuturesDataCenter.getRealAvailableBalanceValue(
        coinType: type, symbolM: symbol);

    // 参照值：只持有已知仓位时的可用余额。
    notifier.updateAllPositionList([known]);
    final reference = available();
    expect(reference, greaterThan(Decimal.zero));

    // 存在列表外仓位、配置不完整：无法区分未加载与下架，可用按 0 保守处理。
    notifier.updateAllPositionList([known, delisted]);
    expect(MSXFuturesDataCenter.unconfiguredCrossSymbols(state()), ['oldxusdt']);
    expect(available(), Decimal.zero);

    // 统一账户下需确认普通和 RWA 目录完整，才能安全跳过已下架仓位。
    notifier.updateAllSymbolList([symbol], complete: true);
    expect(available(), Decimal.zero);
    kGlobalRef.read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier)
        .updateAllSymbolList([MSXFuturesSymbolModel.fromMap({
          ...symbol.toMap(), 'symbol': 'BTCUSDT', 'baseCoin': 'BTC',
        })], complete: true);
    expect(available(), reference);
  });

  testWidgets(
      'order estimate merges same-side positions and uses shared solver',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(child: Consumer(builder: (context, ref, child) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    const type = MSXKlineMarketType.uType;
    final notifier = kGlobalRef.read(futuresStateProvider(type: type).notifier);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'BTCUSDT',
      'underlyingType': 'U_BASED',
      'baseCoin': 'BTC',
      'quoteCoin': 'USDT',
      'contractSize': 1,
      'minQty': 1,
      'pricePrecision': 8,
      'initPositionType': 'ISOLATED',
      'initLeverage': 10,
    });
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'BTCUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: '100',
            maxNominalValue: '1000000',
            maintMarginRate: '0.005'),
      ])
    ]);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'BTCUSDT',
      'p': '100',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    notifier.updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'BTCUSDT', 'c': '100'}));
    notifier.updateBalanceModelList([
      MSXFuturesBalanceModel.fromMap({
        'coin': 'USDT',
        'walletBalance': '200',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '0',
      })
    ]);
    notifier.updateOrderSide(MSXPositionDirection.OPEN);
    notifier.updateUnitType(MSXUnitType.cont);
    notifier.updateCountInputValue('10');
    notifier.updatePriceInputValue('100');
    notifier.updateOrderType(MSXFuturesOrderType.LIMIT);
    final empty = MSXFuturesPositionModel.fromMap({});
    String estimate(MSXFuturesPositionModel position, {bool long = true}) =>
        MSXFuturesLiquidatePriceMath(
          coinType: type,
          longShortType:
              long ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT,
          symbolM: symbol,
          position: position,
          costMargin: '100'.decimal,
        ).mathLiquidatePrice();
    expect(estimate(empty), '90.45226131');
    expect(estimate(empty, long: false), '109.45273631');
    // 市价预计成交价使用最新价；限价使用输入价，标记价仍独立参与风险计算。
    notifier.updatePriceInputValue('110');
    expect(estimate(empty), '100.50251257');
    notifier.updateOrderType(MSXFuturesOrderType.MARKET);
    expect(estimate(empty), '90.45226131');
    final held = MSXFuturesPositionModel.fromMap({
      'symbol': 'BTCUSDT',
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '10',
      'entryPrice': '100',
      'isolatedMargin': '100',
    });
    notifier.updateAllPositionList([held]);
    expect(estimate(held), '90.45226131');
    held.positionType = 'CROSSED';
    notifier.updateAllPositionList([held]);
    notifier.updateBalanceModelList([
      MSXFuturesBalanceModel.fromMap({
        'coin': 'USDT',
        'walletBalance': '200',
        'isolatedMargin': '0',
        'openOrderMarginFrozen': '0',
      })
    ]);
    expect(estimate(held), '90.45226131');
    notifier.clearAccountScopedData();
    notifier.updateAllPositionList([held]);
    expect(estimate(held), '--');
    notifier.updateOrderSide(MSXPositionDirection.CLOSE);
    expect(estimate(held), '--');
  });

  testWidgets('MSFT cross diagnostics capture actual risk inputs and deduplicate',
      (tester) async {
    await tester.pumpWidget(ProviderScope(child: Consumer(builder: (_, ref, __) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    final logs = <String>[];
    const market = MSXKlineMarketType.rwaFutures;
    final notifier = kGlobalRef.read(futuresStateProvider(type: market).notifier);
    MSXFuturesSymbolModel symbol(String ticker, String base, String face) =>
        MSXFuturesSymbolModel.fromMap({
          'symbol': ticker, 'baseCoin': base, 'quoteCoin': 'USDT',
          'underlyingType': 'U_BASED', 'contractSize': face,
          'initPositionType': 'CROSSED', 'initLeverage': 5, 'pricePrecision': 2,
        });
    final msft = symbol('msft_usdt', 'MSFT', '0.001');
    final peer = symbol('peer_usdt', 'PEER', '0.5');
    MSXFuturesPositionModel longPosition(
            MSXFuturesSymbolModel symbol, String size, String entry) =>
        MSXFuturesPositionModel.fromMap({
          'symbol': symbol.symbol, 'assetType': market.accountAssetType,
          'positionSide': 'LONG', 'positionType': 'CROSSED',
          'positionSize': size, 'entryPrice': entry, 'leverage': 5,
        });
    final held = longPosition(msft, '20', '439');
    notifier
      ..updateSymbol(msft)
      ..updateAllSymbolList([msft, peer])
      ..updateAllLeverList([
        for (final symbol in [msft, peer])
          MSXFuturesLeverageResult(symbol: symbol.symbol, leverageBrackets: [
            MSXFuturesLeverageModel(
                maxLeverage: '100', maxNominalValue: '50000',
                maintMarginRate: '0.005'),
          ]),
      ])
      ..updateAllMarkPriceList([
        MSXFuturesPriceModel.fromMap({'s': msft.symbol, 'p': '495.25'}),
        MSXFuturesPriceModel.fromMap({'s': peer.symbol, 'p': '110'}),
      ])
      ..updateTicker(
          MSXFuturesTickertModel.fromMap({'s': msft.symbol, 'c': '500'}))
      ..updateAllPositionList([held, longPosition(peer, '2', '100')])
      ..updateOrderSide(MSXPositionDirection.OPEN)
      ..updateOrderType(MSXFuturesOrderType.MARKET)
      ..updateUnitType(MSXUnitType.amount)
      ..updateCountInputValue('0.041');
    void updateWallet(String wallet) => notifier.updateBalanceModelList([
          MSXFuturesBalanceModel.fromMap({
            'coin': 'USDT', 'walletBalance': wallet,
            'isolatedMargin': '10', 'openOrderMarginFrozen': '5',
            'availableBalanceBase': '8.1234', 'crossedMargin': '12.5',
          }),
        ]);
    String estimate({String? cached}) {
      final previousDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) {
        if (message != null && message.startsWith('[MsftLiquidation]')) {
          logs.add(message);
        }
      };
      try {
        return MSXFuturesLiquidatePriceMath(
          coinType: market,
          longShortType: MSXLongShortDirection.LONG,
          symbolM: msft,
          position: held,
          costMargin: '6.65'.decimal,
        ).mathLiquidatePrice(debugCachedEstimate: cached);
      } finally {
        debugPrint = previousDebugPrint;
      }
    }

    updateWallet('100');
    expect(estimate(), '--');
    expect(estimate(), '--');
    const enabled = bool.fromEnvironment('MSX_MSFT_LIQ_DEBUG');
    if (enabled) {
      expect(logs, hasLength(5));
      expect(logs[0], contains('result=-- targetCount=1 reference=495.25'));
      expect(logs[1], contains('walletBalance=100 isolatedMargin=10 '
          'openOrderMarginFrozen=5 crossBalance=85'));
      expect(logs[1], contains('availableBalanceBase=8.1234 crossedMargin=12.5 '
          'longMarginMode=CROSS shortMarginMode=CROSS'));
      expect(logs[2], contains('orderContracts=41 priorContracts=20 '
          'mergedContracts=61 face=0.001 riskQuantity=0.061 '
          'orderPrice=500 priorEntry=439 mergedEntry=480'));
      expect(logs[3], contains('peer_usdt side=LONG mark=110 pnl=10 maintenance=0.55'));
      expect(logs[4], contains('otherPnl=10 otherMaintenance=0.55 '
          'effectiveCrossBalance=94.45'));
    }
    updateWallet('90');
    expect(estimate(), '--');
    if (enabled) {
      expect(logs, hasLength(10));
      expect(logs.last, contains('effectiveCrossBalance=84.45'));
      expect(estimate(cached: '--'), '--');
      expect(estimate(cached: '--'), '--');
      expect(logs, hasLength(20));
      expect(logs[10], contains('source=confirmation cached=--'));
      expect(logs[15], contains('source=confirmation cached=--'));
    } else {
      expect(logs, isEmpty);
    }
  });
}
