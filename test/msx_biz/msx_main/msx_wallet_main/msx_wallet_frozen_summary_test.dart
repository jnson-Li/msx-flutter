import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_frozen_summary.dart';

void main() {
  group('MSXWalletFrozenSummary 费率文案', () {
    String percent(Object? rate) =>
        MSXWalletFrozenSummary.fromJson({'feeDiscountRate': rate})
            .feeDiscountPercentText;

    test('常见费率档位按整数百分比显示，与旧文案一致', () {
      expect(percent('0.58'), '58%');
      expect(percent('0.5'), '50%');
      expect(percent('0.8'), '80%');
      expect(percent('1'), '100%');
      expect(percent('0'), '0%');
    });

    test('接口把费率返回成数字时同样按原始小数计算', () {
      expect(percent(0.58), '58%');
      expect(percent(0.5), '50%');
      expect(percent(1), '100%');
      expect(percent(0), '0%');
    });

    test('0.145 乘 100 不再出现 14.499999999999998 这类浮点误差', () {
      // 精确结果 14.5，截断为 14%；旧实现 toStringAsFixed(0) 也得到 14%，这里锁定结果不变。
      expect(percent('0.145'), '14%');
      expect(percent('0.29'), '29%');
      expect(percent('0.57'), '57%');
    });

    test('超出整数百分比的小数部分按截断处理，不四舍五入', () {
      expect(percent('0.585'), '58%');
      expect(percent('0.5899'), '58%');
    });

    test('缺失、空串和非法值按 0% 处理', () {
      expect(percent(null), '0%');
      expect(percent(''), '0%');
      expect(percent('abc'), '0%');
      expect(MSXWalletFrozenSummary().feeDiscountPercentText, '0%');
    });
  });

  group('MSXWalletFrozenSummary 金额精度', () {
    test('字符串金额原样保留，不经过浮点', () {
      final summary = MSXWalletFrozenSummary.fromJson({
        'frozenAmount': '1234567890123456.123456789',
        'timeCycleUnlockAmount': '0.0000001',
      });
      expect(summary.frozenAmount, '1234567890123456.123456789');
      expect(summary.timeCycleUnlockAmount, '0.0000001');
    });

    test('JSON 已解析成 double 的极小值不会变成科学计数法', () {
      final summary = MSXWalletFrozenSummary.fromJson({
        'frozenAmount': 1e-7,
        'timeCycleUnlockAmount': 1e21,
      });
      expect(summary.frozenAmount, '0.0000001');
      expect(summary.timeCycleUnlockAmount, '1000000000000000000000');
      expect(summary.frozenAmount, isNot(contains('e')));
    });

    test('整数金额转为字符串，非法金额置空', () {
      final summary = MSXWalletFrozenSummary.fromJson({
        'frozenAmount': 12,
        'timeCycleUnlockAmount': 'not-a-number',
      });
      expect(summary.frozenAmount, '12');
      expect(summary.timeCycleUnlockAmount, isNull);
    });

    test('NaN 和无穷大不作为金额', () {
      final summary = MSXWalletFrozenSummary.fromJson({
        'frozenAmount': double.nan,
        'feeDiscountRate': double.infinity,
      });
      expect(summary.frozenAmount, isNull);
      expect(summary.feeDiscountRate, isNull);
    });
  });

  group('MSXWalletFrozenSummary 字段类型兼容', () {
    test('完整字段解析并可 toJson 往返', () {
      final json = <String, dynamic>{
        'currency': 'usdt',
        'frozenAmount': '100.50',
        'type': 2,
        'feeType': 'SPOT',
        'timeCycle': 30,
        'timeCycleUnlockAmount': '3.35',
        'feeDiscountRate': '0.58',
        'createdTime': 1700000000000,
        'expirationTime': 1710000000000,
      };
      final summary = MSXWalletFrozenSummary.fromJson(json);
      expect(summary.currency, 'usdt');
      expect(summary.type, 2);
      expect(summary.timeCycle, 30);
      expect(summary.createdTime, 1700000000000);
      expect(summary.toJson(), json);
    });

    test('后端把类型和时间戳返回成字符串时不抛类型异常', () {
      final summary = MSXWalletFrozenSummary.fromJson({
        'type': '1',
        'timeCycle': '7',
        'createdTime': '1700000000000',
        'expirationTime': 'bad',
      });
      expect(summary.type, 1);
      expect(summary.timeCycle, 7);
      expect(summary.createdTime, 1700000000000);
      expect(summary.expirationTime, isNull);
    });

    test('字段全部缺失时均为 null', () {
      final summary = MSXWalletFrozenSummary.fromJson({});
      expect(summary.currency, isNull);
      expect(summary.frozenAmount, isNull);
      expect(summary.type, isNull);
      expect(summary.createdTime, isNull);
    });
  });

  group('MSXWalletUnlockRecords', () {
    test('金额保持字符串并可往返', () {
      final json = <String, dynamic>{
        'createdTime': 1700000000000,
        'amount': '0.000000123456789',
      };
      final record = MSXWalletUnlockRecords.fromJson(json);
      expect(record.amount, '0.000000123456789');
      expect(record.toJson(), json);
    });

    test('double 金额不输出科学计数法，字符串时间戳可解析', () {
      final record = MSXWalletUnlockRecords.fromJson({
        'createdTime': '1700000000000',
        'amount': 1e-7,
      });
      expect(record.amount, '0.0000001');
      expect(record.createdTime, 1700000000000);
    });

    test('缺失字段为 null', () {
      final record = MSXWalletUnlockRecords.fromJson({});
      expect(record.amount, isNull);
      expect(record.createdTime, isNull);
    });
  });
}
