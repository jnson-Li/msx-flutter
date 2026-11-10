import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_check_status.dart';

void main() {
  // 买卖订单金额、数量和费用保持后端原文，不用展示值覆盖下单数据。
  for (final direction in [1, 2]) {
    test('链上订单方向 $direction 保留精确数量与费用', () {
      final json = <String, dynamic>{
        'id': 'fixture-order',
        'userId': 'fixture-user',
        'userHash': 'fixture-wallet',
        'userBrowserUrl': 'https://example.invalid/user',
        'chain': 'solana',
        'chainIconUrl': 'chain.png',
        'direction': direction,
        'baseSymbol': 'TOKEN',
        'baseSymbolIcon': 'token.png',
        'baseAddress': 'fixture-token',
        'quotaSymbol': 'SOL',
        'quotaAddress': 'fixture-quote',
        'orderAmount': '9007199254740993.000000000000000001',
        'tokenQuantity': '0.000000000000000001',
        'value': '1.2300',
        'valueInUsd': '2.3400',
        'orderType': 2,
        'orderStatus': 1,
        'orderTime': 'fixture-time',
        'tradingFee': '0.000000000000000058',
        'price': '0.999999999999999999',
        'txHash': 'fixture-tx',
        'txBrowserUrl': 'https://example.invalid/tx',
      };
      final model = MSXOnChainOrderModel.fromJson(
          {...json, 'orderTimestamp': 1700000000000});
      expect(model.orderAmount, json['orderAmount']);
      expect(model.tokenQuantity, json['tokenQuantity']);
      expect(model.tradingFee, json['tradingFee']);
      expect(model.orderTimestamp, 1700000000000);
      expect(model.toJson(), json);
    });
  }
  test('分页总数兼容字符串，缺失列表和空列表保持区分', () {
    final response = MSXOnChainOrderResponse.fromJson({
      'total': '2',
      'items': [
        <String, dynamic>{'id': 1, 'userId': 2},
        <String, dynamic>{'id': 3, 'orderStatus': 5},
      ],
    });
    expect(response.total, 2);
    expect(response.items!.map((e) => e.id), ['1', '3']);
    expect(response.items!.first.userId, '2');
    expect(response.items!.last.orderStatus, 5);
    expect(MSXOnChainOrderResponse.fromJson({}).items, isNull);
    expect(MSXOnChainOrderResponse.fromJson({'items': []}).items, isEmpty);
    expect(MSXOnChainOrderModel.fromJson({}).toJson().values,
        everyElement(isNull));
  });
  test('链上资产保留原始和格式化余额，冻结金额独立往返', () {
    final spot = <String, dynamic>{
      'symbol': 'SOL',
      'name': 'Fixture',
      'totalAmount': '9007199254740993.000000000000000001',
      'balance': '1.2300',
      'frozenAmount': '0.000000000000000001',
      'imageUrl': 'sol.png',
    };
    expect(MSXSpotAssetModel.fromJson(spot).toJson(), spot);
    final chain = <String, dynamic>{
      'symbol': 'TOKEN',
      'name': 'Fixture',
      'address': 'fixture-token',
      'chainName': 'solana',
      'amount': '9007199254740993.000000000000000001',
      'valueInUsd': '1.2300',
      'balance': '0.000000000000000001',
      'formattedBalance': '0.00',
      'balanceCount': '0.000000000000000001',
      'costPrice': '0.999999999999999999',
      'currentPrice': '1.000000000000000001',
      'profitLossInUsd': '-0.000000000000000001',
      'imageUrl': 'token.png',
      'chainIconUrl': 'chain.png',
      'isDeleted': true,
    };
    final model = MSXOnChainAssetModel.fromJson(chain);
    expect(model.balance, '0.000000000000000001');
    expect(model.formattedBalance, '0.00');
    expect(model.toJson(), chain);
    expect(
        MSXSpotAssetModel.fromJson({}).toJson().values, everyElement(isNull));
  });
  test('事件交易缺失权限默认关闭，错误码和冷静期完整往返', () {
    final missing = MSXEventCheckStatusModel.fromJson({});
    expect([
      missing.opened,
      missing.visible,
      missing.tradable,
      missing.cooldownActive
    ], everyElement(isFalse));
    expect(missing.cooldownExpireTime, 0);
    final json = <String, dynamic>{
      'opened': true,
      'visible': true,
      'tradable': false,
      'cooldownActive': true,
      'cooldownExpireTime': 1700000000000,
      'reasonCode': 'COOLDOWN',
      'tip': 'Fixture tip',
    };
    expect(MSXEventCheckStatusModel.fromJson(json).toJson(), json);
  });
}
