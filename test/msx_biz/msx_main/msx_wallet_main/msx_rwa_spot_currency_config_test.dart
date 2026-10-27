import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

void main() {
  group('MSXRwaSpotBalanceDisplay.visibleAssets', () {
    test('merges logo and full name, and adds listed zero placeholders', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('usdt', total: '2', convert: '2'),
          _asset('btc', total: '1', convert: '30'),
        ],
        currencies: [
          _config('usdt',
              fullName: 'Tether', logo: 'usdt.png', displayName: 'USDT'),
          _config('btc', fullName: 'Bitcoin', logo: 'btc.png', weight: 1),
          _config('eth', fullName: 'Ethereum', logo: 'eth.png', weight: 8),
          _config('sol', fullName: 'Solana', logo: 'sol.png', weight: 3),
        ],
        hideZeroBalance: false,
        searchKeyword: '',
      );

      expect(rows.map((row) => row.currency), ['btc', 'usdt', 'eth', 'sol']);
      expect(rows[1].title, 'USDT');
      expect(rows[1].fullName, 'Tether');
      expect(rows[1].logo, 'usdt.png');
      expect(rows[2].title, 'ETH');
      expect(rows[2].asset.totalAmount, '0');
      expect(rows[2].logo, 'eth.png');
    });

    test('hides zero balances and placeholders', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('usdt', total: '2', convert: '2'),
          _asset('doge', total: '0', convert: '0'),
        ],
        currencies: [
          _config('usdt'),
          _config('doge', weight: 1),
          _config('eth', weight: 8),
        ],
        hideZeroBalance: true,
        searchKeyword: '',
      );

      expect(rows.map((row) => row.currency), ['usdt']);
    });

    test('search matches full name and display name', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('usdt', total: '2', convert: '2'),
        ],
        currencies: [
          _config('usdt', fullName: 'Tether', displayName: 'Tether USD'),
          _config('eth', fullName: 'Ethereum', displayName: 'ETH'),
        ],
        hideZeroBalance: false,
        searchKeyword: 'ether',
      );

      expect(rows.map((row) => row.currency), ['usdt', 'eth']);
    });

    test('keeps balance coins that are missing from config', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('abc', total: '5', convert: '5'),
        ],
        currencies: const <MSXCurrencyConfig>[],
        hideZeroBalance: false,
        searchKeyword: '',
      );

      expect(rows, hasLength(1));
      expect(rows.single.currency, 'abc');
      expect(rows.single.title, 'ABC');
      expect(rows.single.fullName, isEmpty);
      expect(rows.single.logo, isNull);
    });

    test('null config only shows balance coins', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('usdt', total: '1', convert: '1'),
        ],
        currencies: null,
        hideZeroBalance: false,
        searchKeyword: '',
      );

      expect(rows.map((row) => row.currency), ['usdt']);
      expect(rows.single.logo, isNull);
    });

    test('delisted config is not a placeholder, but a balance coin still shows',
        () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('ada', total: '4', convert: '4'),
        ],
        currencies: [
          _config('xrp', isListing: 0, logo: 'xrp.png'),
          _config('ada', isListing: 0, fullName: 'Cardano', logo: 'ada.png'),
        ],
        hideZeroBalance: false,
        searchKeyword: '',
      );

      expect(rows.map((row) => row.currency), ['ada']);
      expect(rows.single.fullName, 'Cardano');
      expect(rows.single.logo, 'ada.png');
    });
  });
}

MSXAsset _asset(
  String currency, {
  required String total,
  required String convert,
}) {
  return MSXAsset(
    currency: currency,
    totalAmount: total,
    convertUsdtAmount: convert,
  );
}

MSXCurrencyConfig _config(
  String currency, {
  String fullName = '',
  String logo = '',
  String displayName = '',
  int weight = 0,
  int isListing = 1,
}) {
  return MSXCurrencyConfig(
    currency: currency,
    fullName: fullName,
    logo: logo,
    displayName: displayName,
    weight: weight,
    isListing: isListing,
  );
}
