import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_depth_progress.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

void main() {
  group('calculateFuturesDepthProgresses', () {
    test('uses each level amount relative to the visible side maximum', () {
      final progresses = calculateFuturesDepthProgresses([
        MSXDepthItemModel(amountDecimal: '100'),
        MSXDepthItemModel(amountDecimal: '1'),
        MSXDepthItemModel(amountDecimal: '25'),
      ]);

      expect(progresses, [1.0, 0.01, 0.25]);
    });

    test('keeps bid and ask normalization independent', () {
      final bidProgresses = calculateFuturesDepthProgresses([
        MSXDepthItemModel(amountDecimal: '8'),
        MSXDepthItemModel(amountDecimal: '4'),
      ]);
      final askProgresses = calculateFuturesDepthProgresses([
        MSXDepthItemModel(amountDecimal: '100'),
        MSXDepthItemModel(amountDecimal: '20'),
      ]);

      expect(bidProgresses, [1.0, 0.5]);
      expect(askProgresses, [1.0, 0.2]);
    });

    test('returns zero for empty, invalid, and non-positive amounts', () {
      expect(calculateFuturesDepthProgresses([]), isEmpty);
      expect(
        calculateFuturesDepthProgresses([
          MSXDepthItemModel(amountDecimal: 'invalid'),
          MSXDepthItemModel(amountDecimal: '-1'),
          MSXDepthItemModel(amountDecimal: '0'),
        ]),
        [0.0, 0.0, 0.0],
      );
    });

    test('falls back to amount when the raw decimal field is absent', () {
      final progresses = calculateFuturesDepthProgresses([
        MSXDepthItemModel(amount: '2.5'),
        MSXDepthItemModel(amount: '10'),
      ]);

      expect(progresses, [0.25, 1.0]);
    });
  });

  test('shared progress helpers use the raw amount for each visible side', () {
    final items = [
      MSXDepthItemModel(amountDecimal: '40'),
      MSXDepthItemModel(amountDecimal: '10'),
    ];

    expect(maxDepthAmount(items), 40);
    expect(depthAmountProgress(items[0], 40), 1.0);
    expect(depthAmountProgress(items[1], 40), 0.25);
  });

  test('futures recalculateDepthAmount replaces cumulative progress per side',
      () async {
    final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(
      MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        futuresMarketConfig:
            MSXFuturesSymbolModel.fromMap({'contractSize': '1'}),
        bids: [
          MSXDepthItemModel(amount: '100', amountDecimal: '100', progress: 0.5),
          MSXDepthItemModel(amount: '1', amountDecimal: '1', progress: 1),
        ],
        asks: [
          MSXDepthItemModel(amount: '80', amountDecimal: '80', progress: 0.8),
          MSXDepthItemModel(amount: '20', amountDecimal: '20', progress: 1),
        ],
        futuresUnitType: MSXUnitType.cont,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      ),
    );

    final bids = result[0] as List<MSXDepthItemModel>;
    final asks = result[1] as List<MSXDepthItemModel>;
    expect(bids.map((item) => item.progress), [1.0, 0.01]);
    expect(asks.map((item) => item.progress), [1.0, 0.25]);
  });

  test('spot depth passes through the original object and progress',
      () async {
    // 非合约盘口透传原对象，保留累计比例、委托标记和全部统计字段。
    final original = MSXDepthItemModel(
      price: '10', amount: '2', showAmount: '2', amountDecimal: '2',
      progress: 0.2, hasOrder: true, totalAmount: '3', showTotalAmount: '3',
      amountInQuote: '20', showAmountInQuote: '20',
      totalAmountInQuote: '30', showTotalAmountInQuote: '30',
    );
    final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(
      MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.spot,
        bids: [original], asks: [], futuresUnitType: MSXUnitType.cont,
        isChineseLang: false, isChineseSimple: false,
        mGroupingSeparator: ',', mDecimalSeparator: '.',
      ),
    );
    final updated = (result[0] as List<MSXDepthItemModel>).single;
    expect(updated, same(original));
    expect(updated.progress, 0.2);
    expect(result[1] as List<MSXDepthItemModel>, isEmpty);
    expect(original.progress, 0.2);
    expect(updated.price, original.price);
    expect(updated.amount, original.amount);
    expect(updated.amountDecimal, original.amountDecimal);
    expect(updated.showAmount, original.showAmount);
    expect(updated.hasOrder, original.hasOrder);
    expect(updated.totalAmount, original.totalAmount);
    expect(updated.showTotalAmount, original.showTotalAmount);
    expect(updated.amountInQuote, original.amountInQuote);
    expect(updated.showAmountInQuote, original.showAmountInQuote);
    expect(updated.totalAmountInQuote, original.totalAmountInQuote);
    expect(updated.showTotalAmountInQuote, original.showTotalAmountInQuote);
  });

  group('recalculateDepthAmount follows futuresUnitType', () {
    // 1 张 = 1 BTC（contractSize=1），盘口 2 张，价格 100
    MSXJCDepthComputeMessage messageWith(MSXUnitType unitType) {
      return MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        currentPrice: '100',
        bidLeverage: 10,
        askLeverage: 20,
        futuresMarketConfig:
            MSXFuturesSymbolModel.fromMap({'contractSize': '1'}),
        bids: [MSXDepthItemModel(amount: '2', amountDecimal: '2')],
        asks: [MSXDepthItemModel(amount: '2', amountDecimal: '2')],
        futuresUnitType: unitType,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );
    }

    test('cont shows contract count as-is', () async {
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(messageWith(MSXUnitType.cont));
      final bids = result[0] as List<MSXDepthItemModel>;
      expect(bids.first.showAmount, '2');
    });

    test('amount converts contracts to base coin quantity', () async {
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(messageWith(MSXUnitType.amount));
      final bids = result[0] as List<MSXDepthItemModel>;
      // 2 张 × 1 BTC/张 = 2 BTC
      expect(bids.first.showAmount, '2');
    });

    test('nominalValue converts contracts to notional value', () async {
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(messageWith(MSXUnitType.nominalValue));
      final bids = result[0] as List<MSXDepthItemModel>;
      // 2 张 × 1 BTC/张 × 100 价格 = 200
      expect(bids.first.showAmount, '200');
    });

    test('costValue uses the leverage for each order book side', () async {
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(messageWith(MSXUnitType.costValue));
      final bids = result[0] as List<MSXDepthItemModel>;
      final asks = result[1] as List<MSXDepthItemModel>;

      expect(bids.first.showAmount, '20');
      expect(asks.first.showAmount, '10');
    });

    test('nominalValue uses each order book level price', () async {
      final symbol = MSXFuturesSymbolModel.fromMap({'contractSize': '1'})
        ..quoteCoinDisplayPrecision = 2;
      final message = MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        currentPrice: '100',
        futuresMarketConfig: symbol,
        bids: [
          MSXDepthItemModel(
              price: '90', amount: '2', amountDecimal: '2'),
          MSXDepthItemModel(
              price: '110', amount: '2', amountDecimal: '2'),
        ],
        asks: const [],
        futuresUnitType: MSXUnitType.nominalValue,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );

      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(message);
      final bids = result[0] as List<MSXDepthItemModel>;

      expect(bids.map((item) => item.showAmount), ['180', '220']);
    });

    test('U-based nominal value uses quote coin display precision', () {
      final symbol = MSXFuturesSymbolModel.fromMap({})
        ..contractSize = 0.001
        ..quoteCoinDisplayPrecision = 2
        ..baseCoinDisplayPrecision = 8;

      expect(
        MSXUnitHelper.contUnitPrecision(
          MSXUnitType.nominalValue,
          futuresType: MSXFuturesType.uFuturesPerpetual,
          config: symbol,
        ),
        2,
      );
    });

    test('fractional contracts are not truncated to zero', () async {
      // BTC 等小数合约：接口原始数量 0.01712 张，amount 已被上游取整为 0
      final message = MSXJCDepthComputeMessage(
        marketType: MSXKlineMarketType.uType,
        currentPrice: '60000',
        futuresMarketConfig:
            MSXFuturesSymbolModel.fromMap({'contractSize': '0.001'})
              ..minQty = 0.00001,
        bids: [MSXDepthItemModel(amount: '0', amountDecimal: '0.01712')],
        asks: [MSXDepthItemModel(amount: '0', amountDecimal: '0.01712')],
        futuresUnitType: MSXUnitType.cont,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );
      final result = await MSXJCFuturesWSHelper()
          .recalculateDepthAmount(message);
      final bids = result[0] as List<MSXDepthItemModel>;
      // 小数张必须保留，不能被 toInt 截断为 0
      expect(bids.first.showAmount, isNot('0'));
      expect(bids.first.showAmount, startsWith('0.017'));
    });
  });
}
