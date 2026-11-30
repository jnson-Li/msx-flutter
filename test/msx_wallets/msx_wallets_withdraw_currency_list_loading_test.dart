import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_currency_list.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 可控延迟仓储：挂起资金账户、RWA 余额与 RWA 配置，便于断言选币列表 loading。
class _DelayedWithdrawCurrencyRepository extends MSXWalletRepository {
  final Completer<MSXFundAccountBalances?> fundCompleter =
      Completer<MSXFundAccountBalances?>();
  final Completer<MSXWalletSpotViewModel?> rwaCompleter =
      Completer<MSXWalletSpotViewModel?>();
  final Completer<List<MSXCurrencyConfig>> rwaConfigCompleter =
      Completer<List<MSXCurrencyConfig>>();

  @override
  Future<MSXFundAccountBalances?> getFundAccountBalances() {
    return fundCompleter.future;
  }

  @override
  Future<MSXWalletSpotViewModel?> getWithdrawSpotBalances() {
    return rwaCompleter.future;
  }

  @override
  Future<List<MSXCurrencyConfig>> getAllWithdrawCurrencies() {
    return rwaConfigCompleter.future;
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('提现选币页余额未返回时展示 Logo loading，不展示 Material 转圈', (tester) async {
    final repository = _DelayedWithdrawCurrencyRepository();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletWithdrawCurrencyList(
          pop: true,
          repository: repository,
          spotConfigsLoader: () => <MSXCurrencyConfig>[
            MSXCurrencyConfig(id: 3, currency: 'usdt', displayName: 'USDT'),
          ],
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    final pageContext =
        tester.element(find.byType(MSXWalletWithdrawCurrencyList));
    final l10n = Lt.of(pageContext);

    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // 加载中不展示热门/币种列表标题，避免半成品结构。
    expect(find.text(l10n.wallet_select_coin_hot), findsNothing);
    expect(find.text(l10n.wallet_select_coin_list), findsNothing);
    expect(find.text('USDT'), findsNothing);

    repository.fundCompleter.complete(
      MSXFundAccountBalances.tryParse({
        'totalUsdtAmount': '0',
        'assets': <Map<String, dynamic>>[],
      }),
    );
    repository.rwaCompleter.complete(
      MSXWalletSpotViewModel(
        totalUsdtAmount: '0',
        totalBtcAmount: '0',
        assets: <MSXAsset>[],
      ),
    );
    repository.rwaConfigCompleter.complete(<MSXCurrencyConfig>[]);
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(find.text(l10n.wallet_select_coin_hot), findsOneWidget);
    expect(find.text(l10n.wallet_select_coin_list), findsOneWidget);
  });

  testWidgets('提现选币展示合并配置中的普通币和 RWA 币及现货余额', (tester) async {
    final repository = _DelayedWithdrawCurrencyRepository();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletWithdrawCurrencyList(
          pop: true,
          repository: repository,
          convertUsdt: (_) => '10',
          spotConfigsLoader: () => [
            MSXCurrencyConfig(id: 3, currency: 'usdt', displayName: 'USDT'),
          ],
        ),
      ),
    ));
    repository.fundCompleter.complete(MSXFundAccountBalances.tryParse({
      'totalUsdtAmount': '0',
      'assets': <Map<String, dynamic>>[],
    }));
    repository.rwaCompleter.complete(MSXWalletSpotViewModel.fromJson({
      'totalUsdtAmount': '10',
      'assets': [
        {
          'currency': 'btc',
          'availableAmount': '1',
          'totalAmount': '1',
          'convertUsdtAmount': '10'
        },
      ],
    }));
    repository.rwaConfigCompleter.complete([
      MSXCurrencyConfig(id: 1, currency: 'btc', displayName: 'BTC'),
      MSXCurrencyConfig(id: 2, currency: 'aapl', displayName: 'AAPL.M'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('BTC'), findsWidgets);
    expect(find.text('AAPL.M'), findsWidgets);
    expect(find.text('1'), findsWidgets);
  });

  testWidgets('下架币并入主列表且不展示已下架分区，暂停仍按 withdrawStatus', (tester) async {
    final repository = _DelayedWithdrawCurrencyRepository();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletWithdrawCurrencyList(
          pop: true,
          repository: repository,
          convertUsdt: (_) => '10',
          spotConfigsLoader: () => [
            MSXCurrencyConfig(id: 3, currency: 'usdt', displayName: 'USDT'),
          ],
        ),
      ),
    ));
    repository.fundCompleter.complete(MSXFundAccountBalances.tryParse({
      'totalUsdtAmount': '0',
      'assets': <Map<String, dynamic>>[],
    }));
    repository.rwaCompleter.complete(MSXWalletSpotViewModel.fromJson({
      'totalUsdtAmount': '10',
      'assets': [
        {
          'currency': 'msft',
          'availableAmount': '0.80636404',
          'totalAmount': '0.80636404',
          'convertUsdtAmount': '10',
        },
      ],
    }));
    repository.rwaConfigCompleter.complete([
      MSXCurrencyConfig(
        id: 217,
        currency: 'msft',
        displayName: 'MSFT.M',
        fullName: 'Microsoft',
        isListing: 0,
        withdrawStatus: 0,
      ),
    ]);
    await tester.pump();
    await tester.pump();

    final pageContext =
        tester.element(find.byType(MSXWalletWithdrawCurrencyList));
    final l10n = Lt.of(pageContext);

    expect(find.text('MSFT.M'), findsWidgets);
    expect(find.text('0.80636404'), findsWidgets);
    expect(find.text(l10n.wallet_offline), findsNothing);
    expect(find.text(l10n.wallet_pause), findsOneWidget);
  });
}
