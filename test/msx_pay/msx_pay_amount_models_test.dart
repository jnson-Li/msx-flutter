import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_limit_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_detail_model.dart';

// 所有金额使用十进制字符串；覆盖超出 double 有效位数的值及尾随零。
Map<String, dynamic> _assetJson() => {
      'currency': 'USDT',
      'currencyId': 11,
      'frozenAmount': '0.000000000000000001',
      'freeze': true,
      'lock': false,
      'copyTrade': 0,
      'trade': 1,
      'withdraw': null,
      'availableAmount': '9007199254740993.000000000000000001',
      'totalAmount': '9007199254740993.000000000000000002',
      'convertBtcAmount': '0.000000000000000058',
      'convertUsdtAmount': '1234.5600',
    };

void main() {
  group('支付余额数据', () {
    for (final amount in [
      '0',
      '1.2300',
      '0.000000000000000001',
      '9007199254740993.000000000000000001'
    ]) {
      test('可用余额 $amount 解析及序列化不丢精度', () {
        final json = {'currency': 'USDT', 'available': amount};
        final model = MSXPayBalanceModel.fromJson(json);
        expect(model.available, amount);
        expect(model.toJson(), json);
      });
    }

    test('缺失余额保留 null，本地估值不混入接口数据', () {
      final model = MSXPayBalanceModel.fromJson({})
        ..unit = 'USD'
        ..eqPrice = '1'
        ..convertLocalCurrency = '2.00'
        ..converCoin = 'BTC';
      expect(model.toJson(), {'available': null, 'currency': null});
    });

    test('总资产保留多个币种、限制状态及原始金额', () {
      final json = <String, dynamic>{
        'totalUsdtAmount': '9007199254740993.000000000000000002',
        'totalBtcAmount': '0.000000000000000058',
        'assets': [
          _assetJson(),
          {..._assetJson(), 'currency': 'BTC'}
        ],
      };
      final model = MSXFundAssets.fromJson(json);
      expect(model.assets, hasLength(2));
      expect(model.assets!.first.availableAmount,
          '9007199254740993.000000000000000001');
      expect(model.assets!.last.currency, 'BTC');
      expect(model.toJson(), json);
    });

    test('资产列表未返回与明确返回空列表保持区别', () {
      final missing = MSXFundAssets.fromJson({});
      expect(missing.assets, isNull);
      expect(missing.toJson().containsKey('assets'), isFalse);
      final empty = MSXFundAssets.fromJson({'assets': []});
      expect(empty.assets, isEmpty);
      expect(empty.toJson()['assets'], isEmpty);
    });

    test('总资产 copyWith 替换快照不改动原对象', () {
      final original = MSXFundAssets.fromJson({
        'totalUsdtAmount': '1.000000000000000001',
        'totalBtcAmount': '0.00000001',
        'assets': [_assetJson()],
      });
      final updated = original.copyWith(totalUsdtAmount: '0', assets: []);
      expect(updated.totalUsdtAmount, '0');
      expect(updated.totalBtcAmount, '0.00000001');
      expect(updated.assets, isEmpty);
      expect(original.totalUsdtAmount, '1.000000000000000001');
      expect(original.assets, hasLength(1));
      expect(original.copyWith().toJson(), original.toJson());
    });

    test('币种资产 copyWith 保留未更新字段且可写入零值和 false', () {
      final json = _assetJson();
      final original = MSXAssets.fromJson(json);
      final updated = original.copyWith(
        currency: 'BTC',
        currencyId: 0,
        frozenAmount: '0',
        freeze: false,
        lock: true,
        copyTrade: 1,
        trade: 0,
        withdraw: false,
        availableAmount: '0',
        totalAmount: '0',
        convertBtcAmount: '0',
        convertUsdtAmount: '0',
      );
      expect(updated.toJson(), {
        'currency': 'BTC',
        'currencyId': 0,
        'frozenAmount': '0',
        'freeze': false,
        'lock': true,
        'copyTrade': 1,
        'trade': 0,
        'withdraw': false,
        'availableAmount': '0',
        'totalAmount': '0',
        'convertBtcAmount': '0',
        'convertUsdtAmount': '0',
      });
      expect(original.toJson(), json);
      expect(original.copyWith().toJson(), json);
      final partial = original.copyWith(availableAmount: '1.2300');
      expect(partial.toJson(), {...json, 'availableAmount': '1.2300'});
    });
  });

  // 日、月、年额度必须各自取对应字段，不在解析阶段重算或舍入。
  group('支付限额', () {
    const amountKeys = [
      'dailyUseLimit',
      'dailyLimit',
      'remainingAmount',
      'monthlyUseLimit',
      'monthlyLimit',
      'monthRemainingAmount',
      'yearlyUseLimit',
      'yearlyLimit',
      'yearRemainingAmount',
    ];

    test('各周期已用、上限和剩余额度保留精确字符串', () {
      final json = <String, dynamic>{
        'userId': 7,
        'dailyUseLimit': '0.000000000000000001',
        'dailyLimit': '9007199254740993.000000000000000002',
        'remainingAmount': '9007199254740993.000000000000000001',
        'monthlyUseLimit': '1.2300',
        'monthlyLimit': '1000',
        'monthRemainingAmount': '998.7700',
        'yearlyUseLimit': '2.3400',
        'yearlyLimit': '10000',
        'yearRemainingAmount': '9997.6600',
      };
      final model = MSXPayPaymentLimitModel.fromJson(json);
      expect(model.dailyUseLimit, '0.000000000000000001');
      expect(model.monthRemainingAmount, '998.7700');
      expect(model.yearRemainingAmount, '9997.6600');
      expect(model.toJson(), json);
    });

    test('协议整数转换为字符串，零额度不会被当作缺失', () {
      final json = <String, dynamic>{'userId': 7};
      final expected = <String, dynamic>{'userId': 7};
      for (var i = 0; i < amountKeys.length; i++) {
        json[amountKeys[i]] = i;
        expected[amountKeys[i]] = '$i';
      }
      expect(MSXPayPaymentLimitModel.fromJson(json).toJson(), expected);
    });

    test('缺失及 null 额度保持未知，不伪造可用额度', () {
      final expected = <String, dynamic>{
        'userId': null,
        for (final key in amountKeys) key: null,
      };
      expect(MSXPayPaymentLimitModel.fromJson({}).toJson(), expected);
      expect(MSXPayPaymentLimitModel.fromJson(expected).toJson(), expected);
    });
  });

  group('支付订单金额详情', () {
    test('金额、手续费、汇率和收付方字段完整往返', () {
      final json = <String, dynamic>{
        'orderNo': 123,
        'txType': 2,
        'payerName': 'Fixture Payer',
        'payeeName': 'Fixture Payee',
        'amount': '9007199254740993.000000000000000001',
        'fiat': 'USD',
        'currency': 'USDT',
        'cryptoAmount': '0.000000000000000058',
        'crypto': 'USDT',
        'fee': '0.000000000000000001',
        'totalCost': '1.2300',
        'exchangeRate': '0.999999999999999999',
        'state': 'COMPLETED',
        'completeTime': 1700000001000,
        'createTime': 1700000000000,
      };
      expect(MSXPayPaymentOrderDetailModel.fromJson(json).toJson(), json);
    });

    test('整数金额可解析，缺失完成时间及状态保持未知', () {
      final model = MSXPayPaymentOrderDetailModel.fromJson({
        'amount': 0,
        'cryptoAmount': 1,
        'fee': 2,
        'totalCost': 3,
        'exchangeRate': 4,
      });
      expect(model.amount, '0');
      expect(model.cryptoAmount, '1');
      expect(model.fee, '2');
      expect(model.totalCost, '3');
      expect(model.exchangeRate, '4');
      expect(model.completeTime, isNull);
      expect(model.state, isNull);
    });

    test('空详情不把未知金额转换成零或字符串 null', () {
      final model = MSXPayPaymentOrderDetailModel.fromJson({});
      expect(model.amount, isNull);
      expect(model.cryptoAmount, isNull);
      expect(model.fee, isNull);
      expect(model.totalCost, isNull);
      expect(model.exchangeRate, isNull);
      expect(model.toJson().values, everyElement(isNull));
    });
  });
}
