import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

void main() {
  test('RWA 现货和 RWA 合约可以双向直接划转，币种锁定 USDT', () {
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaSpotAccount,
        MSXFundingTransferRule.rwaContractAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaContractAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.fixedCurrency(
        MSXFundingTransferRule.rwaSpotAccount,
        MSXFundingTransferRule.rwaContractAccount,
      ),
      MSXFundingTransferRule.currency,
    );
    expect(
      MSXFundingTransferRule.fixedCurrency(
        MSXFundingTransferRule.rwaContractAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      MSXFundingTransferRule.currency,
    );
  });

  test('RWA 现货和 RWA 合约仍只和资金账户、彼此互转', () {
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaSpotAccount,
        MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.fundAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaContractAccount,
        MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.fundAccount,
        MSXFundingTransferRule.rwaContractAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaSpotAccount,
        MSXFundingTransferRule.usdtFuturesAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.usdtFuturesAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaContractAccount,
        MSXFundingTransferRule.usdtFuturesAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.usdtFuturesAccount,
        MSXFundingTransferRule.rwaContractAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.spotAccount,
        MSXFundingTransferRule.rwaContractAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.spotAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.rwaSpotAccount,
        MSXFundingTransferRule.rwaSpotAccount,
      ),
      isFalse,
    );
  });

  test('资金账户和币币现货、U 本位的原有方向保持不变', () {
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.fundAccount,
        MSXFundingTransferRule.spotAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.spotAccount,
        MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.fundAccount,
        MSXFundingTransferRule.usdtFuturesAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.usdtFuturesAccount,
        MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.isDirectionAllowed(
        MSXFundingTransferRule.spotAccount,
        MSXFundingTransferRule.usdtFuturesAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.fixedCurrency(
        MSXFundingTransferRule.spotAccount,
        MSXFundingTransferRule.usdtFuturesAccount,
      ),
      isNull,
    );
  });

  test('账户弹层只在资金账户或对侧 RWA 账户时展示 RWA 选项', () {
    expect(
      MSXFundingTransferRule.showsRwaSpotChoice(
        pickingFrom: false,
        from: MSXFundingTransferRule.rwaContractAccount,
        to: MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractChoice(
        pickingFrom: false,
        from: MSXFundingTransferRule.rwaSpotAccount,
        to: MSXFundingTransferRule.fundAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.showsRwaSpotChoice(
        pickingFrom: true,
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.rwaContractAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractChoice(
        pickingFrom: true,
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.rwaSpotAccount,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractChoice(
        pickingFrom: false,
        from: MSXFundingTransferRule.spotAccount,
        to: MSXFundingTransferRule.fundAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaSpotChoice(
        pickingFrom: false,
        from: MSXFundingTransferRule.usdtFuturesAccount,
        to: MSXFundingTransferRule.fundAccount,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaSpotChoice(
        pickingFrom: false,
        from: MSXFundingTransferRule.rwaSpotAccount,
        to: MSXFundingTransferRule.fundAccount,
      ),
      isFalse,
    );
  });

  test('划转涉及 RWA 合约且确认未开通时展示未开通提示', () {
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.rwaContractAccount,
        to: MSXFundingTransferRule.fundAccount,
        rwaContractOpened: false,
      ),
      isTrue,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.rwaContractAccount,
        rwaContractOpened: false,
      ),
      isTrue,
    );
  });

  test('RWA 合约已开通、开通状态未知或划转不涉及 RWA 合约时不展示提示', () {
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.rwaContractAccount,
        to: MSXFundingTransferRule.fundAccount,
        rwaContractOpened: true,
      ),
      isFalse,
    );
    // 查询中或查询失败时状态为 null，不能当成未开通
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.rwaContractAccount,
        rwaContractOpened: null,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.rwaSpotAccount,
        to: MSXFundingTransferRule.fundAccount,
        rwaContractOpened: false,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: MSXFundingTransferRule.spotAccount,
        to: MSXFundingTransferRule.usdtFuturesAccount,
        rwaContractOpened: false,
      ),
      isFalse,
    );
  });
}
