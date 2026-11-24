import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_currency_list.dart';

/// 固定返回 RWA 配置，用于断言添加地址选币池不含币币现货币。
class _FixedRwaCurrencyRepository extends MSXWalletRepository {
  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() async {
    return [
      MSXCurrencyConfig(
        id: 101,
        currency: 'crcl.m',
        displayName: 'CRCL.M',
        fullName: 'Circle',
        weight: 10,
        isListing: 1,
        withdrawStatus: 1,
      ),
    ];
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('添加地址选币只展示 USDT 与 RWA，不展示币币现货币种', (tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletsRechargeCurrencyListPage(
          pop: true,
          fromAccount: 'SPOT',
          // type=3：提现添加地址选币入口。
          type: 3,
          loadRechargeAd: false,
          walletRepository: _FixedRwaCurrencyRepository(),
          displayConfigsLoader: () async => [
            MSXCurrencyConfig(
              id: 1,
              currency: 'btc',
              displayName: 'BTC',
              fullName: 'Bitcoin',
              weight: 100,
              isListing: 1,
            ),
            MSXCurrencyConfig(
              id: 2,
              currency: 'eth',
              displayName: 'ETH',
              fullName: 'Ethereum',
              weight: 90,
              isListing: 1,
            ),
            MSXCurrencyConfig(
              id: 3,
              currency: 'usdt',
              displayName: 'USDT',
              fullName: 'TetherUS',
              weight: 80,
              isListing: 1,
              withdrawStatus: 1,
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('USDT'), findsWidgets);
    expect(find.text('CRCL.M'), findsWidgets);
    expect(find.text('BTC'), findsNothing);
    expect(find.text('ETH'), findsNothing);
    expect(find.text('Bitcoin'), findsNothing);
    expect(find.text('Ethereum'), findsNothing);
  });
}
