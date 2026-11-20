import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';


void main() {
  // 使用真实数量输入格式器验证编辑/粘贴，不允许超精度输入被悄悄改成较小订单。
  for (final digits in [0, 3]) {
    test('rejects complete overprecision edit with $digits decimals', () {
      var rejected = 0;
      final formatter = MSXFuturesQuantityFormatter(
        digits: digits,
        onRejected: () => rejected++,
      );
      const old = TextEditingValue(text: '1');
      final invalid = digits == 0 ? '1.5' : '0.0019';
      expect(formatter.formatEditUpdate(old, TextEditingValue(text: invalid)),
          old);
      expect(rejected, 1);
      for (final text in [
        '',
        '0',
        '1',
        if (digits > 0) ...['0.', '0.001', '0.015']
      ]) {
        final value = TextEditingValue(text: text);
        expect(formatter.formatEditUpdate(old, value), value);
      }
      for (final text in ['-1', 'NaN', '1e3', 'abc']) {
        expect(
            formatter.formatEditUpdate(old, TextEditingValue(text: text)), old);
      }
    });
  }

  test('normalizes redundant leading zeros while preserving decimal input', () {
    final formatter = MSXFuturesQuantityFormatter(digits: 3);
    final normalized = formatter.formatEditUpdate(
      const TextEditingValue(text: '0'),
      const TextEditingValue(
        text: '0500',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    expect(normalized.text, '500');
    expect(normalized.selection, const TextSelection.collapsed(offset: 3));

    final decimal = formatter.formatEditUpdate(
      const TextEditingValue(text: '0'),
      const TextEditingValue(
        text: '000.125',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(decimal.text, '0.125');
    expect(decimal.selection, const TextSelection.collapsed(offset: 5));
  });

  test('contract input can show inline error for fractional quantity', () {
    final formatter = MSXFuturesQuantityFormatter(
      digits: 0,
      allowFractionalInput: true,
    );
    for (final text in ['0.', '0.5', '0500']) {
      final value = TextEditingValue(text: text);
      expect(formatter.formatEditUpdate(const TextEditingValue(), value).text,
          text == '0500' ? '500' : text);
    }

  });

  test('normalizes full-width decimal points from IME keyboards', () {
    final formatter = MSXFuturesQuantityFormatter(digits: 4);
    // 中文全角句点（。U+3002）归一化为半角小数点，光标偏移保持不变
    final dotZh = formatter.formatEditUpdate(
      const TextEditingValue(text: '0'),
      const TextEditingValue(
        text: '0。5',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    expect(dotZh.text, '0.5');
    expect(dotZh.selection, const TextSelection.collapsed(offset: 2));

    // 全角小数点（．U+FF0E）归一化为半角小数点
    final dotFull = formatter.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(text: '．5'),
    );
    expect(dotFull.text, '.5');

    // 超精度的全角小数仍按超精度拒绝，不被静默截断
    var rejected = 0;
    final formatter2 = MSXFuturesQuantityFormatter(
      digits: 2,
      onRejected: () => rejected++,
    );
    const old = TextEditingValue(text: '1');
    expect(
      formatter2.formatEditUpdate(old, const TextEditingValue(text: '1。234')),
      old,
    );
    expect(rejected, 1);

    // 全角标点后的非法字符仍被拒绝
    expect(
      formatter.formatEditUpdate(
        const TextEditingValue(text: '1'),
        const TextEditingValue(text: '1。a'),
      ),
      const TextEditingValue(text: '1'),
    );
  });

  test('BTC conversion and exact serialization use whole contracts', () {
    for (final entry in {'0.001': '1', '0.015': '15', '0.123': '123'}.entries) {
      final value = MSXUnitConverter.getDecimalZhang(
        unitType: MSXUnitType.amount,
        sideType: MSXLongShortDirection.LONG,
        isUBased: true,
        par: '0.001',
        amounts: entry.key,
        inputPrice: '60000',
        newestPrice: '60000',
        leverage: BigInt.one,
      );
      expect(MSXFuturesOrderQuantity.serialize(value), entry.value);
    }
    for (final text in ['0', '-1', '0.8', '1.9', '15.8']) {
      expect(() => MSXFuturesOrderQuantity.serialize(Decimal.parse(text)),
          throwsFormatException);
    }
    expect(MSXFuturesOrderQuantity.serialize(Decimal.parse('9007199254740993')),
        '9007199254740993');
    expect(
        MSXFuturesOrderQuantity.isValid(Decimal.one,
            minQty: Decimal.fromInt(2)),
        isFalse);
  });

  test('server contract quantities retain fractions when converted for display', () {
    final amount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: MSXUnitType.amount,
      isUBased: true,
      zhang: Decimal.parse('1.25'),
      par: '0.1',
      price: '10',
    );
    expect(amount, '0.125');
    // 张单位由调用方直接展示后台原始 Decimal，不调用 BigInt 入口。
    expect(Decimal.parse('1.25').toString(), '1.25');
  });

  test('system sizing floors without increasing quantity to minimum', () {
    expect(MSXFuturesOrderQuantity.floor(Decimal.parse('15.8')),
        Decimal.fromInt(15));
    expect(MSXFuturesOrderQuantity.floor(Decimal.parse('0.8')), Decimal.zero);
    expect(
        MSXUnitConverter.getSliderZhang(
          maximum: Decimal.fromInt(8),
          percent: 10,
          minimum: Decimal.one,
        ),
        Decimal.zero);
    expect(
        MSXUnitConverter.getSliderZhang(
          maximum: Decimal.fromInt(158),
          percent: 10,
          minimum: Decimal.one,
        ),
        Decimal.fromInt(15));
  });

  test('quantity hint turns invalid only for manual quantities below rules',
      () {
    expect(
      MSXFuturesQuantityText.hasInvalidInput(
        input: '0.0005',
        sliderActive: false,
        quantities: [Decimal.parse('0.5'), Decimal.parse('0.5')],
        minQty: Decimal.one,
      ),
      isTrue,
    );
    expect(
      MSXFuturesQuantityText.hasInvalidInput(
        input: '1',
        sliderActive: false,
        quantities: [Decimal.one, Decimal.one],
        minQty: Decimal.one,
      ),
      isFalse,
    );
    expect(
      MSXFuturesQuantityText.hasInvalidInput(
        input: '1',
        sliderActive: false,
        quantities: [Decimal.one, Decimal.parse('0.5')],
        minQty: Decimal.one,
      ),
      isTrue,
    );
    expect(
      MSXFuturesQuantityText.hasInvalidInput(
        input: '',
        sliderActive: false,
        quantities: [Decimal.zero, Decimal.zero],
        minQty: Decimal.one,
      ),
      isFalse,
    );
    expect(
      MSXFuturesQuantityText.hasInvalidInput(
        input: '0.0005',
        sliderActive: true,
        quantities: [Decimal.zero, Decimal.zero],
        minQty: Decimal.one,
      ),
      isFalse,
    );
  });

  // 真实 Provider 状态与换算扩展，注入 WidgetRef 以隔离界面全局引用，不连接外部服务。
  testWidgets('manual input and confirmation preserve BTC and ETH quantities',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(child: Consumer(builder: (context, ref, child) {
      kGlobalRef = ref;
      return const SizedBox();
    })));
    for (final par in ['0.001', '0.01']) {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'contractSize': par,
        'minQty': 1,
        'underlyingType': 'U_BASED',
        'initLeverage': 1,
        'symbol': par == '0.001' ? 'BTCUSDT' : 'ETHUSDT',
      });
      final state = MSXFuturesState.init(MSXKlineMarketType.uType).copyWith(
        symbolM: symbol,
        unitType: MSXUnitType.amount,
        countInputValue: '0.015',
        priceInputValue: '60000',
      );
      expect(state.getOrderCountPrecision(), par == '0.001' ? 3 : 2);
      final zhang = state.getZhang(MSXLongShortDirection.LONG);
      expect(zhang.toString(), par == '0.001' ? '15' : '1.5');
      expect(state.getFinalOrderCount(MSXLongShortDirection.LONG), '0.015');
      expect(MSXFuturesOrderQuantity.isValid(zhang), par == '0.001');
      expect(
          state.copyWith(unitType: MSXUnitType.cont).getOrderCountPrecision(),
          0);
    }
  });

  // 使用主交易表单的数量计算和真实 Repository，拦截最终请求中的整数张。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('${market.name} 四种输入单位最终都提交整数张', (tester) async {
      await tester.pumpWidget(
          ProviderScope(child: Consumer(builder: (_, ref, __) {
        kGlobalRef = ref;
        return const SizedBox();
      })));
      final inverse = market.isCoinMode;
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'fixture_usdt',
        'underlyingType': inverse ? 'C_BASED' : 'U_BASED',
        'contractSize': inverse ? '100' : '0.001',
        'minQty': '1',
        'initLeverage': 20,
      });
      final price = inverse ? '2000' : '350';
      final state = MSXFuturesState.init(market).copyWith(
        symbolM: symbol,
        orderType: MSXFuturesOrderType.LIMIT,
        priceInputValue: price,
        tickerM: MSXFuturesTickertModel.fromMap({'s': symbol.symbol, 'c': price}),
      );
      final dio = Dio();
      addTearDown(dio.close);
      final payloads = <Map<String, dynamic>>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        payloads.add(Map<String, dynamic>.from(options.data as Map));
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': true},
        ));
      }));
      final repository = MSXFuturesRepository(
        type: market,
        orderWebSocketStatus: () => 'fixture',
        positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      );
      final units = {
        MSXUnitType.cont: '1000',
        MSXUnitType.amount: inverse ? '100000' : '1',
        MSXUnitType.nominalValue: inverse ? '50' : '350',
        MSXUnitType.costValue: inverse ? '2.5' : '17.5',
      };
      const side = MSXLongShortDirection.LONG;
      for (final entry in units.entries) {
        final order = state.copyWith(
            unitType: entry.key, countInputValue: entry.value);
        expect(order.getFinalOrderCount(side), entry.value);
        final quantity = formatFuturesOrderQuantity(order.getZhang(side));
        await tester.runAsync(() => repository.createOrder(
          symbol: symbol.symbol,
          orderSide: 'BUY',
          orderType: 'LIMIT',
          origQty: quantity,
          positionSide: side.value,
          timeInForce: 'GTC',
        ));
      }
      expect(payloads.map((body) => body['origQty']), everyElement('1000'));
      expect(payloads, hasLength(4));
    });
  }

  for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.rwaFutures]) {
    testWidgets('${market.name} 市价名义价值确认与下单换算使用同一价格',
        (tester) async {
      await tester.pumpWidget(
          ProviderScope(child: Consumer(builder: (_, ref, __) {
        kGlobalRef = ref;
        return const SizedBox();
      })));
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'fixture_usdt',
        'underlyingType': 'U_BASED',
        'contractSize': '0.001',
        'minQty': '1',
        'initLeverage': 20,
      });
      final state = MSXFuturesState.init(market).copyWith(
        symbolM: symbol,
        orderType: MSXFuturesOrderType.MARKET,
        unitType: MSXUnitType.nominalValue,
        countInputValue: '350',
        tickerM: MSXFuturesTickertModel.fromMap({'s': symbol.symbol, 'c': '350'}),
        markPriceM: MSXFuturesPriceModel.fromMap({'s': symbol.symbol, 'p': '400'}),
      );
      const side = MSXLongShortDirection.LONG;
      expect(formatFuturesOrderQuantity(state.getZhang(side)), '1000');
      expect(state.getFinalOrderCount(side), '350');
    });
  }

  // 非法数量在 Repository 构造请求前抛出，所有委托类型都不能绕过输入框直接提交小数。
  test('repositories reject fractional quantity before network access',
      () async {
    final repository = MSXFuturesRepository(type: MSXKlineMarketType.uType);
    await expectLater(
        repository.createOrder(
          symbol: 'BTCUSDT',
          orderSide: 'BUY',
          orderType: 'LIMIT',
          origQty: '1.5',
          positionSide: 'LONG',
          timeInForce: 'GTC',
        ),
        throwsFormatException);
    await expectLater(
        repository.createBackHandOrder(
          symbol: 'BTCUSDT',
          orderSide: 'BUY',
          orderType: 'MARKET',
          origQty: '1.25',
          positionSide: 'LONG',
          timeInForce: 'IOC',
        ),
        throwsFormatException);
    await expectLater(
        repository.createPlanOrder(
          symbol: 'BTCUSDT',
          orderSide: 'BUY',
          entrustType: 'STOP',
          origQty: '0.8',
          positionSide: 'LONG',
          timeInForce: 'GTC',
          stopPrice: '60000',
          triggerPriceType: 'LATEST_PRICE',
        ),
        throwsFormatException);
    await expectLater(
        repository.createTrackOrder(
          symbol: 'BTCUSDT',
          orderSide: 'BUY',
          callback: 'FIXED',
          origQty: '1.2',
          positionSide: 'LONG',
          positionType: 'CROSSED',
          callbackVal: '1',
          triggerPriceType: 'LATEST_PRICE',
        ),
        throwsFormatException);
    await expectLater(
        repository.updateOrder(
          orderId: 1,
          origQty: Decimal.parse('1.5'),
          price: Decimal.one,
        ),
        throwsFormatException);
    await expectLater(
        repository.followUpOrder(
          orderId: 1,
          origQty: Decimal.parse('1.5'),
        ),
        throwsFormatException);
    await expectLater(
        repository.createStopProfitLoss(
          symbol: 'BTCUSDT',
          origQty: '1.5',
          positionSide: 'LONG',
          triggerPriceType: 'MARK_PRICE',
          closeType: 'FIXED',
          stopPLParams: const {},
        ),
        throwsFormatException);
    await expectLater(
        repository.updateStopProfitLoss(
          profitId: '1',
          origQty: '1.5',
          closeType: 'FIXED',
          stopPLParams: const {},
        ),
        throwsFormatException);
    await expectLater(
        repository.closeCopyTrade(isLeader: false, origQty: '1.5'),
        throwsFormatException);
    await expectLater(
        MSXCopyFuturesRepository.closeCopyTrade(
          isLeader: false,
          origQty: '1.5',
        ),
        throwsFormatException);
  });
}
