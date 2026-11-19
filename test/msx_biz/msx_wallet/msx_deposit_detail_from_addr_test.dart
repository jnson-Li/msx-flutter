import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';

void main() {
  group('MSXWalletsBillDetailModel 充值详情转出地址', () {
    test('解析 fromAddr，并与本方充值地址 address 分开保存', () {
      final model = MSXWalletsBillDetailModel.fromJson({
        'type': 0,
        'address': '0xDepositAddress',
        'fromAddr': '0xFromAddress',
      });

      expect(model.fromAddr, '0xFromAddress');
      expect(model.address, '0xDepositAddress');
      // fromAddr 有值时优先使用，不展示本方充值地址。
      expect(model.depositFromDisplay, '0xFromAddress');
      expect(model.toJson()['fromAddr'], '0xFromAddress');
    });

    test('fromAddr 缺失或为空字符串时退回 address', () {
      final missing = MSXWalletsBillDetailModel.fromJson({
        'type': 0,
        'address': '0xDepositAddress',
      });
      final empty = MSXWalletsBillDetailModel.fromJson({
        'type': 0,
        'address': '0xDepositAddress',
        'fromAddr': '',
      });

      expect(missing.fromAddr, isNull);
      expect(missing.depositFromDisplay, '0xDepositAddress');
      expect(empty.depositFromDisplay, '0xDepositAddress');
    });

    test('fromAddr 与 address 都为空时展示为空字符串', () {
      final model = MSXWalletsBillDetailModel.fromJson({'type': 0});

      expect(model.depositFromDisplay, '');
    });

    test('用户内部转账 fromAddr 为空时退回 address 并保留国家码前缀', () {
      final model = MSXWalletsBillDetailModel.fromJson({
        'type': 1,
        'accountType': 1,
        'countryCode': '86',
        'address': '13900000000',
      });

      expect(model.depositFromDisplay, '+86 13900000000');
    });

    test('用户内部转账带国家码时展示 +国家码 前缀的收款账号', () {
      final model = MSXWalletsBillDetailModel.fromJson({
        'type': 1,
        'accountType': 1,
        'countryCode': '86',
        'fromAddr': '13800000000',
        'address': '0xDepositAddress',
      });

      expect(model.depositFromDisplay, '+86 13800000000');
    });

    test('用户内部转账无国家码时直接展示 fromAddr', () {
      final model = MSXWalletsBillDetailModel.fromJson({
        'type': 1,
        'accountType': 1,
        'countryCode': '',
        'fromAddr': '328424962186',
      });

      expect(model.depositFromDisplay, '328424962186');
    });
  });
}
