import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';

const _zhLabels = <MSXNewFundingRecordRemarkKind, String>{
  MSXNewFundingRecordRemarkKind.transfer: '划转',
  MSXNewFundingRecordRemarkKind.activityReward: '活动奖励',
  MSXNewFundingRecordRemarkKind.internalTransfer: '内部转账',
  MSXNewFundingRecordRemarkKind.chainDeposit: '链上充值',
  MSXNewFundingRecordRemarkKind.chainWithdraw: '提现',
  MSXNewFundingRecordRemarkKind.globalRemittance: '全球速汇',
  MSXNewFundingRecordRemarkKind.cardWithdraw: '卡提现',
  MSXNewFundingRecordRemarkKind.cardTopUp: '充卡',
  MSXNewFundingRecordRemarkKind.ipoRedeem: 'IPO赎回',
  MSXNewFundingRecordRemarkKind.ipoSubscribe: 'IPO申购',
  MSXNewFundingRecordRemarkKind.ipoRefund: 'IPO退款',
  MSXNewFundingRecordRemarkKind.rebate: '返佣',
  MSXNewFundingRecordRemarkKind.other: '其他',
};

const _enLabels = <MSXNewFundingRecordRemarkKind, String>{
  MSXNewFundingRecordRemarkKind.transfer: 'Transfer',
  MSXNewFundingRecordRemarkKind.activityReward: 'Activity Reward',
  MSXNewFundingRecordRemarkKind.internalTransfer: 'Internal Transfer',
  MSXNewFundingRecordRemarkKind.chainDeposit: 'On-chain Deposit',
  MSXNewFundingRecordRemarkKind.chainWithdraw: 'Withdrawal',
  MSXNewFundingRecordRemarkKind.globalRemittance: 'Global Remittance',
  MSXNewFundingRecordRemarkKind.cardWithdraw: 'Card Withdrawal',
  MSXNewFundingRecordRemarkKind.cardTopUp: 'Card Top-up',
  MSXNewFundingRecordRemarkKind.ipoRedeem: 'IPO Redemption',
  MSXNewFundingRecordRemarkKind.ipoSubscribe: 'IPO Subscription',
  MSXNewFundingRecordRemarkKind.ipoRefund: 'IPO Refund',
  MSXNewFundingRecordRemarkKind.rebate: 'Rebate',
  MSXNewFundingRecordRemarkKind.other: 'Other',
};

const _zhAccounts = <MSXNewFundingAccountKind, String>{
  MSXNewFundingAccountKind.spot: '币币现货',
  MSXNewFundingAccountKind.fund: '资金账户',
  MSXNewFundingAccountKind.rwaSpot: 'RWA现货',
  MSXNewFundingAccountKind.usdtFutures: '币币合约',
  MSXNewFundingAccountKind.rwaContract: 'RWA合约',
};

const _zhSubBiz = <MSXNewFundingSubBizKind, String>{
  MSXNewFundingSubBizKind.blindBox: '盲盒',
  MSXNewFundingSubBizKind.checkIn: '签到',
  MSXNewFundingSubBizKind.invite: '邀请',
};

MSXNewFundingRecord _record({
  String? type,
  String? bizScene,
  String? remark,
  String? bizType = 'FUND',
  String? toBizType,
  String? side = 'ADD',
  String? state,
}) {
  return MSXNewFundingRecord(
    id: '1',
    currency: 'usdt',
    amount: '1',
    side: side,
    type: type,
    bizType: bizType,
    toBizType: toBizType,
    timestamp: 1792489018000,
    remark: remark,
    bizScene: bizScene,
    state: state,
  );
}

String _zh(MSXNewFundingRecord record) {
  return MSXNewFundingRecordDisplay.remarkText(
    record,
    label: (kind) => _zhLabels[kind]!,
    accountName: (kind) => _zhAccounts[kind]!,
    subBizName: (kind) => _zhSubBiz[kind]!,
  );
}

String _en(MSXNewFundingRecord record) {
  return MSXNewFundingRecordDisplay.remarkText(
    record,
    label: (kind) => _enLabels[kind]!,
    accountName: (kind) => kind.name,
    subBizName: (kind) => kind.name,
  );
}

