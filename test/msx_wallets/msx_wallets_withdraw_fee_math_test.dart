import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_fee_math.dart';

void main() {
  group('msxCalculateWithdrawFee', () {
    test('内部转账手续费为 0，到账量等于输入', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: true,
          inputAmountNormal: '12.5',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '1',
          feeRate: '0.1',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '0', 'a': '12.5'},
      );
    });

    test('无手续费配置返回空；有配置无金额只展示手续费', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '1',
          hasFeeConfig: false,
          isEscort: false,
          escortFee: null,
          fee: '1',
          feeRate: '0',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '', 'a': ''},
      );
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '0.5',
          feeRate: '0',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '0.5', 'a': ''},
      );
    });

    test('同币种手续费=固定费+金额×费率，手续费向上、到账向下取整', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '100',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '1',
          feeRate: '0.001',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 2,
          withdrawPrecision: 2,
        ),
        // 1 + 100*0.001 = 1.1 -> ceil 2 位仍 1.10；到账 98.9
        {'f': '1.1', 'a': '98.9'},
      );
    });

    test('异币种手续费不扣到账量', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '10',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '0.25',
          feeRate: '0.5',
          currency: 'usdt',
          feeCurrency: 'btc',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '0.25', 'a': '10'},
      );
    });

    test('手续费大于等于金额时到账为 0', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '1',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '2',
          feeRate: '0',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '2', 'a': '0'},
      );
    });

    test('护航提现使用 escortFee，费率为 0', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '20',
          hasFeeConfig: true,
          isEscort: true,
          escortFee: '3',
          fee: '99',
          feeRate: '0.5',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '3', 'a': '17'},
      );
    });

    test('极小额按精度截断，不经 double 中转', () {
      expect(
        msxCalculateWithdrawFee(
          isInnerTransfer: false,
          inputAmountNormal: '0.000000019',
          hasFeeConfig: true,
          isEscort: false,
          escortFee: null,
          fee: '0',
          feeRate: '0',
          currency: 'usdt',
          feeCurrency: 'usdt',
          feePrecision: 8,
          withdrawPrecision: 8,
        ),
        {'f': '0', 'a': '0.00000001'},
      );
    });
  });
}
