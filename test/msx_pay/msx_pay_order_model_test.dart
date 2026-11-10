import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';

// 订单详情刷新会原地更新模型；夹具保留所有字段，防止只刷新状态却遗留旧数据。
Map<String, dynamic> _orderJson() => {
      'orderId': 'fixture-order',
      'txId': 'fixture-transaction',
      'bizId': 'fixture-business',
      'status': 'PENDING',
      'crypto': 'USDT',
      'cryptoAmount': '9007199254740993.000000000000000001',
      'fiat': 'KRW',
      'fiatAmount': '123456789012345678.90',
      'usdAmount': '12.3400',
      'fee': '0.000000000000000058',
      'createTime': 1700000000000,
      'completeTime': 1700000005000,
      'expireTime': 1700000015999,
      'systemTime': 1700000010000,
      'channel': 'fixture-channel',
      'channelCode': 'fixture-code',
      'paymentMethod': 'bank',
      'fiatRate': '0.999999999999999999',
      'cryptoRate': '1.000000000000000001',
      'cryptoFiatRate': '1234.567890123456789',
      'tradeType': 'buy',
      'payMethod': {
        'type': 'bank',
        'typeName': 'Fixture bank',
        'account': 'fixture-account',
        'name': 'Fixture Bank A',
        'bankAccount': 'fixture-bank-account',
      },
      'receiptStatus': 1,
      'receiptMethod': {
        'type': 'wallet',
        'typeName': 'Fixture wallet',
        'account': 'fixture-recipient',
        'name': 'Fixture Wallet',
        'bankAccount': null,
      },
      'realFiatAmount': '123456789012345678.89',
      'txType': 2,
      'paymentUrl': 'https://example.invalid/pay',
    };

// 独立读取业务字段，避免用模型的序列化方法掩盖解析或更新时遗漏的字段。
Map<String, dynamic> _fields(MSXPayOrderModel order) => {
      'orderId': order.orderId,
      'txId': order.txId,
      'bizId': order.bizId,
      'status': order.status,
      'crypto': order.crypto,
      'cryptoAmount': order.cryptoAmount,
      'fiat': order.fiat,
      'fiatAmount': order.fiatAmount,
      'usdAmount': order.usdAmount,
      'fee': order.fee,
      'createTime': order.createTime,
      'completeTime': order.completeTime,
      'expireTime': order.expireTime,
      'systemTime': order.systemTime,
      'channel': order.channel,
      'channelCode': order.channelCode,
      'paymentMethod': order.paymentMethod,
      'fiatRate': order.fiatRate,
      'cryptoRate': order.cryptoRate,
      'cryptoFiatRate': order.cryptoFiatRate,
      'tradeType': order.tradeType,
      'payMethod': order.payMethod?.toJson(),
      'receiptStatus': order.receiptStatus,
      'receiptMethod': order.receiptMethod?.toJson(),
      'realFiatAmount': order.realFiatAmount,
      'txType': order.txType,
      'paymentUrl': order.paymentUrl,
    };

void main() {
  group('支付订单状态', () {
    const statuses = {
      'PENDING': MSXPayOrderStatus.pending,
      'REVIEW': MSXPayOrderStatus.review,
      'TRANSFER': MSXPayOrderStatus.transfer,
      'COMPLETED': MSXPayOrderStatus.completed,
      'CANCELED': MSXPayOrderStatus.canceled,
      'FAILED': MSXPayOrderStatus.failed,
      'EXPIRE': MSXPayOrderStatus.expire,
    };
    for (final entry in statuses.entries) {
      test('${entry.key} 支持大小写和前后空白', () {
        expect(MSXPayOrderStatus.fromString(entry.key), entry.value);
        expect(MSXPayOrderStatus.fromString(' \t${entry.key.toLowerCase()}\n'),
            entry.value);
        expect(entry.value.value, entry.key);
      });
    }
    test('未知、缺失和空状态不能误判为成功', () {
      for (final value in [null, '', '  ', 'SUCCESS', 'COM PLETED']) {
        expect(MSXPayOrderStatus.fromString(value), isNull, reason: '$value');
      }
    });
  });

  group('订单详情解析和刷新', () {
    test('金额、汇率、时间和嵌套支付方式完整解析', () {
      final json = _orderJson();
      final order = MSXPayOrderModel.fromJson(json);
      expect(_fields(order), json);
      expect(order.countDown, 5);
    });

    test('省略收款方式和可选字段时保留未知值', () {
      final order = MSXPayOrderModel.fromJson({
        'payMethod': <String, dynamic>{},
      });
      expect(order.orderId, isNull);
      expect(order.status, isNull);
      expect(order.cryptoAmount, isNull);
      expect(order.receiptMethod, isNull);
      expect(order.payMethod, isNotNull);
      expect(order.payMethod!.account, isNull);
      expect(order.countDown, 0);
    });

    test('刷新完成订单时更新所有业务字段并保留新金额精度', () {
      final order = MSXPayOrderModel(orderId: 'old-order', status: 'PENDING');
      final reference = order;
      final json = _orderJson()..['status'] = 'COMPLETED';
      final incoming = MSXPayOrderModel.fromJson(json);
      order.updateFrom(incoming);
      expect(order, same(reference));
      expect(order, isNot(same(incoming)));
      expect(_fields(order), json);
    });

    test('新快照缺失字段时清除旧收款信息、链接和实付款金额', () {
      final order = MSXPayOrderModel.fromJson(_orderJson());
      order.updateFrom(MSXPayOrderModel(status: 'CANCELED'));
      final expected = <String, dynamic>{
        for (final key in _orderJson().keys) key: null
      }..['status'] = 'CANCELED';
      expect(_fields(order), expected);
      expect(order.countDown, 0);
    });
  });

  // 倒计时使用服务端时间差，按整秒截断且到期后不得出现负数。
  group('订单剩余时间', () {
    // 每组依次为到期时间、服务端时间和预期剩余秒数。
    const cases = {
      '整秒': [10000, 4000, 6],
      '不足一秒': [4999, 4000, 0],
      '带毫秒余数': [9999, 4000, 5],
      '到期时刻': [4000, 4000, 0],
      '已经过期': [3000, 4000, 0],
    };
    for (final item in cases.entries) {
      test(item.key, () {
        expect(
            MSXPayOrderModel(
                    expireTime: item.value[0], systemTime: item.value[1])
                .countDown,
            item.value[2]);
      });
    }
    test('缺失到期时间不产生有效倒计时', () {
      expect(MSXPayOrderModel(systemTime: 1700000000000).countDown, 0);
      expect(MSXPayOrderModel().countDown, 0);
    });
  });

  test('支付方式序列化保留字段，未提供银行卡信息保持 null', () {
    final json = _orderJson()['payMethod'] as Map<String, dynamic>;
    expect(MSXPayMethod.fromJson(json).toJson(), json);
    expect(MSXPayMethod.fromJson({}).toJson(), {
      'type': null,
      'typeName': null,
      'account': null,
      'name': null,
      'bankAccount': null,
    });
  });
}
