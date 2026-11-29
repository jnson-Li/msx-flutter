import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_currency_list.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 可控延迟仓储：挂起 RWA 配置，便于断言充值选币首屏 loading。
class _DelayedRechargeCurrencyRepository extends MSXWalletRepository {
  int calls = 0;
  final Completer<List<MSXCurrencyConfig>> rwaConfigCompleter =
      Completer<List<MSXCurrencyConfig>>();

  @override
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() {
    calls++;
    return rwaConfigCompleter.future;
  }
}

class _RechargeHomeRepository {
  int calls = 0;
  String? requestedVersion;
  int? requestedAssetType;
  bool? requestedIncludeHidden;

  Future<dynamic> currencies({String? version, int? assetType,
      bool includeHidden = false, bool gzip = false}) async {
    calls++;
    requestedVersion = version;
    requestedAssetType = assetType;
    requestedIncludeHidden = includeHidden;
    return {
      'currencies': [
        {'id': 1, 'currency': 'btc', 'displayName': 'BTC'},
        {'id': 2, 'currency': 'aapl.m', 'displayName': 'AAPL.M'},
        {'id': 3, 'currency': 'hidden', 'displayName': 'HIDDEN', 'is_display': 0},
      ],
    };
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('充值选币页币种未返回时展示 Logo loading，并隐藏热门与列表标题', (tester) async {
    final repository = _DelayedRechargeCurrencyRepository();
    final displayCompleter = Completer<List<MSXCurrencyConfig>>();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletsRechargeCurrencyListPage(
          pop: true,
          fromAccount: 'SPOT',
          type: 1,
          loadRechargeAd: false,
          walletRepository: repository,
          displayConfigsLoader: () => displayCompleter.future,
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    final pageContext =
        tester.element(find.byType(MSXWalletsRechargeCurrencyListPage));
    final l10n = Lt.of(pageContext);

    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(l10n.wallet_select_coin_hot), findsNothing);
    expect(find.text(l10n.wallet_select_coin_list), findsNothing);
    expect(find.text('USDT'), findsNothing);

    displayCompleter.complete([
      MSXCurrencyConfig(
          id: 3, currency: 'usdt', displayName: 'USDT', weight: 1),
    ]);
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(find.text(l10n.wallet_select_coin_hot), findsOneWidget);
    expect(find.text(l10n.wallet_select_coin_list), findsOneWidget);
    expect(find.text('USDT'), findsWidgets);
    expect(repository.calls, 0);
  });

  testWidgets('充值请求全部币种且不请求 RWA 分类，隐藏币不展示', (tester) async {
    final homeRepository = _RechargeHomeRepository();
    final walletRepository = _DelayedRechargeCurrencyRepository();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletsRechargeCurrencyListPage(
          pop: true,
          fromAccount: 'SPOT',
          loadRechargeAd: false,
          rechargeCurrenciesLoader: homeRepository.currencies,
          walletRepository: walletRepository,
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(homeRepository.calls, 1);
    expect(homeRepository.requestedAssetType, 3);
    expect(homeRepository.requestedVersion, isNull);
    expect(homeRepository.requestedIncludeHidden, isTrue);
    expect(walletRepository.calls, 0);
    expect(find.text('BTC'), findsWidgets);
    expect(find.text('AAPL.M'), findsWidgets);
    expect(find.text('HIDDEN'), findsNothing);
  });
}
