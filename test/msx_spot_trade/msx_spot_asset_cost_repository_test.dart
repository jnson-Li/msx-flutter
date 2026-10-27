import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_asset_cost_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

void main() {
  // 检查输入的实际位数，包括粘贴的尾零和前导零，不依赖浮点数转换。
  test('整数最多八位，小数位不超过交易对价格精度', () {
    for (final price in ['0', '0.00', '338.30', '99999999.99', ' 1.20 ']) {
      expect(
        MSXSpotAssetCostRepository.isValidPrice(price, pricePrecision: 2),
        isTrue,
        reason: price,
      );
    }
    for (final price in [
      '100000000',
      '123456789.12',
      '000000001',
      '338.305',
      '1.230',
      '',
      '.',
      '.1',
      '1.',
      '-1',
      '1e2',
      'NaN',
      '1,23',
      '1.2.3',
    ]) {
      expect(
        MSXSpotAssetCostRepository.isValidPrice(price, pricePrecision: 2),
        isFalse,
        reason: price,
      );
    }
  });

  test('价格精度支持零位和高精度，不使用币种数量精度', () {
    expect(
        MSXSpotAssetCostRepository.isValidPrice('12345678', pricePrecision: 0),
        isTrue);
    expect(MSXSpotAssetCostRepository.isValidPrice('1.0', pricePrecision: 0),
        isFalse);
    expect(
        MSXSpotAssetCostRepository.isValidPrice('0.00000001',
            pricePrecision: 8),
        isTrue);
    expect(
        MSXSpotAssetCostRepository.isValidPrice('0.000000001',
            pricePrecision: 8),
        isFalse);
    expect(MSXSpotAssetCostRepository.isValidPrice('1', pricePrecision: null),
        isFalse);
    expect(MSXSpotAssetCostRepository.isValidPrice('1', pricePrecision: -1),
        isFalse);
  });

  // GLD 页面编辑 AAPL 时必须匹配 AAPL 配置，产品隔离由调用方的配置仓库保证。
  test('编辑非当前资产时使用该资产的 USDT 交易对精度', () {
    final precision = MSXSpotAssetCostRepository.pricePrecisionForAsset(
      currency: 'AAPL.M',
      currentMarket:
          MSXSpotMarketConfig(baseCurrency: 'gld.m', pricePrecision: 2),
      usdtMarket: MSXSpotMarketConfig(
        baseCurrency: 'aapl.m',
        quoteCurrency: 'usdt',
        pricePrecision: 3,
        baseCurrencyPrecision: 6,
      ),
    );
    expect(precision, 3);
    expect(
        MSXSpotAssetCostRepository.isValidPrice('338.305',
            pricePrecision: precision),
        isTrue);
    expect(
        MSXSpotAssetCostRepository.isValidPrice('338.3051',
            pricePrecision: precision),
        isFalse);
  });

  test('当前交易对属于被编辑资产时沿用该交易对价格精度', () {
    expect(
        MSXSpotAssetCostRepository.pricePrecisionForAsset(
          currency: 'btc',
          currentMarket: MSXSpotMarketConfig(
              baseCurrency: 'btc', quoteCurrency: 'usdc', pricePrecision: 2),
          usdtMarket: MSXSpotMarketConfig(
              baseCurrency: 'btc', quoteCurrency: 'usdt', pricePrecision: 3),
        ),
        2);
  });

  test('精度缺失或候选交易对不属于资产时不使用默认精度放行', () {
    for (final fallback in <MSXSpotMarketConfig?>[
      null,
      MSXSpotMarketConfig(
          baseCurrency: 'btc', quoteCurrency: 'usdt', pricePrecision: 8),
      MSXSpotMarketConfig(
          baseCurrency: 'aapl.m', quoteCurrency: 'btc', pricePrecision: 8),
      MSXSpotMarketConfig(baseCurrency: 'aapl.m', quoteCurrency: 'usdt'),
    ]) {
      expect(
          MSXSpotAssetCostRepository.pricePrecisionForAsset(
            currency: 'aapl.m',
            currentMarket:
                MSXSpotMarketConfig(baseCurrency: 'gld.m', pricePrecision: 2),
            usdtMarket: fallback,
          ),
          isNull);
    }
  });

  test('普通现货与 RWA 原始十进制成本提交不丢精度', () async {
    final calls = <Map<String, dynamic>>[];
    final repository = MSXSpotAssetCostRepository(post: (path, data) async {
      expect(path, MSXSpotAssetCostRepository.path);
      calls.add(data);
      return null;
    });
    await repository.save(
        currency: 'aapl.m', costPrice: '99999999.123', pricePrecision: 3);
    await repository.save(
        currency: 'btc', costPrice: ' 0.00000001 ', pricePrecision: 8);
    expect(calls, [
      {'currency': 'aapl.m', 'costPrice': '99999999.123'},
      {'currency': 'btc', 'costPrice': '0.00000001'},
    ]);
  });

  test('越过弹窗直接保存时仍拦截超位数或未知精度，不发请求', () async {
    var calls = 0;
    final repository =
        MSXSpotAssetCostRepository(post: (path, data) async => calls++);
    for (final input in <String, int?>{
      '123456789': 2,
      '338.305': 2,
      '1': null,
      '2': -1,
    }.entries) {
      await expectLater(
          repository.save(
            currency: 'aapl.m',
            costPrice: input.key,
            pricePrecision: input.value,
          ),
          throwsArgumentError);
    }
    expect(calls, 0);
  });
}