void main() {
  group('fund record parsing', () {
    test('reads remark and bizScene from the records response', () {
      final page = MSXNewFundingRecordPage.tryParse({
        'hasNext': false,
        'items': [
          {
            'id': '680859360712241240',
            'createdTime': 1792489600000,
            'coin': 'usdt',
            'side': 'SUB',
            'type': 'FUND_STD_SUB',
            'bizType': 'FUND',
            'toBizType': null,
            'amount': '1000.00000000',
            'remark': '1234',
            'bizScene': 'GLOBAL_REMITTANCE',
          },
          {
            'id': '680859360712241220',
            'createdTime': 1792489400000,
            'coin': 'usdt',
            'side': 'ADD',
            'type': 'DEPOSIT',
            'bizType': 'FUND',
            'amount': '500.00000000',
            'remark': '',
            'bizScene': null,
          },
        ],
      })!;

      expect(page.items.first.remark, '1234');
      expect(page.items.first.bizScene, 'GLOBAL_REMITTANCE');
      expect(page.items.last.remark, isNull);
      expect(page.items.last.bizScene, isNull);
    });
  });

  group('remark text from backend samples', () {
    test('transfer ignores remark and shows both accounts', () {
      expect(
        _zh(_record(
          type: 'TRANSFER_OUT',
          bizType: 'SPOT',
          toBizType: 'FUND',
          remark: '现货转入资金账户',
        )),
        '划转（币币现货>资金账户）',
      );
      expect(
        _zh(_record(
          type: 'TRANSFER_OUT',
          bizType: 'FUND',
          toBizType: 'SPOT',
          remark: '资金账户转出现货',
        )),
        '划转（资金账户>币币现货）',
      );
    });

    test('global remittance prefixes remark', () {
      expect(
        _zh(_record(
          type: 'FUND_STD_SUB',
          bizScene: 'GLOBAL_REMITTANCE',
          remark: '1234',
        )),
        '全球速汇-1234',
      );
    });

    test('rebate prefixes remark as is', () {
      expect(
        MSXNewFundingRecordDisplay.remarkKindOf(
          type: 'FUND_STD_ADD',
          bizScene: 'REBATE',
        ),
        MSXNewFundingRecordRemarkKind.rebate,
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_ADD', bizScene: 'REBATE', remark: '200261028')),
        '返佣-200261028',
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_ADD', bizScene: ' rebate ', remark: '20261028')),
        '返佣-20261028',
      );
      expect(
        _en(_record(
            type: 'FUND_STD_ADD', bizScene: 'REBATE', remark: '20261028')),
        'Rebate-20261028',
      );
    });

    test('rebate with empty remark or remark equal to the prefix', () {
      for (final remark in [null, '', '  ']) {
        expect(
          _zh(_record(type: 'FUND_STD_ADD', bizScene: 'REBATE', remark: remark)),
          '返佣',
        );
      }
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'REBATE', remark: '返佣')),
        '返佣',
      );
      expect(
        _en(_record(type: 'FUND_STD_ADD', bizScene: 'REBATE', remark: '返佣')),
        'Rebate',
      );
    });

    test('xcard add is card withdrawal and sub is card top-up', () {
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'XCARD', remark: '1234')),
        '卡提现-1234',
      );
      expect(
        _zh(_record(type: 'FUND_STD_SUB', bizScene: 'XCARD', remark: '1234')),
        '充卡-1234',
      );
    });

    test('ipo redeem, subscribe and refund', () {
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'IPO', remark: 'spax')),
        'IPO赎回-spax',
      );
      expect(
        _zh(_record(type: 'FUND_STD_SUB', bizScene: 'IPO', remark: 'spax')),
        'IPO申购-spax',
      );
      expect(
        _zh(_record(type: 'FUND_STD_REFUND', bizScene: 'IPO', remark: 'spax')),
        'IPO退款-spax',
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_REFUND', bizScene: 'IPO', remark: '2026-1027')),
        'IPO退款-2026-1027',
      );
    });

    test('ipo refund remark written as refund or ipo refund is not repeated',
        () {
      for (final remark in ['退款', 'IPO退款', 'ipo退款']) {
        expect(
          _zh(_record(
              type: 'FUND_STD_REFUND', bizScene: 'IPO', remark: remark)),
          'IPO退款',
        );
        expect(
          _en(_record(
              type: 'FUND_STD_REFUND', bizScene: 'IPO', remark: remark)),
          'IPO Refund',
        );
      }
    });

    test('ipo sub-business bizScene maps without relying on type', () {
      expect(
        _zh(_record(
            type: 'FUND_STD_SUB', bizScene: 'IPO.SUBSCRIBE', remark: 'spax')),
        'IPO申购-spax',
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_ADD', bizScene: 'IPO.REDEEM', remark: 'spax')),
        'IPO赎回-spax',
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_REFUND', bizScene: 'IPO.REFUND', remark: 'spax')),
        'IPO退款-spax',
      );
      expect(
        _zh(_record(type: null, bizScene: 'IPO.REFUND', remark: '2026-1027')),
        'IPO退款-2026-1027',
      );
      expect(
        _en(_record(
            type: 'FUND_STD_SUB', bizScene: ' ipo.refund ', remark: '退款')),
        'IPO Refund',
      );
    });

    test('chain deposit and withdraw never show remark', () {
      expect(
        _zh(_record(type: 'DEPOSIT', bizScene: 'CHAIN_DEPOSIT', remark: '')),
        '链上充值',
      );
      expect(
        _zh(_record(
          type: 'WITHDRAW',
          bizScene: 'CHAIN_WITHDRAW',
          remark: 'USDT 链上提现',
        )),
        '提现',
      );
    });

    test('internal transfer in both directions', () {
      for (final type in ['WITHDRAW', 'DEPOSIT']) {
        expect(
          _zh(_record(
            type: type,
            bizScene: 'INTERNAL_TRANSFER',
            toBizType: 'FUND',
            remark: '8902',
          )),
          '内部转账-8902',
        );
      }
    });
  });

  group('remark text rules', () {
    test('transfer in is also a transfer', () {
      expect(
        _zh(_record(
            type: 'TRANSFER_IN', bizType: 'RWA_SPOT', toBizType: 'FUND')),
        '划转（RWA现货>资金账户）',
      );
    });

    test('transfer wins over bizScene', () {
      expect(
        _zh(_record(
          type: 'TRANSFER_OUT',
          bizScene: 'IPO',
          bizType: 'FUTURES_U',
          toBizType: 'FUTURES_RWA_U',
          remark: 'spax',
        )),
        '划转（币币合约>RWA合约）',
      );
    });

    test('transfer with unknown or missing account shows only transfer', () {
      expect(
        _zh(_record(type: 'TRANSFER_OUT', bizType: 'LEVER', toBizType: 'FUND')),
        '划转',
      );
      expect(
        _zh(_record(type: 'TRANSFER_OUT', bizType: 'SPOT', toBizType: null)),
        '划转',
      );
    });

    test('empty remark keeps only the prefix', () {
      expect(
        _zh(_record(type: 'FUND_STD_SUB', bizScene: 'XCARD', remark: null)),
        '充卡',
      );
      expect(
        _zh(_record(
            type: 'WITHDRAW', bizScene: 'INTERNAL_TRANSFER', remark: '  ')),
        '内部转账',
      );
    });

    test('remark equal to the prefix is not repeated', () {
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'IPO', remark: 'IPO赎回')),
        'IPO赎回',
      );
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'IPO', remark: 'ipo赎回')),
        'IPO赎回',
      );
      expect(
        _en(_record(type: 'FUND_STD_ADD', bizScene: 'IPO', remark: 'IPO赎回')),
        'IPO Redemption',
      );
      expect(
        _zh(_record(
            type: 'FUND_STD_ADD', bizScene: 'XCARD', remark: 'XCard提现')),
        '卡提现-XCard提现',
      );
    });

    test('type and bizScene are matched ignoring case and spaces', () {
      expect(
        _zh(_record(type: ' fund_std_sub ', bizScene: ' ipo ', remark: 'spax')),
        'IPO申购-spax',
      );
    });

    test('unmatched records fall back to other', () {
      expect(_zh(_record(type: 'DEPOSIT', remark: '8902')), '其他');
      expect(_zh(_record(type: '620', remark: '620')), '其他');
      expect(_zh(_record(type: null, bizScene: null)), '其他');
      expect(
        _zh(_record(type: 'FUND_STD_REFUND', bizScene: 'XCARD', remark: '1')),
        '其他',
      );
      expect(
        _zh(_record(type: 'DEPOSIT', bizScene: 'IPO', remark: 'spax')),
        '其他',
      );
      expect(
        _zh(_record(type: 'FUND_STD_ADD', bizScene: 'CMS_DEPOSIT')),
        '其他',
      );
    });
  });

  group('activity reward remark', () {
    String activity(String? remark, {String bizScene = 'ACTIVITY_REWAED'}) {
      return _zh(_record(
        type: 'FUND_STD_ADD',
        bizScene: bizScene,
        remark: remark,
      ));
    }

    test('splits braces and maps registered sub business', () {
      expect(activity('{BlindBox}{1234}{abc}{ef}'), '盲盒-1234-abc-ef');
      expect(activity('{CheckIn}{20261028}'), '签到-20261028');
      expect(activity('{Invite}{8902}'), '邀请-8902');
    });

    test('accepts the correct ACTIVITY_REWARD spelling', () {
      expect(
        activity('{BlindBox}{1}', bizScene: 'ACTIVITY_REWARD'),
        '盲盒-1',
      );
    });

    test('unregistered sub business stays as is', () {
      expect(activity('{MysteryBox}{1234}{abc}{ef}'), 'MysteryBox-1234-abc-ef');
    });

    test('legacy remark without braces is shown as is', () {
      expect(activity('8902'), '8902');
      expect(activity('spax'), 'spax');
    });

    test('unmatched brace falls back to the raw remark', () {
      expect(activity('abc{'), 'abc{');
    });

    test('empty segments are skipped', () {
      expect(activity('{BlindBox}{}{ }{1234}'), '盲盒-1234');
    });

    test('empty remark shows the business name', () {
      expect(activity(null), '活动奖励');
      expect(activity(''), '活动奖励');
      expect(activity('{}{ }'), '活动奖励');
    });

    test('has no prefix', () {
      expect(activity('{Invite}{8902}'), isNot(startsWith('活动奖励')));
    });
  });

  group('V2 category and subtitle rules', () {
    const zhState = <MSXNewFundingRecordStateKind, String>{
      MSXNewFundingRecordStateKind.pending: '处理中',
      MSXNewFundingRecordStateKind.success: '成功',
      MSXNewFundingRecordStateKind.failure: '失败',
      MSXNewFundingRecordStateKind.unknown: '--',
    };

    String subtitle(MSXNewFundingRecord record, {String titleText = '标题'}) {
      return MSXNewFundingRecordDisplay.subtitleOf(
        record,
        titleText: titleText,
        rebatePrefix: '返佣',
        accountName: (kind) => _zhAccounts[kind]!,
        subBizName: (kind) => _zhSubBiz[kind]!,
        stateLabel: (kind) => zhState[kind]!,
      );
    }

    test('maps XCARD, IPO, WELFARE, REBATE, AIR_DROP and INTERNAL_TRANSFER', () {
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.RECHARGE_CARD', side: 'SUB'),
        ),
        MSXNewFundingRecordCategory.xcardRechargeCard,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.CARD_WITHDRAW'),
        ),
        MSXNewFundingRecordCategory.xcardWithdraw,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.GLOBAL_REMITTANCE', side: 'SUB'),
        ),
        MSXNewFundingRecordCategory.xcardGlobalRemittance,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.MANUAL_RECHARGE'),
        ),
        MSXNewFundingRecordCategory.xcardManualRecharge,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.FIRST_RECHARGE'),
        ),
        MSXNewFundingRecordCategory.xcardFirstRecharge,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.CASHBACK'),
        ),
        MSXNewFundingRecordCategory.xcardCashback,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'XCARD.SUPREME_GIFT'),
        ),
        MSXNewFundingRecordCategory.xcardSupremeGift,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'IPO.SUBSCRIBE', side: 'SUB'),
        ),
        MSXNewFundingRecordCategory.ipoSubscribe,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'WELFARE.BLIND_BOX'),
        ),
        MSXNewFundingRecordCategory.activityReward,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'INTERNAL_TRANSFER', side: 'ADD'),
        ),
        MSXNewFundingRecordCategory.internalTransferIn,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(bizScene: 'INTERNAL_TRANSFER', side: 'SUB'),
        ),
        MSXNewFundingRecordCategory.internalTransferOut,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(type: 'AIR_DROP_ADD'),
        ),
        MSXNewFundingRecordCategory.airdrop,
      );
      expect(
        MSXNewFundingRecordDisplay.categoryOf(
          _record(type: 'DEPOSIT', bizScene: null),
        ),
        MSXNewFundingRecordCategory.chainDeposit,
      );
    });

    test('subtitle formats transfer direction, state fallback and rebate prefix',
        () {
      expect(
        subtitle(
          _record(
            type: 'TRANSFER_OUT',
            bizType: 'FUND',
            toBizType: 'FUTURES_RWA_U',
          ),
          titleText: '划转',
        ),
        '资金账户 > RWA合约',
      );
      expect(
        subtitle(
          _record(
            type: 'DEPOSIT',
            bizScene: 'CHAIN_DEPOSIT',
            state: 'SUCCESS',
            remark: 'ignored',
          ),
          titleText: '充值',
        ),
        '成功',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'WELFARE.BLIND_BOX',
            remark: '{BlindBox}{刷卡任务}',
          ),
          titleText: '活动奖励-福利中心',
        ),
        '盲盒',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'WELFARE',
            remark: '任意接口备注',
            state: 'SUCCESS',
          ),
          titleText: '活动奖励-福利中心',
        ),
        '盲盒',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'ACTIVITY_REWARD',
            remark: null,
            state: 'SUCCESS',
          ),
          titleText: '活动奖励-福利中心',
        ),
        '盲盒',
      );
      expect(
        subtitle(
          _record(bizScene: 'REBATE', remark: '20261005'),
          titleText: '返佣-邀请返佣',
        ),
        '返佣-20261005',
      );
      expect(
        subtitle(
          _record(bizScene: 'REBATE', remark: '返佣-20261005'),
          titleText: '返佣-邀请返佣',
        ),
        '返佣-20261005',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.RECHARGE_CARD',
            remark: '充卡',
            state: 'INIT',
          ),
          titleText: 'Xcard-充卡',
        ),
        '处理中',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.RECHARGE_CARD',
            remark: '0098',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-充卡',
        ),
        '尾号0098',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.FIRST_RECHARGE',
            remark: '尾号0098',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-充卡',
        ),
        '尾号0098',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.CARD_WITHDRAW',
            remark: '3344',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-卡提现',
        ),
        '尾号3344',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.GLOBAL_REMITTANCE',
            remark: 'Ryan',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-全球速汇',
        ),
        '转账给Ryan',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.CASHBACK',
            remark: '5566',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-刷卡返现',
        ),
        '尾号5566-消费返现',
      );
      expect(
        subtitle(
          _record(
            bizScene: 'XCARD.MANUAL_RECHARGE',
            remark: '任意接口备注',
            state: 'SUCCESS',
          ),
          titleText: 'Xcard-后台充值',
        ),
        '系统调账',
      );
    });
  });

  group('signedAmountText exact decimal precision', () {
    test('preserves trailing zeros, tiny/large decimals, zero and invalid input',
        () {
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: '199.90000000',
          currency: 'usdt',
          sign: MSXFundingAmountSign.plus,
        ),
        '+199.90000000 USDT',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: '0.00000001',
          currency: 'btc',
          sign: MSXFundingAmountSign.minus,
        ),
        '-0.00000001 BTC',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: '999999999999.12345678',
          currency: 'USDT',
          sign: MSXFundingAmountSign.plus,
        ),
        '+999999999999.12345678 USDT',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: '0.00000000',
          currency: 'USDT',
          sign: MSXFundingAmountSign.minus,
        ),
        '0.00000000 USDT',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: '-50.00000000',
          currency: 'USDT',
          sign: MSXFundingAmountSign.minus,
        ),
        '-50.00000000 USDT',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: 'invalid',
          currency: 'USDT',
          sign: MSXFundingAmountSign.plus,
        ),
        '--',
      );
      expect(
        MSXNewFundingRecordDisplay.signedAmountText(
          amount: ' ',
          currency: 'USDT',
          sign: MSXFundingAmountSign.plus,
        ),
        '--',
      );
    });

    test('amountSignOfRecord infers plus or minus when side is missing', () {
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(side: 'ADD', bizScene: 'XCARD.RECHARGE_CARD'),
        ),
        MSXFundingAmountSign.plus,
      );
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(side: 'SUB', bizScene: 'REBATE'),
        ),
        MSXFundingAmountSign.minus,
      );
      // side 缺失时按 type、资金账户进出和业务分类兜底，确保非零流水均带正负号。
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(side: null, type: 'FUND_STD_SUB', bizScene: 'XCARD'),
        ),
        MSXFundingAmountSign.minus,
      );
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(side: null, type: 'FUND_STD_REFUND', bizScene: 'IPO'),
        ),
        MSXFundingAmountSign.plus,
      );
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(
            side: '',
            type: 'TRANSFER_OUT',
            bizType: 'SPOT',
            toBizType: 'FUND',
          ),
        ),
        MSXFundingAmountSign.plus,
      );
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(
            side: null,
            type: null,
            bizType: 'FUND',
            toBizType: null,
            bizScene: 'IPO.SUBSCRIBE',
          ),
        ),
        MSXFundingAmountSign.minus,
      );
      expect(
        MSXNewFundingRecordDisplay.amountSignOfRecord(
          _record(
            side: null,
            type: null,
            bizType: 'FUND',
            toBizType: null,
            bizScene: 'REBATE',
          ),
        ),
        MSXFundingAmountSign.plus,
      );
    });
  });
}
