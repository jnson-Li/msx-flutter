import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

void main() {
  const fund = MSXFundingTransferRule.fundAccount;
  const spot = MSXFundingTransferRule.spotAccount;
  const futures = MSXFundingTransferRule.usdtFuturesAccount;
  const oldSpot = MSXFundingTransferRule.rwaSpotAccount;
  const oldFutures = MSXFundingTransferRule.rwaContractAccount;

  test('三个统一账户可两两划转，资金账户不能与自身划转', () {
    for (final from in [fund, spot, futures]) {
      for (final to in [fund, spot, futures]) {
        if (from == to && from != fund) continue;
        expect(MSXFundingTransferRule.isDirectionAllowed(from, to), from != to);
      }
    }
  });

  test('涉及资金账户时固定 USDT，现货与合约之间保留原币种规则', () {
    for (final account in [spot, futures]) {
      expect(MSXFundingTransferRule.fixedCurrency(fund, account), 'usdt');
      expect(MSXFundingTransferRule.fixedCurrency(account, fund), 'usdt');
    }
    expect(MSXFundingTransferRule.fixedCurrency(spot, futures), isNull);
    expect(MSXFundingTransferRule.fixedCurrency(futures, spot), isNull);
  });

  test('资金账户不与其他账户或空账户划转', () {
    for (final other in [null, 'LEVER', 'FUTURES_C', 'CE_DEFI', 'EQUITY']) {
      expect(MSXFundingTransferRule.isDirectionAllowed(fund, other), isFalse);
      expect(MSXFundingTransferRule.isDirectionAllowed(other, fund), isFalse);
    }
    for (final other in ['LEVER', 'FUTURES_C', 'CE_DEFI', 'EQUITY']) {
      expect(MSXFundingTransferRule.isDirectionAllowed(other, spot), isTrue);
    }
  });

  test('历史入口映射到统一账户，旧标识不能直接作为划转方向', () {
    expect(MSXFundingTransferRule.unifiedAccount(oldSpot), spot);
    expect(MSXFundingTransferRule.unifiedAccount(oldFutures), futures);
    expect(MSXFundingTransferRule.unifiedAccount(fund), fund);
    expect(MSXFundingTransferRule.unifiedAccount(null), isNull);
    for (final old in [oldSpot, oldFutures]) {
      for (final other in [fund, spot, futures]) {
        expect(MSXFundingTransferRule.isDirectionAllowed(old, other), isFalse);
        expect(MSXFundingTransferRule.isDirectionAllowed(other, old), isFalse);
      }
    }
  });
}
