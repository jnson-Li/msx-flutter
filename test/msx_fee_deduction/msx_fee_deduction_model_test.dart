import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';

Map<String, dynamic> feeOverviewJson({
  String productLine = 'CRYPTO_SPOT',
  String id = '640',
  bool lineEnabled = true,
  bool enabled = false,
  String version = '0',
}) =>
    {
      'productLine': productLine,
      'symbolId': id,
      'symbol': 'sol_usdt',
      'lineEnabled': lineEnabled,
      'discountRatio': '0.25',
      'configVersion': '99',
      'preference': {'enabled': enabled, 'version': version},
      'msx': {
        'currency': 'MSX',
        'coin': 'msx',
        'available': '128.56',
        'assetUsage': 'FEE_ONLY',
        'marginEligible': false,
      },
      'buyFeeRate': '0.003',
      'sellFeeRate': null,
      'makerRate': '0.002',
      'takerRate': '0.004',
      'discountedMakerRate': '0.0015',
      'discountedTakerRate': '0.003',
      'buy': {
        'makerRate': '0.003',
        'takerRate': '0.003',
        'discountedMakerRate': '0.00225',
        'discountedTakerRate': '0.00225',
      },
      'sell': {
        'makerRate': '0.002',
        'takerRate': '0.004',
        'discountedMakerRate': '0.0015',
        'discountedTakerRate': '0.003',
      },
    };

void main() {
  // 服务端方向对象是最终费率来源，不能再次叠加顶层或 VIP 费率。
  test('selects direction and target state, preserving percentage precision',
      () {
    final model = MSXFeeDeductionOverview.fromJson(feeOverviewJson());
    expect(model.buy.maker(false), '0.3%');
    expect(model.buy.taker(true), '0.225%');
    expect(model.sell.maker(true), '0.15%');
    expect(model.sell.taker(false), '0.4%');
    expect(model.version, '0');
    expect(model.available, '128.56');
  });

  // 合约从顶层解析四个字段，保存偏好只改开关和版本，不能丢失费率来源。
  for (final product in ['CRYPTO_FUTURES', 'RWA_FUTURES']) {
    test('$product reads and preserves top-level Maker/Taker rates', () {
      final model = MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product));
      expect(model.futuresRates.maker(false), '0.2%');
      expect(model.futuresRates.maker(true), '0.15%');
      expect(model.futuresRates.taker(false), '0.4%');
      expect(model.futuresRates.taker(true), '0.3%');
      final saved = model.saved(MSXFeePreferenceResult.fromJson({
        'productLine': product,
        'enabled': true,
        'version': '1',
        'status': 'ACCEPTED',
      }));
      expect(saved.futuresRates.maker(false), '0.2%');
      expect(saved.futuresRates.maker(true), '0.15%');
      expect(saved.futuresRates.taker(false), '0.4%');
      expect(saved.futuresRates.taker(true), '0.3%');
    });
  }

  test('zero and negative rates are values; missing direction is unknown', () {
    final json = feeOverviewJson();
    json['buy'] = {
      'makerRate': '-0.00001',
      'takerRate': '0',
      'discountedMakerRate': '-0.00001',
      'discountedTakerRate': '0',
    };
    json.remove('sell');
    final model = MSXFeeDeductionOverview.fromJson(json);
    expect(model.buy.maker(false), '-0.001%');
    expect(model.buy.taker(true), '0%');
    expect(model.sell.maker(false), '--');
    expect(model.sell.taker(true), '--');
  });

  test('zero discount remains valid and 100 percent allows empty MSX balance',
      () {
    final json = feeOverviewJson()..['discountRatio'] = '0';
    expect(MSXFeeDeductionOverview.fromJson(json).discountPercent, '0');
    json['discountRatio'] = '1';
    json['msx'] = null;
    final model = MSXFeeDeductionOverview.fromJson(json);
    expect(model.discountPercent, '100');
    expect(model.available, isNull);
  });

  test('MSX metadata remains optional and preserves server asset usage', () {
    final json = feeOverviewJson()..['msx'] = null;
    expect(MSXFeeDeductionOverview.fromJson(json).available, isNull);
    json['msx'] = {'available': '0'};
    expect(MSXFeeDeductionOverview.fromJson(json).available, '0');
    json['productLine'] = 'CRYPTO_FUTURES';
    json['msx'] = {'available': '100', 'assetUsage': 'MARGIN'};
    final model = MSXFeeDeductionOverview.fromJson(json);
    expect(model.available, '100');
    expect(model.assetUsage, 'MARGIN');
  });

  test('account overview accepts responses without a symbol ID', () {
    final model =
        MSXFeeDeductionOverview.fromJson(feeOverviewJson()..remove('symbolId'));
    const target = MSXFeeDeductionTarget(
        productLine: 'CRYPTO_SPOT',
        symbolId: '641',
        symbol: 'btc_usdt',
        scope: 'spot');
    expect(target.accepts(model), true);
    expect(model.buy.taker(true), '0.225%');
  });

  test(
      'validates required identity and does not treat malformed state as false',
      () {
    for (final field in ['productLine', 'lineEnabled', 'preference']) {
      final json = feeOverviewJson()..remove(field);
      expect(
          () => MSXFeeDeductionOverview.fromJson(json), throwsFormatException);
    }
  });
}
