import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_contract_type.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  // 三种业务模型必须一致识别交割类型，防止修复交易页后持仓或行情仍然误判。
  for (final type in [
    'CURRENT_WEEK',
    'NEXT_WEEK',
    'CURRENT_MONTH',
    'NEXT_MONTH',
    'CURRENT_QUARTER',
    'NEXT_QUARTER',
    'RWA',
    'PERPETUAL',
    'PREDICT',
    '',
    'UNKNOWN',
  ]) {
    test('$type 在交易对、持仓和行情中使用一致的交割分类', () {
      final expected = type.startsWith('CURRENT_') || type.startsWith('NEXT_');
      final symbol = MSXFuturesSymbolModel.fromMap({'contractType': type});
      final position = MSXFuturesPositionModel.fromMap({'contractType': type});
      final quote = MSXFuturesQuotaListBean(
        contractType: type,
        deliveryDate: 0,
        labels: [],
      );

      expect(isFuturesDeliveryContractType(type), expected);
      expect(symbol.isDelivery, expected);
      expect(position.isDelivery, expected);
      expect(quote.isDelivery, expected);
    });
  }

  test('缺失类型不能默认为交割合约', () {
    expect(isFuturesDeliveryContractType(null), isFalse);
    expect(MSXFuturesSymbolModel.fromMap({}).isDelivery, isFalse);
    expect(MSXFuturesPositionModel.fromMap({}).isDelivery, isFalse);
    expect(MSXFuturesQuotaListBean(deliveryDate: 0, labels: []).isDelivery,
        isFalse);
  });

  test('RWA 即使包含过期交割时间也不属于交割合约', () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'contractType': 'RWA',
      'symbol': 'aapl_usdt',
      'deliveryDate': DateTime.utc(2020).millisecondsSinceEpoch,
    });

    expect(symbol.deliveryDate, greaterThan(0));
    expect(symbol.isDelivery, isFalse);
    expect(symbol.isPerpetual, isFalse);
    expect(symbol.isPredict, isFalse);
  });
}
