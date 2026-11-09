import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

Map<String, dynamic> _coinJson(int id, String currency,
        {Object? isDisplay = 1, int isListing = 1}) =>
    {
      'id': id,
      'currency': currency,
      'isListing': isListing,
      if (isDisplay != null) 'is_display': isDisplay,
    };

MSXCurrencyConfig _coin(int id, String currency,
        {Object? isDisplay = 1, int isListing = 1}) =>
    MSXCurrencyConfig.fromJson(
        _coinJson(id, currency, isDisplay: isDisplay, isListing: isListing));

MSXAsset _asset(String currency, {String? total, String? available}) =>
    MSXAsset.fromJson({
      'currency': currency,
      'totalAmount': total,
      'availableAmount': available,
    });

List<String?> _names(Iterable<MSXCurrencyConfig> list) =>
    list.map((e) => e.currency).toList();

void main() {
  group('MSXCurrencyConfig 解析 is_display', () {
    test('1 展示，0 隐藏', () {
      expect(_coin(1, 'btc', isDisplay: 1).isDisplayed, isTrue);
      expect(_coin(2, 'mira', isDisplay: 0).isDisplay, 0);
      expect(_coin(2, 'mira', isDisplay: 0).isDisplayed, isFalse);
    });

    test('字段缺失或无法识别时按展示处理，兼容旧缓存', () {
      expect(_coin(1, 'btc', isDisplay: null).isDisplay, isNull);
      expect(_coin(1, 'btc', isDisplay: null).isDisplayed, isTrue);
      expect(_coin(1, 'btc', isDisplay: 'abc').isDisplayed, isTrue);
    });

    test('兼容 bool 和数字字符串', () {
      expect(_coin(1, 'a', isDisplay: false).isDisplayed, isFalse);
      expect(_coin(1, 'a', isDisplay: true).isDisplayed, isTrue);
      expect(_coin(1, 'a', isDisplay: '0').isDisplayed, isFalse);
      expect(_coin(1, 'a', isDisplay: ' 1 ').isDisplayed, isTrue);
    });
  });

  group('filterDisplayable', () {
    final configs = [
      _coin(1, 'BTC'),
      _coin(2, 'MIRA', isDisplay: 0),
      _coin(3, 'OLD', isDisplay: null),
    ];

    test('过滤隐藏币，字段缺失的币保留', () {
      expect(_names(MSXCurrencyConfigRepository.filterDisplayable(configs)),
          ['BTC', 'OLD']);
    });

    test('隐藏币持有余额时保留，币种名不区分大小写', () {
      expect(
          _names(MSXCurrencyConfigRepository.filterDisplayable(configs,
              heldCurrencies: {'mira'})),
          ['BTC', 'MIRA', 'OLD']);
    });
  });

  group('currenciesWithPositiveAmount', () {
    test('只取数量大于 0 的币种并转小写，非法或缺失金额视为无余额', () {
      final held =
          MSXCurrencyConfigRepository.currenciesWithPositiveAmount<MSXAsset>(
        [
          _asset('MIRA', total: '0.00001'),
          _asset('BTC', total: '0'),
          _asset('ETH', total: '-1'),
          _asset('SOL', total: 'abc'),
          _asset('DOGE'),
          null,
        ],
        currency: (asset) => asset.currency,
        amount: (asset) => asset.totalAmount,
      );
      expect(held, {'mira'});
    });

    test('列表为空或 null 时返回空集合', () {
      expect(
          MSXCurrencyConfigRepository.currenciesWithPositiveAmount<MSXAsset>(
              null,
              currency: (asset) => asset.currency,
              amount: (asset) => asset.totalAmount),
          isEmpty);
    });
  });

  group('getDisplayCurrencyConfig', () {
    MSXCurrencyConfigRepository build() => MSXCurrencyConfigRepository.forTest(
          loader: ({String? version, bool includeHidden = false}) async => {
            'version': 'v1',
            'currencies': [
              _coinJson(1, 'BTC'),
              _coinJson(722, 'mira', isDisplay: 0, isListing: 0),
            ],
          },
        );

    test('列表方法过滤隐藏币，按币种和全量查询仍能取到隐藏币', () async {
      final repo = build();
      await repo.updateCurrencyConfig();

      expect(_names(repo.getDisplayCurrencyConfig()), ['BTC']);
      expect(_names(repo.getDisplayCurrencyConfig(heldCurrencies: {'mira'})),
          ['BTC', 'mira']);
      expect(repo.getCurrencyConfig(currency: 'MIRA')?.id, 722);
      expect(_names(repo.getAllCurrencyConfig()!),
          unorderedEquals(['BTC', 'mira']));
    });

    test('异步版本在缓存为空时请求接口后过滤', () async {
      final repo = build();

      expect(_names(await repo.asynGetDisplayCurrencyConfig()), ['BTC']);
    });
  });

  group('币币现货资产列表 displayConfigsFor', () {
    final configs = <MSXCurrencyConfig?>[
      _coin(1, 'btc'),
      _coin(2, 'x2z2', isDisplay: 0),
      _coin(722, 'mira', isDisplay: 0, isListing: 0),
      null,
    ];

    test('零余额的隐藏币不展示，包括已下架的隐藏币', () {
      final result = MSXWalletSpotController.displayConfigsFor(configs, [
        _asset('btc', total: '1'),
        _asset('x2z2', total: '0'),
        _asset('mira', total: '0'),
      ]);
      expect(_names(result), ['btc']);
    });

    test('隐藏币持有余额时照常展示，按总额判断', () {
      final result = MSXWalletSpotController.displayConfigsFor(configs, [
        _asset('X2Z2', total: '0.5', available: '0'),
        _asset('mira', total: '3'),
      ]);
      expect(_names(result), ['btc', 'x2z2', 'mira']);
    });

    test('没有余额数据时只展示可展示的币', () {
      expect(_names(MSXWalletSpotController.displayConfigsFor(configs, [])),
          ['btc']);
    });
  });
}
