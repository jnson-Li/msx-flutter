import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_deposit_model.dart';

void main() {
  group('MSXWalletsDepositConfig', () {
    test('完整字段解析并原样序列化', () {
      final json = <String, dynamic>{
        'transferToAccount': 'FUTURES',
        'depositSwitchLimit': true,
        'withdrawSwitchLimit': false,
        'maxDepositAddrNum': 5,
      };

      final config = MSXWalletsDepositConfig.fromJson(json);

      expect(config.transferToAccount, 'FUTURES');
      expect(config.depositSwitchLimit, isTrue);
      // false 与缺失是不同含义，不能被当成未设置。
      expect(config.withdrawSwitchLimit, isFalse);
      expect(config.maxDepositAddrNum, 5);
      expect(config.toJson(), json);
    });

    test('空 JSON 各字段保持 null，不生成默认值', () {
      final config = MSXWalletsDepositConfig.fromJson({});

      expect(config.transferToAccount, isNull);
      expect(config.depositSwitchLimit, isNull);
      expect(config.withdrawSwitchLimit, isNull);
      expect(config.maxDepositAddrNum, isNull);
      expect(config.toJson().values, everyElement(isNull));
    });

    test('只返回部分字段时其余字段保持未知', () {
      final config = MSXWalletsDepositConfig.fromJson({
        'transferToAccount': 'SPOT',
      });

      expect(config.transferToAccount, 'SPOT');
      expect(config.maxDepositAddrNum, isNull);
      expect(config.depositSwitchLimit, isNull);
    });
  });

  group('MSXWalletsMoreAddressModel', () {
    test('完整字段解析并原样序列化，memo 前导零不丢', () {
      final json = <String, dynamic>{
        'id': 'a1',
        'userId': 100,
        'accountId': 200,
        'chainId': 3,
        'chain': 'TRC20',
        'address': 'fixture-address',
        'memo': '000123',
        'isDefault': true,
        'remark': '备注',
        'createdTimes': 1700000000000,
      };

      final model = MSXWalletsMoreAddressModel.fromJson(json);

      expect(model.id, 'a1');
      expect(model.chain, 'TRC20');
      expect(model.address, 'fixture-address');
      expect(model.memo, '000123');
      expect(model.isDefault, isTrue);
      expect(model.remark, '备注');
      expect(model.createdTimes, 1700000000000);
      expect(model.toJson(), json);
    });

    test('isDefault 为 false 与缺失保持区分', () {
      final notDefault = MSXWalletsMoreAddressModel.fromJson({
        'isDefault': false,
      });
      final missing = MSXWalletsMoreAddressModel.fromJson({});

      expect(notDefault.isDefault, isFalse);
      expect(missing.isDefault, isNull);
    });

    test('空 JSON 各字段保持 null', () {
      final model = MSXWalletsMoreAddressModel.fromJson({});

      expect(model.toJson().values, everyElement(isNull));
    });
  });
}
