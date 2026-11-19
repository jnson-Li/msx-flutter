import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  // 使用真实 Provider、持仓风险计算和中文错误文案，不连接行情或交易接口。
  testWidgets('existing ETH position retains fractional remaining maximum',
      (tester) async {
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
      ),
    ));
    await tester.pumpAndSettle();
    const type = MSXKlineMarketType.uType;
    final provider = futuresStateProvider(type: type);
    final notifier = kGlobalRef.read(provider.notifier);
    // 从接口原始字段构造各场景，避免 toMap 带入上一个场景的精确数量字段。
    const symbolPayload = {
      'symbol': 'ETHUSDT',
      'baseCoin': 'eth',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractSize': '1',
      'minQty': '0.0001',
      'initLeverage': 10,
      'initPositionType': 'ISOLATED',
      'takerFee': 0,
    };
    final symbol = MSXFuturesSymbolModel.fromMap(symbolPayload);
    notifier.updateSymbol(symbol);
    notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'walletBalance': '100000',
      'availableBalanceBase': '100000',
      'crossedMargin': '0',
      'isolatedMargin': '5400',
      'openOrderMarginFrozen': '0',
    }));
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'ETHUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
          maxLeverage: '10',
          maxNominalValue: '28000',
          maintMarginRate: '0',
        ),
      ]),
    ]);

    void setPositions({String frozen = '0', String size = '9'}) {
      notifier.updateAllPositionList([
        for (final side in ['LONG', 'SHORT'])
          MSXFuturesPositionModel.fromMap({
            'symbol': 'ETHUSDT',
            'positionSide': side,
            'positionType': 'ISOLATED',
            'positionSize': size,
            'entryPrice': '3000',
            'leverage': 10,
            'openOrderMarginFrozen': frozen,
            'isolatedMargin': '2700',
          }),
      ]);
    }

    MSXFuturesState state({String count = '11'}) =>
        kGlobalRef.read(provider).copyWith(
              unitType: MSXUnitType.amount,
              orderSide: MSXPositionDirection.OPEN,
              orderType: MSXFuturesOrderType.LIMIT,
              priceInputValue: '3000',
              countInputValue: count,
            );

    String? error(MSXFuturesState value, MSXLongShortDirection side) => value
        .maximumQuantityError(context, longshortType: side, countUnit: 'ETH');

    setPositions();
    for (final side in MSXLongShortDirection.values) {
      // 2.7 万持仓占用 2.8 万风险上限后，只剩 0.3333 ETH，不能提示成 0。
      expect(state().getMaxOpenOrCloseZhang(side).toString(), '0.3333');
      expect(error(state(), side), '数量不能高于0.3333 ETH');
      expect(error(state(count: '0.3333'), side), isNull);
      expect(error(state(count: '0.3334'), side), '数量不能高于0.3333 ETH');
    }

    // 未成交订单同样占用额度；额度耗尽仍拦截，提示明确的杠杆上限。
    setPositions(frozen: '100');
    for (final side in MSXLongShortDirection.values) {
      expect(error(state(), side), '超出该杠杆倍数下的最大数量');
    }
    setPositions(size: '10');
    expect(error(state(), MSXLongShortDirection.LONG), '超出该杠杆倍数下的最大数量');

    // 原有整数张合约仍按整张向下取整，币数量及名义价值沿用同一额度。
    notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({
      ...symbolPayload,
      'contractSize': '0.01',
      'minQty': '1',
    }));
    setPositions(size: '900');
    final legacy = state();
    expect(legacy.getMaxOpenOrCloseZhang(MSXLongShortDirection.LONG),
        Decimal.fromInt(33));
    expect(error(legacy, MSXLongShortDirection.LONG), '数量不能高于0.33 ETH');
    expect(error(state(count: '0.33'), MSXLongShortDirection.LONG), isNull);
    expect(error(state(count: '0.34'), MSXLongShortDirection.LONG),
        '数量不能高于0.33 ETH');
    final nominal = state(count: '31000').copyWith(
      unitType: MSXUnitType.nominalValue,
    );
    expect(
        nominal.maximumQuantityError(context,
            longshortType: MSXLongShortDirection.LONG, countUnit: 'USDT'),
        startsWith('数量不能高于990'));
    // 剩余风险额度不足一张同样属于杠杆上限，不能误报资金不足。
    setPositions(size: '933');
    expect(error(state(), MSXLongShortDirection.LONG), '超出该杠杆倍数下的最大数量');
    notifier.updateSymbol(symbol);

    // 首次下单及零余额分别覆盖正常路径与资金耗尽，避免放宽真实限制。
    setPositions(size: '0');
    expect(error(state(count: '9'), MSXLongShortDirection.LONG), isNull);
    notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'walletBalance': '0',
      'availableBalanceBase': '0',
      'crossedMargin': '0',
      'isolatedMargin': '0',
      'openOrderMarginFrozen': '0',
    }));
    expect(error(state(), MSXLongShortDirection.LONG), '保证金不足');
    expect(
        error(state().copyWith(orderSide: MSXPositionDirection.CLOSE),
            MSXLongShortDirection.LONG),
        context.l10n().toast_num_can_close_max_error);

    // 截图回归：75 倍逐仓、已有多仓、余额充足，买入 1 ETH 超出剩余 0.31。
    // 持仓成本和风险档位为测试构造值，用于复现截图的可开多/空，不代表账号实值。
    notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({
      ...symbolPayload,
      'initLeverage': 75,
      'minQty': '0.01',
      'marketTakeBound': 0.05,
    }));
    notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'walletBalance': '10034796.71',
      'availableBalanceBase': '10034796.71',
      'crossedMargin': '0',
      'isolatedMargin': '0',
      'openOrderMarginFrozen': '0',
    }));
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'ETHUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
          maxLeverage: '75',
          maxNominalValue: '30000',
          maintMarginRate: '0',
        ),
      ]),
    ]);
    notifier.updateAllPositionList([
      MSXFuturesPositionModel.fromMap({
        'symbol': 'ETHUSDT',
        'positionSide': 'LONG',
        'positionType': 'ISOLATED',
        'positionSize': '11',
        'entryPrice': '2647',
        'leverage': 75,
        'openOrderMarginFrozen': '0',
      }),
    ]);
    final screenshotState = state(count: '1').copyWith(
      orderType: MSXFuturesOrderType.MARKET,
      tickerM: MSXFuturesTickertModel.fromMap({'s': 'ETHUSDT', 'c': '2647'}),
      markPriceM: MSXFuturesPriceModel.fromMap({'s': 'ETHUSDT', 'p': '2647'}),
    );
    final longMath = screenshotState.getMath(MSXLongShortDirection.LONG);
    final shortMath = screenshotState.getMath(MSXLongShortDirection.SHORT);
    expect(longMath.openLongDisplayAmounts().toString(), '0.31');
    expect(shortMath.openShortDisplayAmounts().toString(), '11.33');
    // 旧校验按面值精度显示确实为 0；新校验与按钮可开数量一致。
    expect(
        longMath
            .openLongDisplayAmounts()
            .scaleString(digits: screenshotState.getOrderCountPrecision()),
        '0');
    expect(
        error(screenshotState, MSXLongShortDirection.LONG), '数量不能高于0.31 ETH');
    expect(error(screenshotState, MSXLongShortDirection.SHORT), isNull);
  });
}
