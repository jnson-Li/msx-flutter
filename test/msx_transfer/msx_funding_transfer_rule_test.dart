import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

void main() {
  const fund = MSXFundingTransferRule.fundAccount;
  const spot = MSXFundingTransferRule.spotAccount;
  const usdtFutures = MSXFundingTransferRule.usdtFuturesAccount;
  const rwaSpot = MSXFundingTransferRule.rwaSpotAccount;
  const rwaContract = MSXFundingTransferRule.rwaContractAccount;
  // 划转规则表中的五个账户：资金账户、RWA 现货、RWA 合约、币币现货、币币合约(U 本位)。
  const accounts = [fund, rwaSpot, rwaContract, spot, usdtFutures];

  test('五个账户之间任意两两可以双向划转，资金和 RWA 账户不可自己划给自己', () {
    const special = [fund, rwaSpot, rwaContract];
    for (final from in accounts) {
      for (final to in accounts) {
        // 币币现货、U 本位同账户对向属于原有未改动的放行逻辑，不在此断言。
        if (from == to && !special.contains(from)) {
          continue;
        }
        expect(
          MSXFundingTransferRule.isDirectionAllowed(from, to),
          from != to,
          reason: '$from -> $to',
        );
      }
    }
  });

  test('涉及资金账户、RWA 现货或 RWA 合约的划转币种锁定 USDT', () {
    for (final from in accounts) {
      for (final to in accounts) {
        if (from == to) {
          continue;
        }
        final involvesSpecial = [from, to].any(
          (account) =>
              account == fund || account == rwaSpot || account == rwaContract,
        );
        expect(
          MSXFundingTransferRule.fixedCurrency(from, to),
          involvesSpecial ? MSXFundingTransferRule.currency : isNull,
          reason: '$from -> $to',
        );
      }
    }
  });

  test('币币现货和 U 本位合约之间保持原有规则，不锁定币种', () {
    expect(
        MSXFundingTransferRule.isDirectionAllowed(spot, usdtFutures), isTrue);
    expect(
        MSXFundingTransferRule.isDirectionAllowed(usdtFutures, spot), isTrue);
    expect(MSXFundingTransferRule.fixedCurrency(spot, usdtFutures), isNull);
    expect(MSXFundingTransferRule.fixedCurrency(usdtFutures, spot), isNull);
  });

  test('不涉及资金和 RWA 的其他账户方向保持原有组合', () {
    // 杠杆、币本位、链上、股票等旧账户不受五账户规则影响。
    expect(MSXFundingTransferRule.isDirectionAllowed('LEVER', spot), isTrue);
    expect(
        MSXFundingTransferRule.isDirectionAllowed('FUTURES_C', spot), isTrue);
    expect(MSXFundingTransferRule.isDirectionAllowed('CE_DEFI', spot), isTrue);
    expect(MSXFundingTransferRule.isDirectionAllowed('EQUITY', spot), isTrue);
  });

  test('RWA 和资金账户不能与五账户之外的账户划转，空值不可划转', () {
    for (final other in ['LEVER', 'FUTURES_C', 'CE_DEFI', 'EQUITY']) {
      for (final special in [fund, rwaSpot, rwaContract]) {
        expect(
          MSXFundingTransferRule.isDirectionAllowed(special, other),
          isFalse,
          reason: '$special -> $other',
        );
        expect(
          MSXFundingTransferRule.isDirectionAllowed(other, special),
          isFalse,
          reason: '$other -> $special',
        );
      }
    }
    expect(MSXFundingTransferRule.isDirectionAllowed(null, rwaSpot), isFalse);
    expect(
        MSXFundingTransferRule.isDirectionAllowed(rwaContract, null), isFalse);
  });

  test('账户弹层在对侧属于五账户且不是自身时展示 RWA 选项', () {
    for (final pickingFrom in [true, false]) {
      for (final other in accounts) {
        final from = pickingFrom ? null : other;
        final to = pickingFrom ? other : null;
        expect(
          MSXFundingTransferRule.showsRwaSpotChoice(
            pickingFrom: pickingFrom,
            from: from,
            to: to,
          ),
          other != rwaSpot,
          reason: 'RWA 现货 pickingFrom=$pickingFrom other=$other',
        );
        expect(
          MSXFundingTransferRule.showsRwaContractChoice(
            pickingFrom: pickingFrom,
            from: from,
            to: to,
          ),
          other != rwaContract,
          reason: 'RWA 合约 pickingFrom=$pickingFrom other=$other',
        );
      }
    }
  });

  test('对侧是五账户之外的账户或为空时不展示 RWA 选项', () {
    for (final other in ['LEVER', 'FUTURES_C', 'CE_DEFI', 'EQUITY']) {
      expect(
        MSXFundingTransferRule.showsRwaSpotChoice(
          pickingFrom: true,
          from: null,
          to: other,
        ),
        isFalse,
        reason: other,
      );
      expect(
        MSXFundingTransferRule.showsRwaContractChoice(
          pickingFrom: false,
          from: other,
          to: null,
        ),
        isFalse,
        reason: other,
      );
    }
    expect(
      MSXFundingTransferRule.showsRwaSpotChoice(pickingFrom: true),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractChoice(pickingFrom: false),
      isFalse,
    );
  });

  test('划转涉及 RWA 合约且确认未开通时展示未开通提示，含币币账户对向', () {
    for (final other in [fund, rwaSpot, spot, usdtFutures]) {
      expect(
        MSXFundingTransferRule.showsRwaContractNotOpened(
          from: rwaContract,
          to: other,
          rwaContractOpened: false,
        ),
        isTrue,
        reason: '$rwaContract -> $other',
      );
      expect(
        MSXFundingTransferRule.showsRwaContractNotOpened(
          from: other,
          to: rwaContract,
          rwaContractOpened: false,
        ),
        isTrue,
        reason: '$other -> $rwaContract',
      );
    }
  });

  test('RWA 合约已开通、开通状态未知或划转不涉及 RWA 合约时不展示提示', () {
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: rwaContract,
        to: fund,
        rwaContractOpened: true,
      ),
      isFalse,
    );
    // 查询中或查询失败时状态为 null，不能当成未开通
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: fund,
        to: rwaContract,
        rwaContractOpened: null,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: rwaSpot,
        to: fund,
        rwaContractOpened: false,
      ),
      isFalse,
    );
    expect(
      MSXFundingTransferRule.showsRwaContractNotOpened(
        from: spot,
        to: usdtFutures,
        rwaContractOpened: false,
      ),
      isFalse,
    );
  });
}
