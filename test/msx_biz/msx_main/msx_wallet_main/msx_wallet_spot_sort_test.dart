import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_spot_coin_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

MSXWalletSpotCoinModel _coin(String name, {int? weight, String? convert}) =>
    MSXWalletSpotCoinModel()
      ..coinName = name
      ..coinWeight = weight
      ..coinConvertAmount = convert;

List<String?> _names(List<MSXWalletSpotCoinModel> list) =>
    list.map((e) => e.coinName).toList();

List<MSXWalletSpotCoinModel> _sort(
  List<MSXWalletSpotCoinModel>? amount,
  List<MSXWalletSpotCoinModel> noAmount,
) =>
    MSXWalletSpotController.spotAssetSortList(amount, noAmount);

class _WalletRepository extends MSXWalletRepository {
  @override
  String? calculatePricingCurrency(String coinName, String coinAmount) => '0';
}

void main() {
  testWidgets('下架币种按名称匹配余额并可搜索，即使余额币种 ID 不同', (tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(
      home: Consumer(builder: (context, ref, child) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    )));
    final controller = MSXWalletSpotController(repository: _WalletRepository());
    controller.coinConfigList.value = [
      MSXCurrencyConfig(currency: 'msft', id: 217, isListing: 0,
          displayName: 'MSFT.M'),
      MSXCurrencyConfig(currency: 'btc', id: 1, isListing: 1),
    ];
    controller.coinAmountList.value = [
      MSXAsset(currency: 'msft', currencyId: 999, totalAmount: '0.80636404'),
    ];
    await controller.sortList();
    controller.searchCoin('msf');
    expect(controller.list.map((item) => item?.coinName), ['msft']);
    expect(controller.list.single?.coinTotalAmount, '0.80636404');
    expect(controller.list.single?.displayName, 'MSFT.M');
    expect(controller.offLineAsset, isEmpty);
  });

  test('统一现货配置保留 RWA 币种并按币种去重', () {
    final spot = MSXCurrencyConfig(currency: 'USDT', id: 1);
    final rwa = MSXCurrencyConfig(currency: 'aapl', id: 2);
    final duplicate = MSXCurrencyConfig(currency: 'usdt', id: 3);
    expect(MSXWalletSpotController.mergeCurrencyConfigs([spot], [rwa, duplicate]),
        [spot, rwa]);
  });

  group('币币现货无资产币种排序', () {
    test('前 10 个按权重从大到小，与传入顺序无关', () {
      final coins = [
        _coin('b', weight: 3),
        _coin('a', weight: 9),
        _coin('c', weight: 1),
        _coin('d', weight: 5),
      ];
      expect(_names(_sort(null, coins)), ['a', 'd', 'b', 'c']);
    });

    test('超过 10 个时，第 11 个起按币种名排序，且最后一个不会丢失', () {
      // c01 权重 1 … c12 权重 12，按名字倒序传入
      final coins = [
        for (var i = 12; i >= 1; i--)
          _coin('c${i.toString().padLeft(2, '0')}', weight: i),
      ]..shuffle();
      final sorted = _names(_sort(null, coins));

      expect(sorted, hasLength(12));
      expect(sorted.take(10), [
        for (var i = 12; i >= 3; i--) 'c${i.toString().padLeft(2, '0')}',
      ]);
      expect(sorted.skip(10), ['c01', 'c02']);
    });

    test('正好 11 个时第 11 个也会展示', () {
      final coins = [
        for (var i = 1; i <= 11; i++) _coin('x$i', weight: 100 - i),
      ];
      final sorted = _names(_sort(null, coins));
      expect(sorted, hasLength(11));
      expect(sorted.last, 'x11');
    });

    test('权重相同或缺失时按币种名排序，结果稳定', () {
      final coins = [
        _coin('eth', weight: 5),
        _coin('btc', weight: 5),
        _coin('sol'),
        _coin('ada'),
      ];
      expect(_names(_sort(null, coins)), ['btc', 'eth', 'ada', 'sol']);
    });
  });

  group('币币现货有资产币种排序', () {
    test('有资产按折合金额从高到低排在无资产之前', () {
      final amount = [
        _coin('eth', convert: '30'),
        _coin('btc', convert: '120'),
        _coin('sol', convert: '5'),
      ];
      final noAmount = [_coin('ada', weight: 1), _coin('xrp', weight: 2)];
      expect(
          _names(_sort(amount, noAmount)), ['btc', 'eth', 'sol', 'xrp', 'ada']);
    });

    test('同名币种只保留折合金额最高的一条', () {
      final amount = [
        _coin('usdt', convert: '10'),
        _coin('usdt', convert: '50'),
        _coin('btc', convert: '20'),
      ];
      final sorted = _sort(amount, []);
      expect(_names(sorted), ['usdt', 'btc']);
      expect(sorted.first.coinConvertAmount, '50');
    });

    test('折合金额用 Decimal 比较，保留超出 double 可靠精度的微小差额次序', () {
      final amount = [
        _coin('low', convert: '1.000000000000000001'),
        _coin('high', convert: '1.000000000000000002'),
      ];
      expect(_names(_sort(amount, [])), ['high', 'low']);
    });
  });
}
