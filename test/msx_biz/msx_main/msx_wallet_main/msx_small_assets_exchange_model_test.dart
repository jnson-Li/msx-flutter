import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

void main() {
  // 验证接口到兑换选择列表的转换，金额始终保留接口字符串精度。
  group('小额资产兑换列表协议', () {
    test('解析额度、费率及多项余额，不截断大额和极小数量', () {
      final model = MSXSmallAssetToJuListModel.fromJson({
        'maxSwapLimit': 10,
        'feeRate': '0.000000000000000058',
        'balances': [
          {
            'currencyId': 1,
            'currency': 'btc',
            'availableAmount': '9007199254740993.123456789012345678',
            'convertJUAmount': '0.000000000000000001',
          },
          {'currencyId': 2, 'currency': 'eth'},
        ],
      });

      expect(model.maxSwapLimit, 10);
      expect(model.feeRate, '0.000000000000000058');
      expect(model.balances, hasLength(2));
      expect(model.balances!.first.toJson(), {
        'currencyId': 1,
        'currency': 'BTC',
        'availableAmount': '9007199254740993.123456789012345678',
        'convertJUAmount': '0.000000000000000001',
      });
      expect(model.balances!.last.availableAmount, '0');
      expect(model.balances!.last.convertJUAmount, '0');
      expect(model.toJson()['balances'],
          model.balances!.map((item) => item.toJson()).toList());
      expect(model.toJson()['maxSwapLimit'], 10);
    });

    test('缺失或 null 余额与空列表保持不同语义', () {
      for (final json in <Map<String, dynamic>>[
        {},
        {'balances': null}
      ]) {
        final model = MSXSmallAssetToJuListModel.fromJson(json);
        expect(model.maxSwapLimit, 0);
        expect(model.feeRate, '');
        expect(model.balances, isNull);
        expect(model.toJson()['balances'], isNull);
      }
      final empty = MSXSmallAssetToJuListModel.fromJson({'balances': []});
      expect(empty.balances, isEmpty);
      expect(empty.toJson()['balances'], isEmpty);
    });

    test('可选字段为 null 时使用空币名和零金额', () {
      final item = MSXSmallAssetToJuItemModel.fromJson({
        'currencyId': 3,
        'currency': null,
        'availableAmount': null,
        'convertJUAmount': null,
      });
      expect(item.toJson(), {
        'currencyId': 3,
        'currency': '',
        'availableAmount': '0',
        'convertJUAmount': '0',
      });
    });

    test('选择去重按币种 ID 判断，不受余额更新影响', () {
      final first = MSXSmallAssetToJuItemModel.fromJson({'currencyId': 1});
      final updated = MSXSmallAssetToJuItemModel.fromJson({
        'currencyId': 1,
        'availableAmount': '9',
      });
      final other = MSXSmallAssetToJuItemModel.fromJson({'currencyId': 2});
      expect(first, first);
      expect(first, updated);
      expect(first.hashCode, updated.hashCode);
      expect(first, isNot(other));
      expect(first, isNot('1'));
      expect({first, updated, other}, hasLength(2));
    });
  });

  // 历史记录使用该笔成交的原始金额和状态，不依赖当前余额。
  group('小额资产兑换记录协议', () {
    Map<String, dynamic> record() => {
          'currency': 'btc',
          'amount': '9007199254740993.00000001',
          'swapCurrency': 'ju',
          'swapAmount': '0.000000000000000001',
          'fee': '0.000000000000000058',
          'createTime': 1700000000123,
          'orderStatus': 3,
        };

    test('币名规范为大写，原始金额、费率和时间戳不变', () {
      final model = MSXSmallAssetToJuExchangeRecord.fromJson(record());
      expect(model.currency, 'BTC');
      expect(model.amount, '9007199254740993.00000001');
      expect(model.swapCurrency, 'JU');
      expect(model.swapAmount, '0.000000000000000001');
      expect(model.fee, '0.000000000000000058');
      expect(model.createTime, 1700000000123);
      expect(model.orderStatus, 3);
    });

    test('未配置币名时，兑换币种回退 JU', () {
      final json = record()
        ..remove('currency')
        ..remove('swapCurrency');
      final model = MSXSmallAssetToJuExchangeRecord.fromJson(json);
      expect(model.currency, '');
      expect(model.swapCurrency, 'JU');
    });
  });
}
