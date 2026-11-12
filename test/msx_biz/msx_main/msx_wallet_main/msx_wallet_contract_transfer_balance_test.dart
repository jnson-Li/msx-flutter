import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';

void main() {
  group('合约资产 transferBalance 解析与可转数量', () {
    test('fromJson 能读取 transferBalance，toJson 原样带出', () {
      final model = MSXWalletContractModel.fromJson({
        'coin': 'usdt',
        'amount': '100',
        'transferBalance': '80.5',
      });
      expect(model.transferBalance, '80.5');
      expect(model.toJson()['transferBalance'], '80.5');
    });

    test('优先取 transferBalance，与 amount 不同时以 transferBalance 为准', () {
      final model =
          MSXWalletContractModel(amount: '100', transferBalance: '80.5');
      expect(model.transferableAmount, '80.5');
    });

    test('transferBalance 为 0 时按 0，不被 amount 覆盖', () {
      final model = MSXWalletContractModel(amount: '100', transferBalance: '0');
      expect(model.transferableAmount, '0');
    });

    test('transferBalance 缺失或为空白时退回 amount，兼容老版本后端', () {
      expect(
        MSXWalletContractModel(amount: '100').transferableAmount,
        '100',
      );
      expect(
        MSXWalletContractModel(amount: '100', transferBalance: '')
            .transferableAmount,
        '100',
      );
      expect(
        MSXWalletContractModel(amount: '100', transferBalance: '  ')
            .transferableAmount,
        '100',
      );
    });

    test('两个字段都缺失时返回 null，由页面按 0 处理', () {
      expect(MSXWalletContractModel().transferableAmount, isNull);
    });

    test('保留后端原始精度，不做浮点转换', () {
      final model = MSXWalletContractModel(
        amount: '1',
        transferBalance: '2766.83000000',
      );
      expect(model.transferableAmount, '2766.83000000');
    });
  });
}
