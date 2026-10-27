import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';

void main() {
  test('账户接口 data 为 null 时判定为未开通', () {
    final account = MSXRwaContractBalanceDisplay.tryParseAccount(null);
    expect(MSXRwaContractBalanceDisplay.isAccountOpened(account), isFalse);
  });

  test('账户接口 open 为 false 时判定为未开通', () {
    final account =
        MSXRwaContractBalanceDisplay.tryParseAccount({'open': false});
    expect(MSXRwaContractBalanceDisplay.isAccountOpened(account), isFalse);
  });

  test('账户接口 open 为 true 时判定为已开通', () {
    final account =
        MSXRwaContractBalanceDisplay.tryParseAccount({'open': true});
    expect(MSXRwaContractBalanceDisplay.isAccountOpened(account), isTrue);
  });

  test('账户接口结构异常时抛出，调用方按查询失败处理而不是未开通', () {
    expect(
      () => MSXRwaContractBalanceDisplay.tryParseAccount({'open': 'yes'}),
      throwsFormatException,
    );
    expect(
      () => MSXRwaContractBalanceDisplay.tryParseAccount('invalid'),
      throwsFormatException,
    );
  });
}
