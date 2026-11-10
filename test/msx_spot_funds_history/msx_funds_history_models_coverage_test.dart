import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';

void main() {
  // 流水使用合成 ID 与地址；金额保持字符串，分页标记不能被空列表覆盖。
  test('充值记录保留精确金额、确认数、链与交易链接', () {
    final item = <String, dynamic>{
      'id': 'fixture-deposit',
      'type': 0,
      'currency': 'USDT',
      'chain': 'fixture-chain',
      'address': 'fixture-address',
      'blockLink': 'block',
      'completeBlockLink': 'full-block',
      'transactionId': 'fixture-tx',
      'tradeLink': 'trade',
      'completeTradeLink': 'full-trade',
      'memo': '000123',
      'status': 1,
      'amount': '9007199254740993.000000000000000001',
      'confirmations': 3,
      'maxConfirmations': 12,
      'createdTimes': 1700000000000,
      'confirmTimes': 1700000001000,
      'updatedTimes': 1700000002000,
    };
    final json = <String, dynamic>{
      'items': [item],
      'totalCount': 1,
      'pageCount': 1
    };
    final model = MSXDepositHistoryModel.fromJson(json);
    expect(model.items!.single.amount, item['amount']);
    expect(model.items!.single.memo, '000123');
    expect(model.toJson(), json);
  });
  test('提现记录保留币种链 ID、金额及完成时间', () {
    final item = <String, dynamic>{
      'id': 'fixture-withdraw',
      'address': 'fixture-address',
      'amount': '0.000000000000000001',
      'blockUrl': 'block',
      'chain': 'fixture-chain',
      'chainId': 1,
      'confirmTimes': 1700000001000,
      'updatedTimes': 1700000002000,
      'confirmations': 12,
      'createdTimes': 1700000000000,
      'currency': 'USDT',
      'currencyId': 2,
      'memo': '000123',
      'status': 1,
      'transactionId': 'fixture-tx',
      'type': 0,
    };
    final json = <String, dynamic>{
      'items': [item],
      'totalCount': 1,
      'pageCount': 1
    };
    final model = MSXWithdrawHistoryModel.fromJson(json);
    expect(model.items!.single.amount, '0.000000000000000001');
    expect(model.items!.single.currencyId, 2);
    expect(model.toJson(), json);
  });
  test('划转流水保留双向账户及 RWA 业务类型', () {
    final item = <String, dynamic>{
      'id': 'fixture-transfer',
      'bizId': 'fixture-business',
      'userId': 'fixture-user',
      'accountId': 'fixture-from',
      'toAccountId': 'fixture-to',
      'billType': 1,
      'bizType': 'RWA_SPOT',
      'toBizType': 'FUTURES_RWA_U',
      'currencyId': 2,
      'currency': 'USDT',
      'amount': '1.2300',
      'symbol': null,
      'state': 1,
      'updatedTime': 1700000001000,
      'createdTime': 1700000000000,
    };
    final json = <String, dynamic>{
      'items': [item],
      'hasPrev': false,
      'hasNext': true
    };
    final model = MSXTransferHistoryModel.fromJson(json);
    expect(model.items!.single.bizType, 'RWA_SPOT');
    expect(model.items!.single.toBizType, 'FUTURES_RWA_U');
    expect(model.toJson(), json);
  });
  test('账单保留负变动与变动后余额，不将借贷方向混同', () {
    final item = <String, dynamic>{
      'id': 'fixture-bill',
      'currency': 'USDT',
      'amount': '-0.000000000000000001',
      'afterAmount': '9007199254740993.000000000000000001',
      'from': 'FUND',
      'to': 'SPOT',
      'side': 'OUT',
      'type': 'TRANSFER',
      'remark': 'Fixture remark',
      'timestamp': 1700000000000,
      'bizId': 'fixture-business',
    };
    final json = <String, dynamic>{
      'items': [item],
      'hasPrev': true,
      'hasNext': false
    };
    final model = MSXBillsHistoryModel.fromJson(json);
    expect(model.items!.single.amount, '-0.000000000000000001');
    expect(model.items!.single.afterAmount, item['afterAmount']);
    expect(model.toJson(), json);
  });
  test('兑换流水分别保留转出、到账、手续费及费率原文', () {
    final item = <String, dynamic>{
      'createTime': 'fixture-time',
      'fromAmount': '1.2300',
      'toAmount': '0.000000000000000001',
      'id': 'fixture-exchange',
      'fromCoinName': 'USDT',
      'userId': 7,
      'feeRate': '0.00000058',
      'toFee': '0.000000000000000002',
      'fromCoinId': 2,
      'createTimes': 1700000000000,
    };
    final json = <String, dynamic>{
      'items': [item],
      'totalCount': 1,
      'pageCount': 1
    };
    final model = MSXExchangeJCHistoryModel.fromJson(json);
    expect(model.items!.single.feeRate, '0.00000058');
    expect(model.toJson(), json);
  });
  test('理财流水兼容整数记录 ID 和字符串产品 ID', () {
    final item = <String, dynamic>{
      'id': 7,
      'currency': 'USDT',
      'time': 1700000000000,
      'amount': '1.2300',
      'financeOrderType': 'SUBSCRIBE',
      'productType': 'FLEXIBLE',
      'productId': '8',
      'remark': 'Fixture',
      'type': 'IN',
    };
    final model = MSXFinanceHistoryModel.fromJson({
      'items': [item],
      'hasNext': false,
      'hasPrev': false
    });
    expect(model.items!.single.id, '7');
    expect(model.items!.single.productId, 8);
    expect(model.items!.single.toJson(), {...item, 'id': '7', 'productId': 8});
    expect(model.toJson()['hasNext'], isFalse);
  });
  test('空分页与缺失分页保持区分，未返回总数不能被伪造', () {
    final pagers = <Map<String, dynamic> Function(Map<String, dynamic>)>[
      (json) => MSXDepositHistoryModel.fromJson(json).toJson(),
      (json) => MSXWithdrawHistoryModel.fromJson(json).toJson(),
      (json) => MSXTransferHistoryModel.fromJson(json).toJson(),
      (json) => MSXBillsHistoryModel.fromJson(json).toJson(),
      (json) => MSXExchangeJCHistoryModel.fromJson(json).toJson(),
      (json) => MSXFinanceHistoryModel.fromJson(json).toJson(),
    ];
    for (final parse in pagers) {
      final missing = parse({});
      expect(missing.containsKey('items'), isFalse);
      expect(missing.values, everyElement(isNull));
      expect(parse({'items': []})['items'], isEmpty);
    }
  });
  test('空明细不伪造金额、账户及状态', () {
    final items = [
      MSXDepositHistoryListItem.fromJson({}).toJson(),
      MSXWithdrawHistoryListItem.fromJson({}).toJson(),
      MSXTransferHistoryListItem.fromJson({}).toJson(),
      MSXBillsHistoryListItem.fromJson({}).toJson(),
      MSXExchangeJCHistoryListItem.fromJson({}).toJson(),
    ];
    for (final item in items) {
      expect(item.values, everyElement(isNull));
    }
  });
}
