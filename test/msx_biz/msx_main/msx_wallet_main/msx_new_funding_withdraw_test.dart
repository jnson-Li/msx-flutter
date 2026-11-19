import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';

void main() {
  group('MSXFundAccountBalances.walletBalanceOf', () {
    test('returns walletBalance of the currency, ignoring case', () {
      final balances = MSXFundAccountBalances.tryParse({
        'totalUsdtAmount': '120',
        'assets': [
          {
            'currency': 'USDT',
            'currencyId': 1,
            'totalAmount': '100',
            'walletBalance': '95.5',
            'frozen': '4.5',
          },
          {
            'currency': 'btc',
            'totalAmount': '0.002',
            'walletBalance': '0.001',
          },
        ],
      });

      expect(balances, isNotNull);
      expect(balances!.walletBalanceOf('usdt'), '95.5');
      expect(balances.walletBalanceOf('BTC'), '0.001');
    });

    test('missing currency or invalid walletBalance falls back to 0', () {
      final balances = MSXFundAccountBalances.tryParse({
        'totalUsdtAmount': '0',
        'assets': [
          {'currency': 'usdt', 'walletBalance': 'abc'},
        ],
      });

      expect(balances!.walletBalanceOf('usdt'), '0');
      expect(balances.walletBalanceOf('eth'), '0');
    });

    test('unparsable response is treated as failure, not zero', () {
      expect(MSXFundAccountBalances.tryParse(null), isNull);
      expect(MSXFundAccountBalances.tryParse({'assets': []}), isNull);
      expect(
        MSXFundAccountBalances.tryParse({'totalUsdtAmount': 'x'}),
        isNull,
      );
    });
  });

  group('MSXNewFundingWithdraw.isInsufficient', () {
    test('amount within fund available is allowed', () {
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '95.5', amount: '95.5'),
        isFalse,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '95.5', amount: '2'),
        isFalse,
      );
    });

    test('amount above fund available is insufficient', () {
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '95.5', amount: '95.6'),
        isTrue,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '0', amount: '1'),
        isTrue,
      );
    });

    test('unloaded or failed balance blocks withdraw', () {
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: null, amount: '1'),
        isTrue,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '', amount: '0'),
        isTrue,
      );
    });

    test('high-precision balance is compared without double rounding', () {
      expect(
        MSXNewFundingWithdraw.isInsufficient(
          available: '0.00000001',
          amount: '0.00000001',
        ),
        isFalse,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(
          available: '0.00000001',
          amount: '0.00000002',
        ),
        isTrue,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(
          available: '9007199254740993',
          amount: '9007199254740993',
        ),
        isFalse,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(
          available: '9007199254740993',
          amount: '9007199254740994',
        ),
        isTrue,
      );
    });

    test('invalid amount text blocks withdraw', () {
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '10', amount: 'abc'),
        isTrue,
      );
      expect(
        MSXNewFundingWithdraw.isInsufficient(available: '10', amount: null),
        isTrue,
      );
    });
  });
}
