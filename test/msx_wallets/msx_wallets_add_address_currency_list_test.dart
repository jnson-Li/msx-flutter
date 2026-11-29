import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_currency_list.dart';

/// 记录旧 RWA 配置是否仍被调用。
class _FixedRwaCurrencyRepository extends MSXWalletRepository {
  int calls = 0;
  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() async {
    calls++;
    return [];
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('添加地址请求全部币种，展示普通币和 RWA 币，过滤隐藏币', (tester) async {
    final repository = _FixedRwaCurrencyRepository();
    int requests = 0;
    String? requestedVersion = 'unset';
    int? requestedAssetType;
    bool? requestedHidden;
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
          walletRepository: repository,
          rechargeCurrenciesLoader: ({String? version, int? assetType, bool includeHidden = false}) async {
            requests++;
            requestedVersion = version;
            requestedAssetType = assetType;
            requestedHidden = includeHidden;
            return {'currencies': [
              {'id': 1, 'currency': 'btc', 'displayName': 'BTC', 'weight': 100},
              {'id': 2, 'currency': 'eth', 'displayName': 'ETH', 'weight': 90},
              {'id': 3, 'currency': 'usdt', 'displayName': 'USDT', 'weight': 80},
              {'id': 4, 'currency': 'crcl.m', 'displayName': 'CRCL.M', 'weight': 10},
              {'id': 5, 'currency': 'hidden', 'displayName': 'HIDDEN', 'is_display': 0},
            ]};
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(requests, 1);
    expect(requestedVersion, isNull);
    expect(requestedAssetType, 3);
    expect(requestedHidden, isTrue);
    expect(repository.calls, 0);
    expect(find.text('USDT'), findsWidgets);
    expect(find.text('CRCL.M'), findsWidgets);
    expect(find.text('BTC'), findsWidgets);
    expect(find.text('ETH'), findsWidgets);
    expect(find.text('HIDDEN'), findsNothing);
  });

  testWidgets('添加地址选中普通币后返回币种符号', (tester) async {
    String? selected;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              selected = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => MSXWalletsRechargeCurrencyListPage(
                  pop: true,
                  fromAccount: 'SPOT',
                  type: 3,
                  loadRechargeAd: false,
                  rechargeCurrenciesLoader: ({String? version, int? assetType, bool includeHidden = false}) async => {
                    'currencies': [{'id': 1, 'currency': 'btc', 'displayName': 'BTC'}],
                  },
                )),
              );
            },
            child: const Text('选择'),
          ),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BTC').first);
    await tester.pumpAndSettle();
    expect(selected, 'btc');
  });
}
