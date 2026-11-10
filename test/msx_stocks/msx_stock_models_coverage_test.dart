import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';

void main() {
  // 不用浮点运算生成金额夹具，防止解析与序列化过程丢失股票资产精度。
  test('股票资产及资产总览完整往返', () {
    final asset = <String, dynamic>{
      'currency': 'AAPL',
      'currencyId': 7,
      'frozenAmount': '0.000000000000000001',
      'availableAmount': '9007199254740993.000000000000000001',
      'totalAmount': '9007199254740993.000000000000000002',
      'convertBtcAmount': '0.00000001',
      'convertUsdtAmount': '1.2300',
      'freeze': '0',
      'trade': '1',
      'marketValue': '350.0001',
      'costPrice': '300.0001',
      'profitLossAmount': '-0.0001',
      'profitLossRatio': '-0.00000001',
      'market': 'US',
      'isQuote': 0,
      'isStake': 1,
      'stakeFrozenNum': '0.0001',
      'transferAmount': '0.0002',
    };
    final json = <String, dynamic>{
      'totalUsdtAmount': '9007199254740993.000000000000000002',
      'totalBtcAmount': '0.00000001',
      'assets': [asset],
    };
    final model = MSXWalletStockViewModel.fromJson(json);
    expect(model.assets!.single.availableAmount, asset['availableAmount']);
    expect(model.assets!.single.market, 'US');
    expect(model.toJson(), json);
    expect(MSXStockAsset.fromJson(asset).toJson(), asset);
  });
  test('未返回资产和空资产列表保持区分', () {
    expect(MSXStockAsset.fromJson({}).toJson().values, everyElement(isNull));
    expect(MSXWalletStockViewModel.fromJson({}).assets, isNull);
    expect(MSXWalletStockViewModel.fromJson({'assets': []}).toJson()['assets'],
        isEmpty);
  });
  for (final enabled in [false, true]) {
    for (final member in <int?>[null, 0, 1]) {
      test('股票白名单限制 enabled=$enabled member=$member', () {
        final model = MSXStockTransferLimit.fromJson({
          'whiteEnabled': enabled,
          'isWhite': member,
          'transferEnabled': false,
          'transferOutEnabled': true,
          'currencies': ['USDT', 'HKD'],
          'maxPrecision': 8,
        });
        expect(model.isNonWhiteListUsers, enabled && member == 0);
        expect(model.transferEnabled, isFalse);
        expect(model.transferOutEnabled, isTrue);
        expect(model.currencies, ['USDT', 'HKD']);
        expect(model.maxPrecision, 8);
      });
    }
  }
  test('股票行情缩写字段各自映射，不混淆昨收和最新价', () {
    final ticker = MSXStocksTicker24h.fromJson({
      's': 'AAPL',
      'cr': '-0.0058',
      'o': '300.01',
      'l': '290.02',
      'h': '350.03',
      'lp': '340.04',
      'pc': '341.05',
      'q': '1000.001',
      'v': '340040.0001',
    });
    expect([
      ticker.symbol,
      ticker.changeRate,
      ticker.open,
      ticker.low,
      ticker.high,
      ticker.close,
      ticker.lastClose,
      ticker.quantity,
      ticker.volume
    ], [
      'AAPL',
      '-0.0058',
      '300.01',
      '290.02',
      '350.03',
      '340.04',
      '341.05',
      '1000.001',
      '340040.0001'
    ]);
  });
  test('交易状态保留手数、价差表及平台下单参数', () {
    final state = MSXStockStateModel.fromJson({
      'market': 'HK',
      'symbol': 'fixture',
      'lotSize': 100,
      'platform': 'fixture',
      'tickSize': '0.001',
      'equityStatus': 6,
      'securityStatus': 8,
      'spreadTableCode': '04',
    });
    expect([
      state.market,
      state.symbol,
      state.lotSize,
      state.platform,
      state.tickSize,
      state.equityStatus,
      state.securityStatus,
      state.spreadTableCode
    ], [
      'HK',
      'fixture',
      100,
      'fixture',
      '0.001',
      6,
      8,
      '04'
    ]);
  });
  test('板块兼容整数 ID 及本地存储往返', () {
    expect(MSXPlateConfig.fromJson({'id': 7, 'plate': 'US'}).toMap(),
        {'id': '7', 'plate': 'US'});
    expect(MSXPlateConfig.fromMap({'id': '8', 'plate': 'HK'}).toMap(),
        {'id': '8', 'plate': 'HK'});
  });
  test('换汇配置和多语言说明分别保留', () {
    final config = MSXStockConvertModel.fromJson({
      'currencies': ['USD', 'HKD'],
      'convert': <String, dynamic>{'HKD': '7.80000001'},
      'maxPrecision': 8,
      'slippage': '0.0058',
    });
    expect(config.currencies, ['USD', 'HKD']);
    expect(config.convert, {'HKD': '7.80000001'});
    expect(config.maxPrecision, 8);
    expect(config.slippage, '0.0058');
    final props = MSXStockAllProperty.fromJson({
      'securitiesDownload': {'zh-CN': '简体', 'zh-HK': '繁體', 'en': 'English'},
      'copywritingTransfer': {'en': 'Transfer'},
      'copywritingAsset': {'en': 'Asset'},
    });
    expect(props.securitiesDownload!.zhCN, '简体');
    expect(props.securitiesDownload!.zhHK, '繁體');
    expect(props.securitiesDownload!.en, 'English');
    expect(props.copywritingTransfer!.en, 'Transfer');
    expect(props.copywritingAsset!.en, 'Asset');
    expect(MSXStockAllProperty.fromJson({}).securitiesDownload, isNull);
  });
}
