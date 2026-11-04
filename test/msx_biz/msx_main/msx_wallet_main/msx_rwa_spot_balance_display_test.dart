import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// 头部金额。format 包一层标记，便于区分格式化结果和兜底文案。
String _header({
  MSXNewFundingBalanceKind kind = MSXNewFundingBalanceKind.success,
  String? usdt = '12.5',
  String? btc = '0.0002',
  bool inBtc = false,
}) {
  return MSXRwaSpotBalanceDisplay.headerAmount(
    kind: kind,
    totalUsdtAmount: usdt,
    totalBtcAmount: btc,
    pricingInBtc: inBtc,
    usdtZeroText: '0.00',
    btcZeroText: '0.00000000',
    format: (amount) => 'f($amount)',
  );
}

void main() {
  group('RWA 现货余额解析', () {
    test('数字金额转成字符串，非对象资产项被忽略', () {
      final model = MSXRwaSpotBalanceDisplay.tryParse({
        'totalUsdtAmount': 1338.305,
        'totalBtcAmount': 0.01,
        'assets': [
          {
            'currency': 'aapl.m',
            'totalAmount': 1,
            'availableAmount': '0.12345678',
            'convertUsdtAmount': 338.305,
          },
          'bad',
        ],
      })!;
      expect(model.totalUsdtAmount, '1338.305');
      expect(model.totalBtcAmount, '0.01');
      expect(model.assets, hasLength(1));
      expect(model.assets!.single!.currency, 'aapl.m');
      expect(model.assets!.single!.totalAmount, '1');
      expect(model.assets!.single!.availableAmount, '0.12345678');
      expect(model.assets!.single!.convertUsdtAmount, '338.305');
    });

    test('折 U 缺失或不是数字时整份失败，不当成 0', () {
      expect(MSXRwaSpotBalanceDisplay.tryParse(null), isNull);
      expect(MSXRwaSpotBalanceDisplay.tryParse([]), isNull);
      expect(MSXRwaSpotBalanceDisplay.tryParse({'assets': []}), isNull);
      expect(
        MSXRwaSpotBalanceDisplay.tryParse({'totalUsdtAmount': 'x'}),
        isNull,
      );
    });

    test('折 BTC 缺失时只置空 BTC，折 U 照常', () {
      final model =
          MSXRwaSpotBalanceDisplay.tryParse({'totalUsdtAmount': '0'})!;
      expect(model.totalUsdtAmount, '0');
      expect(model.totalBtcAmount, isNull);
    });
  });

  group('RWA 现货头部总资产', () {
    test('USDT 计价用折 U，BTC 计价用折 BTC', () {
      expect(_header(), 'f(12.5)');
      expect(_header(inBtc: true), 'f(0.0002)');
    });

    test('折 BTC 缺失或不是数字时 BTC 计价显示 --，USDT 计价不受影响', () {
      expect(_header(btc: null, inBtc: true), '--');
      expect(_header(btc: 'abc', inBtc: true), '--');
      expect(_header(btc: null), 'f(12.5)');
    });

    test('余额失败两种计价都显示 --', () {
      expect(_header(kind: MSXNewFundingBalanceKind.failed), '--');
      expect(
        _header(kind: MSXNewFundingBalanceKind.failed, inBtc: true),
        '--',
      );
    });

    test('未登录清空时显示对应计价的 0', () {
      expect(_header(kind: MSXNewFundingBalanceKind.cleared), '0.00');
      expect(
        _header(kind: MSXNewFundingBalanceKind.cleared, inBtc: true),
        '0.00000000',
      );
    });

    test('成功但折 U 无法解析时显示 --，不显示 0', () {
      expect(_header(usdt: null), '--');
      expect(_header(usdt: 'abc'), '--');
    });
  });

  group('RWA 现货 USDT 可用额', () {
    test('不区分大小写取 USDT，保留原始精度', () {
      final model = MSXWalletSpotViewModel(assets: [
        MSXAsset(currency: 'aapl.m', availableAmount: '5'),
        MSXAsset(currency: 'USDT', availableAmount: '0.12345678'),
      ]);
      expect(
        MSXRwaSpotBalanceDisplay.usdtAvailableAmount(model),
        '0.12345678',
      );
    });

    test('没有 USDT 或金额不是数字时按 0', () {
      expect(
        MSXRwaSpotBalanceDisplay.usdtAvailableAmount(
          MSXWalletSpotViewModel(assets: []),
        ),
        '0',
      );
      expect(
        MSXRwaSpotBalanceDisplay.usdtAvailableAmount(
          MSXWalletSpotViewModel(assets: [
            MSXAsset(currency: 'usdt', availableAmount: 'abc'),
          ]),
        ),
        '0',
      );
    });
  });

  group('RWA 现货资产列表边界', () {
    test('余额和配置的币种大小写不同时合并成一行', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          MSXAsset(
            currency: 'AAPL.M',
            totalAmount: '1',
            convertUsdtAmount: '1',
          ),
        ],
        currencies: [
          MSXCurrencyConfig(
            currency: 'aapl.m',
            logo: 'aapl.png',
            isListing: 1,
          ),
        ],
        hideZeroBalance: false,
        searchKeyword: '',
      );
      expect(rows, hasLength(1));
      expect(rows.single.currency, 'AAPL.M');
      expect(rows.single.logo, 'aapl.png');
    });

    test('折 U 相同时按币种符号排序', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('nflx.m'),
          _asset('dis.m'),
          _asset('mu.m'),
        ],
        currencies: const [],
        hideZeroBalance: false,
        searchKeyword: '',
      );
      expect(rows.map((row) => row.currency), ['dis.m', 'mu.m', 'nflx.m']);
    });

    test('按币种符号搜索，忽略大小写和首尾空格', () {
      final rows = MSXRwaSpotBalanceDisplay.visibleAssets(
        assets: [
          _asset('nflx.m'),
          _asset('dis.m'),
        ],
        currencies: const [],
        hideZeroBalance: false,
        searchKeyword: ' NFLX ',
      );
      expect(rows.map((row) => row.currency), ['nflx.m']);
    });
  });
}

MSXAsset _asset(String currency) {
  return MSXAsset(
    currency: currency,
    totalAmount: '1',
    convertUsdtAmount: '5',
  );
}
