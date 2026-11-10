import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';

void main() {
  // 主链与币种关联配置必须同时允许；未知状态不得开放充提。
  for (final chain in <int?>[null, 0, 1]) {
    for (final relation in <int?>[null, 0, 1]) {
      test('充提权限组合 chain=$chain relation=$relation', () {
        final model = MSXWalletsChainInfoModel(
          depositStatus: chain,
          relationDepositStatus: relation,
          withdrawStatus: chain,
          relationWithdrawStatus: relation,
        );
        final enabled = chain == 1 && relation == 1;
        expect(model.canDeposit(), enabled);
        expect(model.canWithdraw(), enabled);
      });
    }
  }
  test('充值与提现状态相互独立，更新配置后即时生效', () {
    final model = MSXWalletsChainInfoModel.fromJson({
      'depositStatus': 1,
      'relationDepositStatus': 1,
      'withdrawStatus': 0,
      'relationWithdrawStatus': 1,
    });
    expect(model.canDeposit(), isTrue);
    expect(model.canWithdraw(), isFalse);
    model.depositStatus = 0;
    model.withdrawStatus = 1;
    expect(model.canDeposit(), isFalse);
    expect(model.canWithdraw(), isTrue);
  });
  test('链配置完整往返，最小充提金额不舍入且 memo 需求独立保存', () {
    final json = <String, dynamic>{
      'id': 1,
      'currencyId': 2,
      'chainId': 3,
      'currency': 'USDT',
      'chain': 'fixture-chain',
      'protocol': 'fixture-protocol',
      'weight': 4,
      'isNeedMemo': 1,
      'confirmations': 5,
      'depositMinAmount': '0.000000000000000001',
      'withdrawMinAmount': '9007199254740993.000000000000000001',
      'withdrawPrecision': 18,
      'depositStatus': 1,
      'withdrawStatus': 0,
      'relationDepositStatus': 0,
      'relationWithdrawStatus': 1,
      'contract': 'fixture-contract',
      'supportDepositSpeed': 1,
      'tradeLink': 'https://example.invalid/tx',
      'blockLink': 'https://example.invalid/block',
      'unlockConfirmations': 6,
      'expectCostTime': 60,
      'withdrawCloseReason': 'maintenance',
      'match': false,
      'needMemo': true,
      'relationId': 7,
    };
    final model = MSXWalletsChainInfoModel.fromJson(json);
    expect(model.depositMinAmount, json['depositMinAmount']);
    expect(model.withdrawMinAmount, json['withdrawMinAmount']);
    expect(model.match, isFalse);
    expect(model.needMemo, isTrue);
    expect(model.toJson(), json);
  });
  test('空链配置保持未知，客户端匹配标记不混入协议', () {
    final model = MSXWalletsChainInfoModel.fromJson({})..canMatch = false;
    expect(model.toJson().values, everyElement(isNull));
    expect(model.canDeposit(), isFalse);
    expect(model.canWithdraw(), isFalse);
  });
  test('未返回合约账户不会生成已开户或交易许可', () {
    final model = MSXWalletsFuturesAccountModel.fromJson(null);
    expect(model.open, isNull);
    expect(model.allowTrade, isNull);
    expect(model.allowTransfer, isNull);
    final closed = MSXWalletsFuturesAccountModel.fromJson({
      'accountId': 1,
      'userId': 2,
      'open': false,
      'allowTransfer': true,
      'allowTrade': false,
      'allowOpenPosition': false,
      'status': 0,
      'openTime': 'fixture-time',
    });
    expect(closed.open, isFalse);
    expect(closed.allowTransfer, isTrue);
    expect(closed.allowTrade, isFalse);
    expect(closed.allowOpenPosition, isFalse);
    expect(closed.accountId, 1);
    expect(closed.userId, 2);
    expect(closed.status, 0);
    expect(closed.openTime, 'fixture-time');
  });
  test('地址和提示模型保留 memo 与禁用提示选项', () {
    final address = MSXWalletsCoinAddressModel.fromJson({
      'address': 'fixture-address',
      'memo': '000123',
      'domainAddress': 'fixture.invalid',
    });
    expect(address.address, 'fixture-address');
    expect(address.memo, '000123');
    expect(address.domainAddress, 'fixture.invalid');
    final tips = MSXWalletsCoinTipsModel.fromJson({
      'id': 1,
      'content': 'Fixture content',
      'title': 'Fixture title',
      'enableNoTipsOption': false,
    });
    expect(tips.id, 1);
    expect(tips.title, 'Fixture title');
    expect(tips.content, 'Fixture content');
    expect(tips.enableNoTipsOption, isFalse);
  });
}
